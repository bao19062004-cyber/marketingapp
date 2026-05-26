import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/services/wordpress_service.dart';
import '../../core/theme/app_colors.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> with SingleTickerProviderStateMixin {
  DateTime _focusedMonth = DateTime.now();
  DateTime? _selectedDay;
  List<Map<String, dynamic>> _allPosts = [];
  bool _isLoading = false;
  bool _isConfigured = false;

  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _animCtrl.forward();
    _selectedDay = DateTime.now();
    _loadPosts();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPosts() async {
    final prefs = await SharedPreferences.getInstance();
    final url = prefs.getString('wp_site_url') ?? '';
    final user = prefs.getString('wp_username') ?? '';
    final pass = prefs.getString('wp_password') ?? '';

    if (url.isEmpty || user.isEmpty || pass.isEmpty) {
      if (mounted) setState(() => _isConfigured = false);
      return;
    }

    if (mounted) setState(() { _isLoading = true; _isConfigured = true; });

    try {
      final svc = WordPressService(siteUrl: url, username: user, appPassword: pass);
      // Fetch up to 50 posts (publish + future + draft)
      final posts = await svc.getPosts(perPage: 50);
      if (mounted) setState(() { _allPosts = posts; _isLoading = false; });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  List<Map<String, dynamic>> _postsForDay(DateTime day) {
    return _allPosts.where((p) {
      try {
        final d = DateTime.parse(p['date']);
        return d.year == day.year && d.month == day.month && d.day == day.day;
      } catch (_) { return false; }
    }).toList();
  }

  List<Map<String, dynamic>> _postsForSelected() =>
      _selectedDay == null ? [] : _postsForDay(_selectedDay!);

  Color _statusColor(String? status) {
    switch (status) {
      case 'future': return const Color(0xFFF59E0B);
      case 'draft':  return AppColors.textMuted;
      default:       return AppColors.success;
    }
  }

  String _statusLabel(String? status) {
    switch (status) {
      case 'future': return 'Hẹn giờ';
      case 'draft':  return 'Nháp';
      default:       return 'Đã đăng';
    }
  }

  // ── Navigation ───────────────────────────────────────────────────────────

  void _prevMonth() => setState(() {
    _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1);
  });

  void _nextMonth() => setState(() {
    _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1);
  });

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnim,
      child: Container(
        color: AppColors.background,
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              const SizedBox(height: 8),
              _buildMonthNav(),
              const SizedBox(height: 12),
              _buildWeekdayRow(),
              const SizedBox(height: 4),
              _buildCalendarGrid(),
              const Divider(height: 1, color: AppColors.border),
              Expanded(child: _buildPostList()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Lịch đăng bài',
                    style: GoogleFonts.outfit(
                        fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white)),
                const SizedBox(height: 4),
                Text('Quản lý lịch & bài viết WordPress',
                    style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary)),
              ],
            ),
          ),
          if (_isLoading)
            const SizedBox(
              width: 20, height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
            )
          else
            IconButton(
              onPressed: _loadPosts,
              icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
              tooltip: 'Làm mới',
            ),
        ],
      ),
    );
  }

  Widget _buildMonthNav() {
    final months = ['Tháng 1','Tháng 2','Tháng 3','Tháng 4','Tháng 5','Tháng 6',
                    'Tháng 7','Tháng 8','Tháng 9','Tháng 10','Tháng 11','Tháng 12'];
    final label = '${months[_focusedMonth.month - 1]} ${_focusedMonth.year}';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _navBtn(Icons.chevron_left_rounded, _prevMonth),
          Expanded(
            child: Center(
              child: Text(
                label,
                style: GoogleFonts.outfit(
                    fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
              ),
            ),
          ),
          _navBtn(Icons.chevron_right_rounded, _nextMonth),
        ],
      ),
    );
  }

  Widget _navBtn(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.white.withOpacity(0.05),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, color: Colors.white70, size: 22),
        ),
      ),
    );
  }

  Widget _buildWeekdayRow() {
    const days = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: days.map((d) => Expanded(
          child: Center(
            child: Text(d,
                style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: d == 'CN' ? AppColors.primary.withOpacity(0.8) : AppColors.textMuted)),
          ),
        )).toList(),
      ),
    );
  }

  Widget _buildCalendarGrid() {
    final firstDay = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    // weekday: Mon=1…Sun=7, we want Mon as first col (index 0)
    final startOffset = (firstDay.weekday - 1) % 7;
    final daysInMonth = DateUtils.getDaysInMonth(_focusedMonth.year, _focusedMonth.month);
    final totalCells = startOffset + daysInMonth;
    final rows = (totalCells / 7).ceil();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        children: List.generate(rows, (row) {
          return Row(
            children: List.generate(7, (col) {
              final cellIndex = row * 7 + col;
              final dayNum = cellIndex - startOffset + 1;
              if (dayNum < 1 || dayNum > daysInMonth) return const Expanded(child: SizedBox(height: 52));

              final day = DateTime(_focusedMonth.year, _focusedMonth.month, dayNum);
              final posts = _postsForDay(day);
              final isToday = DateUtils.isSameDay(day, DateTime.now());
              final isSelected = DateUtils.isSameDay(day, _selectedDay);
              final isSunday = day.weekday == DateTime.sunday;

              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedDay = day),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.all(3),
                    height: 52,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: isSelected
                          ? AppColors.primary.withOpacity(0.25)
                          : isToday
                              ? Colors.white.withOpacity(0.06)
                              : Colors.transparent,
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primary.withOpacity(0.6)
                            : isToday
                                ? Colors.white.withOpacity(0.15)
                                : Colors.transparent,
                        width: 1.2,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$dayNum',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: isSelected || isToday ? FontWeight.w700 : FontWeight.w400,
                            color: isSelected
                                ? Colors.white
                                : isSunday
                                    ? AppColors.primary.withOpacity(0.8)
                                    : Colors.white70,
                          ),
                        ),
                        if (posts.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: posts.take(3).map((p) {
                              return Container(
                                width: 5, height: 5,
                                margin: const EdgeInsets.symmetric(horizontal: 1),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _statusColor(p['status']),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            }),
          );
        }),
      ),
    );
  }

  Widget _buildPostList() {
    final posts = _postsForSelected();
    final dayNames = ['Thứ Hai','Thứ Ba','Thứ Tư','Thứ Năm','Thứ Sáu','Thứ Bảy','Chủ Nhật'];
    final dayLabel = _selectedDay != null
        ? '${dayNames[_selectedDay!.weekday - 1]}, ${DateFormat('dd/MM/yyyy').format(_selectedDay!)}'
        : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dayLabel,
                      style: GoogleFonts.inter(
                          fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                    ),
                    Text(
                      posts.isEmpty ? 'Không có bài nào' : '${posts.length} bài viết',
                      style: GoogleFonts.outfit(
                          fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
                    ),
                  ],
                ),
              ),
              // Legend
              _legend(AppColors.success, 'Đã đăng'),
              const SizedBox(width: 10),
              _legend(const Color(0xFFF59E0B), 'Hẹn giờ'),
              const SizedBox(width: 10),
              _legend(AppColors.textMuted, 'Nháp'),
            ],
          ),
        ),
        Expanded(
          child: !_isConfigured
              ? _buildNotConfigured()
              : posts.isEmpty
                  ? _buildEmptyDay()
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: posts.length,
                      itemBuilder: (context, i) => _buildPostCard(posts[i]),
                    ),
        ),
      ],
    );
  }

  Widget _legend(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 7, height: 7,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 4),
        Text(label, style: GoogleFonts.inter(fontSize: 10, color: AppColors.textMuted)),
      ],
    );
  }

  Widget _buildPostCard(Map<String, dynamic> post) {
    final title = post['title']?['rendered'] ?? 'Không tiêu đề', status = post['status'] as String?, color = _statusColor(status);
    return Container(
      margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withOpacity(0.1))),
      child: Row(children: [
        Container(width: 4, height: 36, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4))),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 4),
          Text('${_statusLabel(status)} • ${_parseDate(post['date'])}', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
        ])),
        if (post['link'] != null) IconButton(onPressed: () => _openUrl(post['link']), icon: const Icon(Icons.open_in_new_rounded, size: 18, color: AppColors.primary)),
      ]),
    );
  }

  Widget _buildEmptyDay() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.event_available_rounded, size: 48, color: Colors.white.withOpacity(0.15)),
          const SizedBox(height: 12),
          Text('Ngày này không có bài viết',
              style: GoogleFonts.inter(fontSize: 14, color: AppColors.textMuted)),
        ],
      ),
    );
  }

  Widget _buildNotConfigured() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.settings_rounded, size: 48, color: Colors.white.withOpacity(0.15)),
            const SizedBox(height: 12),
            Text('Chưa kết nối WordPress',
                style: GoogleFonts.outfit(
                    fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 8),
            Text('Vui lòng cấu hình WordPress trong Cài đặt để xem lịch đăng bài.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }

  String _parseDate(dynamic raw) {
    try {
      return DateFormat('HH:mm').format(DateTime.parse(raw.toString()));
    } catch (_) {
      return '';
    }
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}
