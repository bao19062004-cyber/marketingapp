import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/services/auth_service.dart';
import '../../core/theme/app_colors.dart';
import '../widgets/glass_card.dart';
import 'login_screen.dart';

class SettingsScreen extends StatefulWidget {
  final TextEditingController? wpUrlController;
  final TextEditingController? wpUserController;
  final TextEditingController? wpPassController;

  const SettingsScreen({
    super.key,
    this.wpUrlController,
    this.wpUserController,
    this.wpPassController,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final AuthService _authService = AuthService();
  List<Map<String, String>> _savedSites = [];
  String _groqKey = '';

  @override
  void initState() {
    super.initState();
    _authService.onCurrentUserChanged.listen((user) {
      if (mounted) setState(() {});
    });
    _loadConfigs();
  }

  Future<void> _loadConfigs() async {
    final prefs = await SharedPreferences.getInstance();

    // Load active site
    if (widget.wpUrlController != null) widget.wpUrlController!.text = prefs.getString('wp_site_url') ?? '';
    if (widget.wpUserController != null) widget.wpUserController!.text = prefs.getString('wp_username') ?? '';
    if (widget.wpPassController != null) widget.wpPassController!.text = prefs.getString('wp_password') ?? '';

    // Load saved sites list
    final String? sitesJson = prefs.getString('wp_sites_list');
    _groqKey = prefs.getString('wp_groq_key') ?? '';

    if (sitesJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(sitesJson);
        _savedSites = decoded.map((e) => Map<String, String>.from(e)).toList();
      } catch (e) {
        _savedSites = [];
      }
    }

    // Auto-migrate active site to list if not present
    final activeUrl = widget.wpUrlController?.text.trim() ?? '';
    if (activeUrl.isNotEmpty && !_savedSites.any((s) => s['url'] == activeUrl)) {
      _savedSites.add({
        'url': activeUrl,
        'username': widget.wpUserController?.text.trim() ?? '',
        'password': widget.wpPassController?.text.trim() ?? '',
      });
      await prefs.setString('wp_sites_list', jsonEncode(_savedSites));
    }

    if (mounted) setState(() {});
  }

  Future<void> _saveActiveSite(String url, String username, String password) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('wp_site_url', url);
    await prefs.setString('wp_username', username);
    await prefs.setString('wp_password', password);
    widget.wpUrlController?.text = url;
    widget.wpUserController?.text = username;
    widget.wpPassController?.text = password;
    if (mounted) setState(() {});
  }

  Future<void> _saveSitesList() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('wp_sites_list', jsonEncode(_savedSites));
    if (mounted) setState(() {});
  }

  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Đăng xuất', style: GoogleFonts.outfit(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
        content: Text('Bạn có chắc muốn đăng xuất không?', style: GoogleFonts.inter(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Huỷ', style: GoogleFonts.inter(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Đăng xuất', style: GoogleFonts.inter(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _authService.signOut();
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;

    return Container(
      decoration: const BoxDecoration(color: AppColors.background),
      child: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Tiêu đề ──────────────────────────────────────────────
              Text('Cài đặt', style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
              const SizedBox(height: 4),
              Text('Quản lý tài khoản và kết nối', style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 13)),
              const SizedBox(height: 32),

              // ── Tài khoản Google ─────────────────────────────────────
              _sectionTitle('Tài khoản Google'),
              const SizedBox(height: 12),
              GlassCard(
                opacity: 0.04,
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: AppColors.primaryGradient,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: user?.photoUrl != null
                            ? Image.network(user!.photoUrl!, fit: BoxFit.cover)
                            : const Icon(Icons.person_rounded, color: Colors.white, size: 28),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.displayName ?? 'Khách',
                            style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user?.email ?? 'Chưa đăng nhập',
                            style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    if (user != null)
                      InkWell(
                        onTap: _handleLogout,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.error.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.error.withOpacity(0.3)),
                          ),
                          child: Text(
                            'Đăng xuất',
                            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.error),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // ── AI Service (Groq) ──────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _sectionTitle('AI Service (Groq)'),
                  InkWell(
                    onTap: _showGroqConfig,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF8B5CF6).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.edit_rounded, color: Color(0xFF8B5CF6), size: 14),
                          const SizedBox(width: 4),
                          Text('Cấu hình', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF8B5CF6))),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              
              GlassCard(
                opacity: 0.03,
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: const Color(0xFF8B5CF6).withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.auto_awesome_rounded, color: Color(0xFF8B5CF6), size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Groq API Key', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                          const SizedBox(height: 2),
                          Text(
                            _groqKey.isNotEmpty ? 'Đã kết nối API' : 'Chưa thiết lập',
                            style: GoogleFonts.inter(
                                fontSize: 11, color: _groqKey.isNotEmpty ? AppColors.success : AppColors.error),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      _groqKey.isNotEmpty ? Icons.check_circle_rounded : Icons.warning_rounded,
                      color: _groqKey.isNotEmpty ? AppColors.success : AppColors.error,
                      size: 20,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // ── Danh sách WordPress ─────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _sectionTitle('Website WordPress'),
                  InkWell(
                    onTap: () => _showWpConfig(),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.add_rounded, color: AppColors.primary, size: 16),
                          const SizedBox(width: 4),
                          Text('Thêm mới', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_savedSites.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Text('Chưa có website nào được lưu', style: GoogleFonts.inter(color: AppColors.textMuted)),
                  ),
                )
              else
                ..._savedSites.asMap().entries.map((entry) {
                  int index = entry.key;
                  Map<String, String> site = entry.value;
                  bool isActive = widget.wpUrlController?.text == site['url'];

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      onTap: () => _showSiteOptions(index, site),
                      borderRadius: BorderRadius.circular(16),
                      child: GlassCard(
                        opacity: isActive ? 0.08 : 0.03,
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                color: isActive ? AppColors.primary.withOpacity(0.2) : Colors.white.withOpacity(0.05),
                              ),
                              child: Icon(Icons.language_rounded, color: isActive ? AppColors.primary : Colors.white54, size: 22),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    site['url'] ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: isActive ? AppColors.primary : AppColors.textPrimary),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    site['username'] ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            if (isActive)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.success.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text('Đang dùng', style: GoogleFonts.inter(fontSize: 10, color: AppColors.success, fontWeight: FontWeight.w600)),
                              )
                            else
                              const Icon(Icons.more_vert_rounded, color: Colors.white24, size: 20),
                          ],
                        ),
                      ),
                    ),
                  );
                }),

              const SizedBox(height: 28),

              // ── Thông tin ứng dụng ────────────────────────────────────
              _sectionTitle('Thông tin ứng dụng'),
              const SizedBox(height: 12),
              GlassCard(
                opacity: 0.03,
                child: Column(
                  children: [
                    _infoRow('Phiên bản', '1.0.0 (Stable)'),
                    const Divider(color: AppColors.borderLight, height: 24),
                    _infoRow('Nền tảng', 'Flutter 3.x'),
                    const Divider(color: AppColors.borderLight, height: 24),
                    _infoRow('API dữ liệu', 'WordPress REST API'),
                  ],
                ),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.outfit(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.textMuted,
        letterSpacing: 0.8,
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary)),
        Text(value, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
      ],
    );
  }

  void _showSiteOptions(int index, Map<String, String> site) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.borderLight, borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: 16),
            Text(site['url'] ?? '', style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.check_circle_outline_rounded, color: AppColors.success),
              title: Text('Chọn làm mặc định', style: GoogleFonts.inter(color: AppColors.textPrimary)),
              onTap: () {
                _saveActiveSite(site['url'] ?? '', site['username'] ?? '', site['password'] ?? '');
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined, color: AppColors.primary),
              title: Text('Chỉnh sửa', style: GoogleFonts.inter(color: AppColors.textPrimary)),
              onTap: () {
                Navigator.pop(ctx);
                _showWpConfig(index: index, site: site);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
              title: Text('Xoá website này', style: GoogleFonts.inter(color: AppColors.error)),
              onTap: () {
                setState(() {
                  _savedSites.removeAt(index);
                  // If we deleted the active site, clear active config
                  if (widget.wpUrlController?.text == site['url']) {
                    _saveActiveSite('', '', '');
                  }
                  _saveSitesList();
                });
                Navigator.pop(ctx);
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _showWpConfig({int? index, Map<String, String>? site}) {
    final urlCtrl = TextEditingController(text: site?['url'] ?? '');
    final userCtrl = TextEditingController(text: site?['username'] ?? '');
    final passCtrl = TextEditingController(text: site?['password'] ?? '');
    bool _showPass = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setModal) => Container(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx2).viewInsets.bottom + 16, top: 24, left: 24, right: 24),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(color: AppColors.borderLight, borderRadius: BorderRadius.circular(4)),
                ),
              ),
              const SizedBox(height: 20),
              Text(index == null ? 'Thêm Website WordPress' : 'Sửa Website', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              const SizedBox(height: 4),
              Text('Nhập thông tin kết nối WordPress của bạn', style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary)),
              const SizedBox(height: 24),
              _modalField(urlCtrl, 'URL Website', 'https://yoursite.com', Icons.link_rounded, false, null),
              const SizedBox(height: 14),
              _modalField(userCtrl, 'Tên đăng nhập', 'admin', Icons.person_outline_rounded, false, null),
              const SizedBox(height: 14),
              _modalField(passCtrl, 'Application Password', '••••••••', Icons.key_rounded, !_showPass,
                  () => setModal(() => _showPass = !_showPass)),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () async {
                    if (urlCtrl.text.isEmpty) return;

                    final newSite = {
                      'url': urlCtrl.text.trim(),
                      'username': userCtrl.text.trim(),
                      'password': passCtrl.text.trim(),
                    };

                    if (index != null) {
                      _savedSites[index] = newSite;
                      // Update active config if it was the edited site
                      if (widget.wpUrlController?.text == site?['url']) {
                         _saveActiveSite(newSite['url']!, newSite['username']!, newSite['password']!);
                      }
                    } else {
                      _savedSites.add(newSite);
                      // Make default if it's the first site
                      if (_savedSites.length == 1) {
                         _saveActiveSite(newSite['url']!, newSite['username']!, newSite['password']!);
                      }
                    }
                    
                    await _saveSitesList();
                    if (mounted) Navigator.pop(ctx2);
                  },
                  child: Text('Lưu thông tin', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _showGroqConfig() {
    final keyCtrl = TextEditingController(text: _groqKey);
    bool _showPass = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setModal) => Container(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx2).viewInsets.bottom + 16, top: 24, left: 24, right: 24),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(color: AppColors.borderLight, borderRadius: BorderRadius.circular(4)),
                ),
              ),
              const SizedBox(height: 20),
              Text('Cấu hình AI Service', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              const SizedBox(height: 4),
              Text('Nhập Groq API Key để sử dụng tính năng sinh nội dung và ảnh bằng AI.', style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary)),
              const SizedBox(height: 24),
              _modalField(keyCtrl, 'GROQ API KEY', 'gsk_...', Icons.vpn_key_rounded, !_showPass,
                  () => setModal(() => _showPass = !_showPass)),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8B5CF6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () async {
                    final prefs = await SharedPreferences.getInstance();
                    final newKey = keyCtrl.text.trim();
                    await prefs.setString('wp_groq_key', newKey);
                    setState(() {
                      _groqKey = newKey;
                    });
                    if (mounted) Navigator.pop(ctx2);
                  },
                  child: Text('Lưu thông tin', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modalField(TextEditingController ctrl, String label, String hint, IconData icon, bool obscure, VoidCallback? togglePass) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary, letterSpacing: 0.5)),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          obscureText: obscure,
          style: GoogleFonts.inter(color: AppColors.textPrimary, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.inter(color: AppColors.textMuted, fontSize: 14),
            prefixIcon: Icon(icon, color: AppColors.textMuted, size: 18),
            suffixIcon: togglePass != null
                ? IconButton(
                    icon: Icon(obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: AppColors.textMuted, size: 18),
                    onPressed: togglePass,
                  )
                : null,
            filled: true,
            fillColor: AppColors.background,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.borderLight)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.borderLight)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
          ),
        ),
      ],
    );
  }
}
