import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import '../../data/services/wordpress_service.dart';
import '../../core/theme/app_colors.dart';

class MediaLibraryScreen extends StatefulWidget {
  const MediaLibraryScreen({super.key});

  @override
  State<MediaLibraryScreen> createState() => _MediaLibraryScreenState();
}

class _MediaLibraryScreenState extends State<MediaLibraryScreen> {
  WordPressService? _wpService;
  bool _isConfigured = false;
  bool _isLoading = false;
  List<Map<String, dynamic>> _mediaItems = [];
  int _page = 1;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final url  = prefs.getString('wp_site_url') ?? '';
    final user = prefs.getString('wp_username') ?? '';
    final pass = prefs.getString('wp_password') ?? '';
    if (url.isEmpty || user.isEmpty || pass.isEmpty) {
      if (mounted) setState(() => _isConfigured = false);
      return;
    }
    _wpService = WordPressService(siteUrl: url, username: user, appPassword: pass);
    if (mounted) setState(() => _isConfigured = true);
    _loadMedia(refresh: true);
  }

  Future<void> _loadMedia({bool refresh = false}) async {
    if (_wpService == null || _isLoading) return;
    if (refresh) {
      _page = 1;
      _hasMore = true;
    }
    if (!_hasMore) return;

    if (mounted) setState(() => _isLoading = true);
    
    final newItems = await _wpService!.getMedia(page: _page, perPage: 30);
    
    if (mounted) {
      setState(() {
        if (refresh) {
          _mediaItems = newItems;
        } else {
          _mediaItems.addAll(newItems);
        }
        _isLoading = false;
        if (newItems.length < 30) _hasMore = false;
        if (newItems.isNotEmpty) _page++;
      });
    }
  }

  void _showMediaDetails(Map<String, dynamic> item) {
    showDialog(context: context, builder: (ctx) => Dialog(
      backgroundColor: AppColors.surface, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ClipRRect(borderRadius: BorderRadius.circular(20), child: Column(mainAxisSize: MainAxisSize.min, children: [
        Image.network(item['url'], fit: BoxFit.cover, width: double.infinity, height: 250),
        Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item['title'] ?? 'Không tiêu đề', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 8),
          Text('Loại: ${item['mime_type']}\nNgày: ${DateFormat('dd/MM/yyyy').format(DateTime.parse(item['date']))}', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          const SizedBox(height: 20),
          SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: () { Clipboard.setData(ClipboardData(text: item['url'])); Navigator.pop(ctx); _showSnack('Đã copy!'); }, icon: const Icon(Icons.copy_rounded, size: 18), label: const Text('Copy URL'))),
        ])),
      ])),
    ));
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.inter(color: Colors.white)),
      backgroundColor: isError ? AppColors.error : AppColors.success,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      child: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: !_isConfigured
                  ? _buildNotConfigured()
                  : _buildGrid(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 16, 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Thư viện Media',
                    style: GoogleFonts.outfit(
                        fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white)),
                const SizedBox(height: 4),
                Text('Quản lý hình ảnh và file trên WordPress',
                    style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary)),
              ],
            ),
          ),
          if (_isConfigured)
            IconButton(
              onPressed: () => _loadMedia(refresh: true),
              icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
              tooltip: 'Làm mới',
            ),
        ],
      ),
    );
  }

  Widget _buildGrid() {
    if (_isLoading && _mediaItems.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (_mediaItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.image_not_supported_outlined, size: 64, color: Colors.white.withOpacity(0.12)),
            const SizedBox(height: 16),
            Text('Chưa có ảnh nào', style: GoogleFonts.inter(fontSize: 14, color: AppColors.textMuted)),
          ],
        ),
      );
    }
    
    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification scrollInfo) {
        if (!_isLoading && _hasMore && scrollInfo.metrics.pixels >= scrollInfo.metrics.maxScrollExtent - 200) {
          _loadMedia();
          return true;
        }
        return false;
      },
      child: GridView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 1,
        ),
        itemCount: _mediaItems.length + (_hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == _mediaItems.length) {
            return const Center(child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary));
          }
          final item = _mediaItems[index];
          return GestureDetector(
            onTap: () => _showMediaDetails(item),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    item['url'],
                    fit: BoxFit.cover,
                    errorBuilder: (c, e, s) => Container(
                      color: Colors.white.withOpacity(0.05),
                      child: const Icon(Icons.broken_image_rounded, color: AppColors.textMuted),
                    ),
                  ),
                  Positioned.fill(
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => _showMediaDetails(item),
                        splashColor: AppColors.primary.withOpacity(0.3),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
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
            Icon(Icons.settings_rounded, size: 56, color: Colors.white.withOpacity(0.12)),
            const SizedBox(height: 16),
            Text('Chưa kết nối WordPress',
                style: GoogleFonts.outfit(
                    fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 10),
            Text('Vào Cài đặt để cấu hình WordPress trước khi sử dụng tính năng này.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}
