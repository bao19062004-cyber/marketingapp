import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/services/auth_service.dart';
import '../widgets/sidebar_menu.dart';
import 'login_screen.dart';
import 'dashboard_screen.dart';
import 'settings_screen.dart';
import 'wordpress_post_screen.dart';
import 'wordpress_management_screen.dart';
import 'calendar_screen.dart';
import 'category_tag_screen.dart';
import 'media_library_screen.dart';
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
    final bool isMobile = MediaQuery.of(context).size.width < 800;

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
      // 3: Quản lý WP
      const WordPressManagementScreen(),
      // 4: Danh mục & Thẻ
      const CategoryTagScreen(),
      // 5: Thư viện Media
      const MediaLibraryScreen(),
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
        appBar: AppBar(
          backgroundColor: const Color(0xFF1E293B),
          elevation: 0,
          leading: Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.menu_rounded, color: Colors.white),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          ),
          title: Text(
            'MKT App',
            style: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
        drawer: Drawer(
          width: 280,
          backgroundColor: const Color(0xFF0F172A),
          child: sidebar,
        ),
        body: content,
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Row(
        children: [
          sidebar,
          Expanded(child: content),
        ],
      ),
    );
  }
}
