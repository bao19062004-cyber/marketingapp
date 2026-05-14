import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/services/wordpress_service.dart';
import '../../core/theme/app_colors.dart';
import '../widgets/glass_card.dart';

class WordPressManagementScreen extends StatefulWidget {
  const WordPressManagementScreen({super.key});

  @override
  State<WordPressManagementScreen> createState() => _WordPressManagementScreenState();
}

class _WordPressManagementScreenState extends State<WordPressManagementScreen> {
  late WordPressService _service;
  List<Map<String, dynamic>> _posts = [];
  bool _isLoading = false;
  bool _isConfigured = false;
  String _currentFilter = 'all';

  @override
  void initState() {
    super.initState();
    _initService();
  }

  Future<void> _initService() async {
    final prefs = await SharedPreferences.getInstance();
    final url = prefs.getString('wp_site_url') ?? '';
    final user = prefs.getString('wp_username') ?? '';
    final pass = prefs.getString('wp_password') ?? '';

    if (url.isNotEmpty && user.isNotEmpty && pass.isNotEmpty) {
      _service = WordPressService(siteUrl: url, username: user, appPassword: pass);
      setState(() => _isConfigured = true);
      _fetchPosts();
    } else {
      setState(() => _isConfigured = false);
    }
  }

  Future<void> _fetchPosts() async {
    if (!_isConfigured) return;
    setState(() => _isLoading = true);
    try {
      final posts = await _service.getPosts();
      setState(() => _posts = posts);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deletePost(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận xóa'),
        content: const Text('Bạn có chắc chắn muốn xóa bài viết này vĩnh viễn?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Xóa', style: TextStyle(color: AppColors.error))),
        ],
      ),
    );

    if (confirm == true) {
      final res = await _service.deletePost(id);
      if (res['success']) {
        _fetchPosts();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã xóa thành công!')));
      }
    }
  }

  Future<void> _changeStatus(int id, String currentStatus) async {
    final newStatus = currentStatus == 'publish' ? 'draft' : 'publish';
    final res = await _service.updatePost(postId: id, status: newStatus);
    if (res['success']) {
      _fetchPosts();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Đã chuyển sang ${newStatus == 'publish' ? "Công khai" : "Bản nháp"}!')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: AppColors.background),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            if (_isConfigured && !_isLoading) _buildFilterChips(),
            Expanded(
              child: !_isConfigured
                  ? _buildEmptyState('Chưa cấu hình WordPress. Vui lòng vào phần Đăng bài để thiết lập.')
                  : _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _posts.isEmpty
                          ? _buildEmptyState('Không có bài viết nào.')
                          : _buildPostsList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Quản lý WordPress', style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
              Text('Danh sách bài viết từ website của bạn', style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 13)),
            ],
          ),
          IconButton(onPressed: _fetchPosts, icon: const Icon(Icons.refresh_rounded, color: AppColors.primary)),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    final filters = [
      {'id': 'all', 'label': 'Tất cả'},
      {'id': 'publish', 'label': 'Đã đăng'},
      {'id': 'future', 'label': 'Hẹn giờ'},
      {'id': 'draft', 'label': 'Bản nháp'},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 24).copyWith(bottom: 16),
      child: Row(
        children: filters.map((f) {
          final isSelected = _currentFilter == f['id'];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(
                f['label']!,
                style: TextStyle(
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              selected: isSelected,
              selectedColor: AppColors.primary,
              backgroundColor: Colors.white.withOpacity(0.05),
              side: BorderSide.none,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              onSelected: (val) {
                if (val) setState(() => _currentFilter = f['id']!);
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyState(String msg) {
    return Center(child: Padding(padding: const EdgeInsets.all(40), child: Text(msg, textAlign: TextAlign.center, style: TextStyle(color: AppColors.textMuted))));
  }

  Widget _buildPostsList() {
    final displayedPosts = _posts.where((p) {
      if (_currentFilter == 'all') return true;
      final status = p['status'] ?? 'publish';
      return status == _currentFilter;
    }).toList();

    if (displayedPosts.isEmpty) return _buildEmptyState('Không có bài viết nào trong mục này.');

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      itemCount: displayedPosts.length,
      itemBuilder: (context, index) {
        final post = displayedPosts[index];
        final title = post['title']['rendered'] ?? 'Không tiêu đề';
        final status = post['status'] ?? 'publish';
        final date = DateTime.parse(post['date']);
        
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _buildStatusBadge(status),
                    const Spacer(),
                    Text(DateFormat('dd/MM/yyyy').format(date), style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  ],
                ),
                const SizedBox(height: 12),
                Text(title, style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary), maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () => _changeStatus(post['id'], status),
                      icon: Icon(status == 'publish' ? Icons.visibility_off_rounded : (status == 'future' ? Icons.schedule_send_rounded : Icons.visibility_rounded), size: 16),
                      label: Text(status == 'publish' ? 'Gỡ bài' : (status == 'future' ? 'Đăng ngay' : 'Đăng bài')),
                      style: TextButton.styleFrom(foregroundColor: status == 'publish' ? AppColors.warning : (status == 'future' ? AppColors.primary : AppColors.success)),
                    ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: () => _deletePost(post['id']),
                      icon: const Icon(Icons.delete_outline_rounded, size: 16),
                      label: const Text('Xóa'),
                      style: TextButton.styleFrom(foregroundColor: AppColors.error),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusBadge(String status) {
    String label = 'BẢN NHÁP';
    Color color = AppColors.warning;
    
    if (status == 'publish') {
      label = 'CÔNG KHAI';
      color = AppColors.success;
    } else if (status == 'future') {
      label = 'HẸN GIỜ';
      color = AppColors.primary;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }
}
