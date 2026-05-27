import 'package:flutter/material.dart';
import 'dart:ui';
import 'dart:convert';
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

    // Load local scheduled social posts
    final String? socialJson = prefs.getString('scheduled_social_posts');
    List<Map<String, dynamic>> socialPosts = [];
    if (socialJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(socialJson);
        socialPosts = decoded.map((e) => Map<String, dynamic>.from(e)).toList();
      } catch (_) {}
    }

    if (url.isEmpty || user.isEmpty || pass.isEmpty) {
      if (mounted) {
        setState(() {
          _allPosts = socialPosts;
          _isConfigured = socialPosts.isNotEmpty;
          _isLoading = false;
        });
      }
      return;
    }

    if (mounted) setState(() { _isLoading = true; _isConfigured = true; });

    try {
      final svc = WordPressService(siteUrl: url, username: user, appPassword: pass);
      // Fetch up to 50 posts (publish + future + draft)
      final wpPosts = await svc.getPosts(perPage: 50);
      final merged = [...socialPosts, ...wpPosts];
      if (mounted) setState(() { _allPosts = merged; _isLoading = false; });
    } catch (_) {
      if (mounted) setState(() { _allPosts = socialPosts; _isLoading = false; });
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
      case 'future': return const Color(0xFFF59E0B); // Amber
      case 'draft':  return AppColors.textMuted;
      default:       return AppColors.success; // Emerald
    }
  }

  String _statusLabel(String? status) {
    switch (status) {
      case 'future': return 'Hẹn giờ';
      case 'draft':  return 'Bản nháp';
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
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          children: [
            // Background Orbs
            Positioned(
              top: -100,
              right: -50,
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withOpacity(0.08),
                ),
              ),
            ),
            Positioned(
              top: 300,
              left: -80,
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.secondary.withOpacity(0.05),
                ),
              ),
            ),
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 90, sigmaY: 90),
                child: const SizedBox(),
              ),
            ),

            SafeArea(
              child: Column(
                children: [
                  _buildHeader(),
                  const SizedBox(height: 16),
                  _buildMonthNav(),
                  const SizedBox(height: 18),
                  _buildWeekdayRow(),
                  const SizedBox(height: 6),
                  _buildCalendarGrid(),
                  const SizedBox(height: 16),
                  const Divider(height: 1, color: AppColors.border),
                  Expanded(child: _buildPostList()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Lịch trình Phát hành',
                  style: GoogleFonts.outfit(
                    fontSize: 28, 
                    fontWeight: FontWeight.w900, 
                    color: Colors.white,
                    letterSpacing: -0.5,
                  )
                ),
                const SizedBox(height: 4),
                Text(
                  'Tổng quan các bài viết trên hệ thống WordPress của bạn',
                  style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary)
                ),
              ],
            ),
          ),
          if (_isLoading)
            const SizedBox(
              width: 22, height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.primary),
            )
          else
            IconButton(
              onPressed: _loadPosts,
              icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
              tooltip: 'Làm mới lịch',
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
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.015),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.04)),
        ),
        child: Row(
          children: [
            _navBtn(Icons.chevron_left_rounded, _prevMonth),
            Expanded(
              child: Center(
                child: Text(
                  label,
                  style: GoogleFonts.outfit(
                    fontSize: 16.5, 
                    fontWeight: FontWeight.w800, 
                    color: Colors.white
                  ),
                ),
              ),
            ),
            _navBtn(Icons.chevron_right_rounded, _nextMonth),
          ],
        ),
      ),
    );
  }

  Widget _navBtn(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.white.withOpacity(0.03),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }

  Widget _buildWeekdayRow() {
    const days = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: days.map((d) => Expanded(
          child: Center(
            child: Text(
              d,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: d == 'CN' ? AppColors.primary : AppColors.textMuted
              )
            ),
          ),
        )).toList(),
      ),
    );
  }

  Widget _buildCalendarGrid() {
    final firstDay = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final startOffset = (firstDay.weekday - 1) % 7;
    final daysInMonth = DateUtils.getDaysInMonth(_focusedMonth.year, _focusedMonth.month);
    final totalCells = startOffset + daysInMonth;
    final rows = (totalCells / 7).ceil();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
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
                    margin: const EdgeInsets.all(4),
                    height: 50,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: isSelected
                          ? AppColors.primaryGradient
                          : null,
                      color: !isSelected && isToday
                          ? Colors.white.withOpacity(0.06)
                          : Colors.transparent,
                      border: Border.all(
                        color: isSelected
                            ? Colors.white.withOpacity(0.3)
                            : isToday
                                ? Colors.white.withOpacity(0.15)
                                : Colors.transparent,
                        width: 1.2,
                      ),
                      boxShadow: isSelected ? [
                        BoxShadow(color: AppColors.primary.withOpacity(0.2), blurRadius: 8, offset: const Offset(0, 3))
                      ] : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$dayNum',
                          style: GoogleFonts.inter(
                            fontSize: 13.5,
                            fontWeight: isSelected || isToday ? FontWeight.w800 : FontWeight.w500,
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
                                width: 4.5, 
                                height: 4.5,
                                margin: const EdgeInsets.symmetric(horizontal: 1),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isSelected ? Colors.white : _statusColor(p['status']),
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
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dayLabel.toUpperCase(),
                      style: GoogleFonts.inter(
                        fontSize: 11, 
                        fontWeight: FontWeight.w800, 
                        color: AppColors.primary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      posts.isEmpty ? 'Không có lịch trình' : 'Lịch trình (${posts.length} bài viết)',
                      style: GoogleFonts.outfit(
                        fontSize: 17, 
                        fontWeight: FontWeight.w800, 
                        color: Colors.white
                      ),
                    ),
                  ],
                ),
              ),
              // Legend
              _legend(AppColors.success, 'Đã đăng'),
              const SizedBox(width: 6),
              _legend(const Color(0xFFF59E0B), 'Hẹn giờ'),
              const SizedBox(width: 6),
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
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      physics: const BouncingScrollPhysics(),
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
          width: 6, height: 6,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 4),
        Text(
          label, 
          style: GoogleFonts.inter(
            fontSize: 10, 
            color: AppColors.textMuted,
            fontWeight: FontWeight.bold
          )
        ),
      ],
    );
  }

  Widget _buildPlatformBadge(String platform) {
    Color color;
    IconData icon;

    switch (platform.toLowerCase()) {
      case 'wordpress':
        color = const Color(0xFF21759B);
        icon = Icons.language_rounded;
        break;
      case 'facebook':
        color = const Color(0xFF1877F2);
        icon = Icons.facebook_rounded;
        break;
      case 'instagram':
        color = const Color(0xFFE1306C);
        icon = Icons.camera_alt_rounded;
        break;
      case 'both':
        color = AppColors.primary;
        icon = Icons.rocket_launch_rounded;
        break;
      default:
        color = AppColors.primary;
        icon = Icons.device_hub_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.2), width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 4),
          Text(
            platform.toUpperCase(),
            style: GoogleFonts.inter(
              fontSize: 8,
              fontWeight: FontWeight.w900,
              color: color,
              letterSpacing: 0.5
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPostCard(Map<String, dynamic> post) {
    final title = post['title']?['rendered'] ?? 'Không tiêu đề';
    final status = post['status'] as String?;
    final color = _statusColor(status);
    final platform = post['platform'] as String?;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12), 
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.015), 
        borderRadius: BorderRadius.circular(16), 
        border: Border.all(color: Colors.white.withOpacity(0.04)),
      ),
      child: Row(
        children: [
          Container(
            width: 4, 
            height: 38, 
            decoration: BoxDecoration(
              color: color, 
              borderRadius: BorderRadius.circular(4),
              boxShadow: [
                BoxShadow(color: color.withOpacity(0.4), blurRadius: 4),
              ],
            )
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, 
              children: [
                Text(
                  title, 
                  maxLines: 1, 
                  overflow: TextOverflow.ellipsis, 
                  style: GoogleFonts.inter(fontSize: 13.5, fontWeight: FontWeight.bold, color: Colors.white)
                ),
                const SizedBox(height: 4),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _statusLabel(status).toUpperCase(),
                          style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w900, color: color),
                        ),
                      ),
                      if (platform != null) ...[
                        const SizedBox(width: 8),
                        _buildPlatformBadge(platform),
                      ],
                      const SizedBox(width: 8),
                      Text(
                        _parseDate(post['date']), 
                        style: GoogleFonts.inter(fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.w600)
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (post['link'] != null) 
            Material(
              color: Colors.white.withOpacity(0.03),
              borderRadius: BorderRadius.circular(10),
              child: IconButton(
                onPressed: () => _openUrl(post['link']), 
                icon: const Icon(Icons.open_in_new_rounded, size: 16, color: AppColors.primary),
                tooltip: 'Xem bài viết',
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyDay() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.calendar_today_rounded, size: 40, color: Colors.white.withOpacity(0.12)),
          const SizedBox(height: 14),
          Text(
            'Không có bài viết được lên lịch',
            style: GoogleFonts.inter(fontSize: 13, color: AppColors.textMuted, fontWeight: FontWeight.w500)
          ),
        ],
      ),
    );
  }

  Widget _buildNotConfigured() {
    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.link_off_rounded, size: 40, color: Colors.white.withOpacity(0.12)),
              const SizedBox(height: 14),
              Text(
                'Yêu cầu kết nối WordPress',
                style: GoogleFonts.outfit(
                  fontSize: 16, 
                  fontWeight: FontWeight.bold, 
                  color: Colors.white
                )
              ),
              const SizedBox(height: 6),
              Text(
                'Hãy định cấu hình tài khoản WordPress của bạn tại mục Cài đặt để đồng bộ và hiển thị lịch đăng bài.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(fontSize: 12.5, color: AppColors.textSecondary, height: 1.45),
              ),
            ],
          ),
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
