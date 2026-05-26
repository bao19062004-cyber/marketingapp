import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/services/wordpress_service.dart';
import '../../data/services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_colors.dart';

class DashboardScreen extends StatefulWidget {
  final Function(int)? onNavigate;
  const DashboardScreen({
    super.key,
    this.onNavigate,
  });

  @override
  State<DashboardScreen> createState() => DashboardScreenState();
}

class DashboardScreenState extends State<DashboardScreen> with SingleTickerProviderStateMixin {
  Map<String, dynamic>? _accountInfo;
  List<dynamic> _recentActivity = [];
  List<Map<String, dynamic>> _recentWpPosts = [];
  bool _isLoading = false;
  bool _isLoadingWp = false;
  bool _isWpConfigured = false;
  bool _isGroqConfigured = false;
  int _aiImageCount = 0;
  
  AnimationController? _animController;
  Animation<double>? _fadeAnim;
  Animation<Offset>? _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _animController!, curve: Curves.easeOut));
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero).animate(CurvedAnimation(parent: _animController!, curve: Curves.easeOutCubic));
    
    _animController!.forward();
    refreshData();
  }

  @override
  void dispose() {
    _animController?.dispose();
    super.dispose();
  }

  Future<void> refreshData() async {
    _fetchWpData();
  }

  Future<void> _fetchWpData() async {
    final prefs = await SharedPreferences.getInstance();
    final url = prefs.getString('wp_site_url') ?? '';
    final user = prefs.getString('wp_username') ?? '';
    final pass = prefs.getString('wp_password') ?? '';
    final groqKey = prefs.getString('wp_groq_key') ?? '';
    final aiImageCount = prefs.getInt('ai_image_count') ?? 0;

    if (mounted) setState(() {
      _isGroqConfigured = groqKey.isNotEmpty;
      _aiImageCount = aiImageCount;
    });

    if (url.isEmpty || user.isEmpty || pass.isEmpty) {
      if (mounted) setState(() => _isWpConfigured = false);
      return;
    }

    if (mounted) setState(() {
      _isWpConfigured = true;
      _isLoadingWp = true;
    });
    
    try {
      final wpService = WordPressService(siteUrl: url, username: user, appPassword: pass);
      final posts = await wpService.getPosts();
      if (mounted) {
        setState(() {
          _recentWpPosts = posts;
          _isLoadingWp = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingWp = false);
    }
  }

  String _getGreeting() {
    var hour = DateTime.now().hour;
    if (hour < 12) return 'Chào buổi sáng';
    if (hour < 18) return 'Chào buổi chiều';
    return 'Chào buổi tối';
  }

  @override
  Widget build(BuildContext context) {
    if (_animController == null) {
      _animController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
      _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _animController!, curve: Curves.easeOut));
      _slideAnim = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero).animate(CurvedAnimation(parent: _animController!, curve: Curves.easeOutCubic));
      _animController!.forward();
    }

    final userName = AuthService().currentUser?.displayName?.split(' ').first ?? "bạn";

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Background Orbs for Premium feel
          Positioned(
            top: -100,
            left: -50,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withOpacity(0.15),
              ),
            ),
          ),
          Positioned(
            top: 200,
            right: -100,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFE1306C).withOpacity(0.1),
              ),
            ),
          ),
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
              child: const SizedBox(),
            ),
          ),

          SafeArea(
            child: RefreshIndicator(
              onRefresh: refreshData,
              color: AppColors.primary,
              backgroundColor: AppColors.surface,
              child: FadeTransition(
                opacity: _fadeAnim!,
                child: SlideTransition(
                  position: _slideAnim!,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(left: 24, right: 24, top: 16, bottom: 40),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header Area
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${_getGreeting()}, $userName 👋',
                                    style: GoogleFonts.inter(
                                      color: AppColors.textSecondary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Khám phá hôm nay',
                                    style: GoogleFonts.outfit(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            _buildAccountAvatar(),
                          ],
                        ),
                        const SizedBox(height: 36),

                        // Hero Banner
                        _buildHeroBanner(),
                        const SizedBox(height: 36),

                        // Stats Title
                        Text(
                          'Hiệu suất',
                          style: GoogleFonts.outfit(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 16),
                        
                        // Premium Stat Grid
                        Row(
                          children: [
                            Expanded(child: _buildPremiumStatCard('Tổng bài viết', (_recentWpPosts.length).toString(), '+12%', AppColors.primary, Icons.article_rounded)),
                            const SizedBox(width: 16),
                            Expanded(child: _buildPremiumStatCard('Hình ảnh AI', _aiImageCount.toString(), 'Mới', const Color(0xFF8B5CF6), Icons.auto_awesome_rounded)),
                          ],
                        ),
                        const SizedBox(height: 36),

                        // System Status
                        Text(
                          'Trạng thái hệ thống',
                          style: GoogleFonts.outfit(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _buildStatusTile(
                                'WordPress',
                                _isWpConfigured ? 'Đã kết nối' : 'Đang chờ cấu hình',
                                _isWpConfigured,
                                AppColors.primary,
                                Icons.language_rounded,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildStatusTile(
                                'AI Service (Groq)',
                                _isGroqConfigured ? 'Sẵn sàng hoạt động' : 'Chưa có API Key',
                                _isGroqConfigured,
                                const Color(0xFF8B5CF6),
                                Icons.auto_awesome_rounded,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 36),

                        // Horizontal Activity Feed
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Hoạt động gần đây',
                              style: GoogleFonts.outfit(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            if (_isLoading || _isLoadingWp)
                              const SizedBox(
                                width: 16, height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        
                        if (!_isLoading && !_isLoadingWp && _recentActivity.isEmpty && _recentWpPosts.isEmpty)
                          _buildEmptyState()
                        else
                          SizedBox(
                            height: 140,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              clipBehavior: Clip.none,
                              children: [
                                ..._recentWpPosts.take(3).map((post) => _buildActivityCard(
                                  post['title']['rendered'] ?? "Bài viết WP",
                                  'WordPress',
                                  DateFormat('dd/MM - HH:mm').format(DateTime.parse(post['date'])),
                                  AppColors.primary,
                                  Icons.language_rounded,
                                  url: post['link'] ?? post['guid']?['rendered'] ?? '',
                                )),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountAvatar() {
    final googleUser = AuthService().currentUser;
    final googlePhotoUrl = googleUser?.photoUrl;
    final displayUrl = googlePhotoUrl;

    return Container(
      width: 48,
      height: 48,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppColors.primaryGradient,
        boxShadow: [
          BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: CircleAvatar(
        backgroundColor: AppColors.surface,
        backgroundImage: displayUrl != null ? NetworkImage(displayUrl) : null,
        child: displayUrl == null ? const Icon(Icons.person, color: Colors.white) : null,
      ),
    );
  }

  Widget _buildHeroBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: [AppColors.primary.withOpacity(0.8), const Color(0xFF8B5CF6).withOpacity(0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(color: AppColors.primary.withOpacity(0.25), blurRadius: 20, offset: const Offset(0, 10)),
        ],
      ),
      child: Stack(
        children: [
          // Decorative icon
          Positioned(
            right: -20,
            top: -20,
            child: Icon(Icons.rocket_launch_rounded, size: 100, color: Colors.white.withOpacity(0.1)),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
                child: Text('TÍNH NĂNG MỚI', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: 1)),
              ),
              const SizedBox(height: 16),
              Text('Viết bài chuẩn SEO\nvới AI', style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white, height: 1.2)),
              const SizedBox(height: 8),
              Text('Tạo hình ảnh và nội dung chất lượng cao chỉ với 1 cú click chuột.', style: GoogleFonts.inter(fontSize: 13, color: Colors.white.withOpacity(0.8))),
              const SizedBox(height: 20),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    if (widget.onNavigate != null) {
                      widget.onNavigate!(2); // Chuyển sang Tab WordPress (Viết bài AI)
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Thử ngay', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
                        const SizedBox(width: 6),
                        const Icon(Icons.arrow_forward_rounded, color: AppColors.primary, size: 16),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPremiumStatCard(String label, String value, String growth, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: color, size: 18),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: AppColors.success.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
                child: Text(growth, style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.success)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(value, style: GoogleFonts.outfit(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 2),
          Text(label, style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  Widget _buildStatusTile(String title, String subtitle, bool isConnected, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.02),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const Spacer(),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isConnected ? AppColors.success : AppColors.error,
                  boxShadow: [
                    BoxShadow(color: (isConnected ? AppColors.success : AppColors.error).withOpacity(0.5), blurRadius: 4),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(title, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 4),
          Text(subtitle, style: GoogleFonts.inter(fontSize: 11, color: isConnected ? AppColors.textSecondary : AppColors.error)),
        ],
      ),
    );
  }

  Widget _buildActivityCard(String title, String type, String time, Color color, IconData icon, {String url = ''}) {
    Future<void> openUrl() async {
      if (url.isEmpty) return;
      final uri = Uri.tryParse(url);
      if (uri != null && await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }

    return GestureDetector(
      onTap: url.isNotEmpty ? openUrl : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 200,
        margin: const EdgeInsets.only(right: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.03),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: url.isNotEmpty ? color.withOpacity(0.25) : Colors.white.withOpacity(0.05)),
          boxShadow: url.isNotEmpty
              ? [BoxShadow(color: color.withOpacity(0.08), blurRadius: 12, offset: const Offset(0, 4))]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(type, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: color), overflow: TextOverflow.ellipsis),
                ),
                if (url.isNotEmpty)
                  Icon(Icons.open_in_new_rounded, color: color.withOpacity(0.6), size: 12),
              ],
            ),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.white, height: 1.4),
            ),
            Text(time, style: GoogleFonts.inter(fontSize: 11, color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.02),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        children: [
          Icon(Icons.monitor_heart_outlined, size: 48, color: Colors.white.withOpacity(0.2)),
          const SizedBox(height: 16),
          Text("Chưa có hoạt động nào", style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 8),
          Text("Các bài viết mới của bạn sẽ xuất hiện ở đây.", textAlign: TextAlign.center, style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
