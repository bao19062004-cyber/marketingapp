import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/services/history_service.dart';
import '../../core/theme/app_colors.dart';
import '../widgets/glass_card.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final HistoryService _historyService = HistoryService();
  List<HistoryItem> _history = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    final history = await _historyService.getHistory();
    setState(() {
      _history = history;
      _isLoading = false;
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Background Gradient Orbs
          Positioned(
            top: -120,
            left: -50,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withOpacity(0.08),
              ),
            ),
          ),
          Positioned(
            bottom: -80,
            right: -50,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accent.withOpacity(0.06),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                _buildTabBar(),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    physics: const BouncingScrollPhysics(),
                    children: [
                      _buildHistoryList('wordpress'),
                      _buildHistoryList('social'),
                      _buildHistoryList('image'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nhật ký hoạt động',
                  style: GoogleFonts.outfit(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Lịch sử tạo nội dung và hình ảnh của hệ thống',
                  style: GoogleFonts.inter(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Material(
            color: Colors.white.withOpacity(0.03),
            borderRadius: BorderRadius.circular(12),
            child: IconButton(
              onPressed: _loadHistory,
              icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
              tooltip: 'Làm mới nhật ký',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.015),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.04)),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: AppColors.primaryGradient,
          boxShadow: [
            BoxShadow(color: AppColors.primary.withOpacity(0.18), blurRadius: 10, offset: const Offset(0, 3)),
          ],
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: Colors.white,
        unselectedLabelColor: AppColors.textMuted,
        labelStyle: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13),
        dividerColor: Colors.transparent,
        tabs: const [
          Tab(text: 'Lịch sử WordPress'),
          Tab(text: 'Mạng xã hội'),
          Tab(text: 'Hình ảnh AI'),
        ],
      ),
    );
  }

  Widget _buildHistoryList(String filterType) {
    List<HistoryItem> filteredHistory = [];
    if (filterType == 'wordpress') {
      filteredHistory = _history.where((item) => item.platform.toLowerCase() == 'wordpress').toList();
    } else if (filterType == 'social') {
      filteredHistory = _history.where((item) => item.platform.toLowerCase() == 'facebook' || item.platform.toLowerCase() == 'instagram').toList();
    } else if (filterType == 'image') {
      filteredHistory = _history.where((item) => item.type == 'image' && item.platform.toLowerCase() != 'wordpress' && item.platform.toLowerCase() != 'facebook' && item.platform.toLowerCase() != 'instagram').toList();
    }

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }

    if (filteredHistory.isEmpty) {
      return _buildEmptyState(filterType);
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      physics: const BouncingScrollPhysics(),
      itemCount: filteredHistory.length,
      itemBuilder: (context, index) {
        final item = filteredHistory[index];
        return _buildHistoryItem(item);
      },
    );
  }

  Widget _buildEmptyState(String filterType) {
    IconData icon;
    String text;
    
    if (filterType == 'wordpress') {
      icon = Icons.language_rounded;
      text = 'Không có nhật ký WordPress';
    } else if (filterType == 'social') {
      icon = Icons.facebook_rounded;
      text = 'Không có nhật ký Mạng xã hội';
    } else {
      icon = Icons.photo_library_outlined;
      text = 'Không có nhật ký hình ảnh AI';
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: Colors.white.withOpacity(0.12),
            size: 48,
          ),
          const SizedBox(height: 16),
          Text(
            text,
            style: GoogleFonts.inter(color: AppColors.textMuted, fontSize: 13.5, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryItem(HistoryItem item) {
    final dateStr = DateFormat('HH:mm, dd/MM/yyyy').format(item.dateTime);
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GlassCard(
        opacity: 0.025,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.imageUrl != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white.withOpacity(0.08)),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: _buildThumbnail(item.imageUrl!),
                      ),
                    ),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _buildPlatformBadge(item.platform),
                          const Spacer(),
                          Text(
                            dateStr,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w600
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item.title,
                        style: GoogleFonts.inter(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.content,
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                          height: 1.4
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (item.link != null) ...[
              const SizedBox(height: 14),
              const Divider(color: AppColors.border, height: 1),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: () => _launchURL(item.link!),
                    icon: const Icon(Icons.open_in_new_rounded, size: 14),
                    label: Text(item.platform.toLowerCase() == 'wordpress' ? 'Xem trên Website' : 'Xem bài đăng'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      padding: EdgeInsets.zero,
                      textStyle: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Icon(Icons.check_circle_rounded, color: AppColors.success.withOpacity(0.8), size: 16),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildThumbnail(String url) {
    if (url.startsWith('http')) {
      return Image.network(
        url,
        width: 72,
        height: 72,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _buildErrorThumbnail(),
      );
    }
    return Container(
      width: 72,
      height: 72,
      color: Colors.white.withOpacity(0.04),
      child: const Icon(Icons.photo_rounded, color: AppColors.textMuted, size: 20),
    );
  }

  Widget _buildErrorThumbnail() {
    return Container(
      width: 72,
      height: 72,
      color: Colors.white.withOpacity(0.04),
      child: const Icon(Icons.broken_image_outlined, color: AppColors.textMuted, size: 20),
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
      default:
        color = AppColors.primary;
        icon = Icons.device_hub_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.2), width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            platform.toUpperCase(),
            style: GoogleFonts.inter(
              fontSize: 9,
              fontWeight: FontWeight.w900,
              color: color,
              letterSpacing: 0.5
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _launchURL(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }
}
