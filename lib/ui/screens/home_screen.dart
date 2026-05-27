import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/services/auth_service.dart';
import '../../core/theme/app_colors.dart';
import '../widgets/sidebar_menu.dart';
import 'login_screen.dart';
import 'dashboard_screen.dart';
import 'settings_screen.dart';
import 'wordpress_post_screen.dart';
import 'calendar_screen.dart';
import 'history_screen.dart';
import 'social_media_screen.dart';

class ComingSoonScreen extends StatelessWidget {
  final String title;
  const ComingSoonScreen({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.construction_rounded, size: 80, color: Color(0xFF38BDF8)),
            const SizedBox(height: 24),
            Text(title, style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 8),
            Text('Tính năng này đang được phát triển.', style: GoogleFonts.inter(fontSize: 14, color: Colors.white60)),
          ],
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  final AuthService _authService = AuthService();

  // Lưu trữ Token và ID tập trung để dùng chung giữa các Tab
  final TextEditingController _wpUrlController = TextEditingController();
  final TextEditingController _wpUserController = TextEditingController();
  final TextEditingController _wpPassController = TextEditingController();

  // Key để gọi reload từ bên ngoài
  final GlobalKey<WordPressPostScreenState> _wpPostKey = GlobalKey();
  final GlobalKey<DashboardScreenState> _dashboardKey = GlobalKey();

  void _onTabSelected(int index) {
    setState(() => _selectedIndex = index);
    if (index == 0) _dashboardKey.currentState?.refreshData();
    // Khi chuyển sang tab Cài đặt
    if (index == 1) {
      _reloadWpControllers();
    }
    // Khi chuyển sang tab Đăng bài WP
    if (index == 2) {
      _wpPostKey.currentState?.loadSavedConfig();
    }
  }

  Future<void> _reloadWpControllers() async {
    final prefs = await SharedPreferences.getInstance();
    _wpUrlController.text = prefs.getString('wp_site_url') ?? '';
    _wpUserController.text = prefs.getString('wp_username') ?? '';
    _wpPassController.text = prefs.getString('wp_password') ?? '';
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _reloadWpControllers();
  }

  void _handleLogout() async {
    await _authService.signOut();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isMobile = MediaQuery.of(context).size.width < 1000;

    final List<Widget> pages = [
      DashboardScreen(
        key: _dashboardKey,
        onNavigate: _onTabSelected,
      ),
      // 1: Cài đặt
      SettingsScreen(
        wpUrlController: _wpUrlController,
        wpUserController: _wpUserController,
        wpPassController: _wpPassController,
      ),
      // 2: WordPress (AI Studio)
      WordPressPostScreen(key: _wpPostKey),
      // 3: placeholder (removed)
      const SizedBox(),
      // 4: placeholder (removed)
      const SizedBox(),
      // 5: placeholder (removed)
      const SizedBox(),
      // 6: Lịch đăng bài
      const CalendarScreen(),
      // 7: Lịch sử
      const HistoryScreen(),
      // 8: Mạng xã hội
      const SocialMediaScreen(),
    ];

    Widget sidebar = SidebarMenu(
      selectedIndex: _selectedIndex,
      onItemSelected: (index) {
        _onTabSelected(index);
        if (isMobile) Navigator.pop(context);
      },
      onLogout: _handleLogout,
    );

    Widget content = IndexedStack(
      index: _selectedIndex < pages.length ? _selectedIndex : 0,
      children: pages,
    );

    if (isMobile) {
      return Scaffold(
        backgroundColor: const Color(0xFF060913), // Deep space background
        appBar: AppBar(
          backgroundColor: const Color(0xFF0F172A).withOpacity(0.4),
          elevation: 0,
          leading: Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.menu_rounded, color: Colors.white),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          ),
          title: Text(
            'NexPost',
            style: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: 0.5,
            ),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout_rounded, color: AppColors.error, size: 20),
              onPressed: _handleLogout,
              tooltip: 'Đăng xuất',
            ),
            const SizedBox(width: 8),
          ],
        ),
        drawer: Drawer(
          width: 280,
          backgroundColor: const Color(0xFF0F172A),
          child: sidebar,
        ),
        body: SafeArea(child: content),
        bottomNavigationBar: _buildMobileBottomBar(context),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF060913), // Deep space background
      body: SafeArea(
        child: Column(
          children: [
            _buildTopNavBar(context),
            Expanded(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: AppColors.surface.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white.withOpacity(0.04)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    )
                  ],
                ),
                child: content,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopNavBar(BuildContext context) {
    final List<({IconData icon, String label, int index})> navItems = [
      (icon: Icons.dashboard_rounded, label: 'Trang chủ', index: 0),
      (icon: Icons.facebook_rounded, label: 'Mạng xã hội', index: 8),
      (icon: Icons.auto_awesome_rounded, label: 'AI Studio', index: 2),
      (icon: Icons.calendar_month_rounded, label: 'Lịch đăng bài', index: 6),
      (icon: Icons.history_rounded, label: 'Lịch sử', index: 7),
      (icon: Icons.settings_rounded, label: 'Cài đặt', index: 1),
    ];

    return Container(
      height: 72,
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: AppColors.surface.withOpacity(0.25),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Logo
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      gradient: AppColors.primaryGradient,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.35),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        )
                      ],
                    ),
                    child: const Icon(Icons.rocket_launch_rounded, color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'NexPost',
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),

              // Navigation Center Pills
              Row(
                children: [
                  ...navItems.map((item) {
                    final isSelected = _selectedIndex == item.index;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: TextButton(
                        onPressed: () => _onTabSelected(item.index),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          backgroundColor: isSelected 
                              ? AppColors.primary.withOpacity(0.12) 
                              : Colors.transparent,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              item.icon, 
                              size: 16, 
                              color: isSelected ? AppColors.primary : AppColors.textMuted
                            ),
                            const SizedBox(width: 8),
                            Text(
                              item.label,
                              style: GoogleFonts.inter(
                                fontSize: 13.5,
                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                                color: isSelected ? AppColors.textPrimary : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                ],
              ),

              // Action buttons (Logout)
              IconButton(
                icon: const Icon(Icons.logout_rounded, color: AppColors.error, size: 20),
                onPressed: _handleLogout,
                tooltip: 'Đăng xuất',
              ),
            ],
          ),
        ),
      ),
    );
  }


  Widget _buildMobileBottomBar(BuildContext context) {
    final List<({IconData icon, String label, int index})> mobileItems = [
      (icon: Icons.dashboard_rounded, label: 'Trang chủ', index: 0),
      (icon: Icons.facebook_rounded, label: 'Mạng xã hội', index: 8),
      (icon: Icons.auto_awesome_rounded, label: 'AI Studio', index: 2),
      (icon: Icons.calendar_month_rounded, label: 'Lịch trình', index: 6),
      (icon: Icons.settings_rounded, label: 'Cài đặt', index: 1),
    ];

    return Container(
      height: 66,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.surface.withOpacity(0.35),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.35),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: mobileItems.map((item) {
              final isSelected = _selectedIndex == item.index;
              return Expanded(
                child: InkWell(
                  onTap: () => _onTabSelected(item.index),
                  borderRadius: BorderRadius.circular(16),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary.withOpacity(0.12) : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          item.icon, 
                          size: 20, 
                          color: isSelected ? AppColors.primary : AppColors.textMuted
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.label,
                          style: GoogleFonts.inter(
                            fontSize: 9.5,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected ? AppColors.textPrimary : AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
