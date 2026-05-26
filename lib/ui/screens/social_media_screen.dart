import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../data/controllers/social_media_controller.dart';
import '../widgets/glass_card.dart';

class SocialMediaScreen extends StatefulWidget {
  const SocialMediaScreen({super.key});
  @override
  State<SocialMediaScreen> createState() => _SocialMediaScreenState();
}

class _SocialMediaScreenState extends State<SocialMediaScreen> {
  final SocialMediaController _controller = SocialMediaController();
  int _activeTab = 0;

  @override
  void initState() {
    super.initState();
    _controller.init().then((_) => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showFeedback(String msg, bool isError) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        Icon(isError ? Icons.error_outline : Icons.check_circle_outline, color: Colors.white),
        const SizedBox(width: 12),
        Expanded(child: Text(msg, style: GoogleFonts.inter(fontWeight: FontWeight.w500))),
      ]),
      backgroundColor: isError ? AppColors.error : AppColors.success,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Quản lý Mạng Xã Hội', style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
              const SizedBox(height: 6),
              Text('Tự động hóa đăng bài viết của bạn lên Facebook và Instagram', style: GoogleFonts.inter(fontSize: 14, color: AppColors.textSecondary)),
              const SizedBox(height: 24),
              
              // Platform Selector
              Row(
                children: [
                  _buildPlatformChip(SocialPlatform.facebook, 'Facebook', Icons.facebook),
                  const SizedBox(width: 12),
                  _buildPlatformChip(SocialPlatform.instagram, 'Instagram', Icons.camera_alt),
                ],
              ),
              const SizedBox(height: 24),

              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                child: Row(children: [
                  _buildTabButton('Đăng bài viết', Icons.post_add_rounded, 0),
                  _buildTabButton('Cấu hình API', Icons.settings_input_component_rounded, 1),
                ]),
              ),
              const SizedBox(height: 20),
              _activeTab == 0 ? _buildPublishTab() : _buildConfigTab(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlatformChip(SocialPlatform platform, String label, IconData icon) {
    final bool isSelected = _controller.selectedPlatform == platform;
    return GestureDetector(
      onTap: () => setState(() => _controller.selectedPlatform = platform),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withOpacity(0.2) : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? AppColors.primary : AppColors.border),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: isSelected ? AppColors.primary : AppColors.textMuted),
            const SizedBox(width: 8),
            Text(label, style: GoogleFonts.inter(fontSize: 14, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, color: isSelected ? AppColors.textPrimary : AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }

  Widget _buildTabButton(String label, IconData icon, int index) {
    final bool isActive = _activeTab == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _activeTab = index),
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), gradient: isActive ? AppColors.primaryGradient : null),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 18, color: isActive ? Colors.white : AppColors.textMuted),
            const SizedBox(width: 8),
            Text(label, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: isActive ? Colors.white : AppColors.textSecondary)),
          ]),
        ),
      ),
    );
  }

  Widget _buildPublishTab() {
    final isFB = _controller.selectedPlatform == SocialPlatform.facebook;
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tạo bài đăng ${isFB ? "Facebook" : "Instagram"} mới', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _controller.contentController, 
              label: 'Nội dung bài viết', 
              hint: isFB ? 'Viết gì đó để đăng lên trang Facebook...' : 'Viết chú thích cho ảnh Instagram...', 
              maxLines: 5, 
              icon: Icons.chat_bubble_outline
            ),
            const SizedBox(height: 16),
            
            if (!isFB) 
               Padding(
                 padding: const EdgeInsets.only(bottom: 8.0),
                 child: Text('Lưu ý: Instagram yêu cầu đường dẫn ảnh công khai (URL).', style: GoogleFonts.inter(fontSize: 12, color: AppColors.secondary, fontWeight: FontWeight.w500)),
               ),

            _controller.selectedLocalImagePath == null
                ? Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Expanded(
                      child: _buildTextField(controller: _controller.imageUrlController, label: 'Đường dẫn hình ảnh (Bắt buộc với IG)', hint: 'Nhập URL hình ảnh...', icon: Icons.image_outlined),
                    ),
                    if (isFB) ...[
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () => _controller.pickLocalImage(() => setState(() {})),
                        icon: const Icon(Icons.upload_file_rounded, size: 18),
                        label: Text('Tải ảnh', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.surface,
                          foregroundColor: AppColors.textPrimary,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: AppColors.border)),
                          elevation: 0,
                        ),
                      ),
                    ]
                  ])
                : _buildLocalImagePreview(),
            const SizedBox(height: 24),
            _controller.isLoading
                ? _buildLoadingProgress()
                : ElevatedButton(
                    onPressed: () => _controller.publishPost(
                      onStateChanged: () => setState(() {}),
                      onSuccess: (id) => _showFeedback('Đã đăng thành công! ID: $id', false),
                      onError: (err) => _showFeedback(err, true),
                    ),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50), 
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      backgroundColor: isFB ? const Color(0xFF1877F2) : null,
                    ),
                    child: Ink(
                      decoration: !isFB ? BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF833AB4), Color(0xFFFD1D1D), Color(0xFFFCAF45)]),
                        borderRadius: BorderRadius.circular(10),
                      ) : null,
                      child: Container(
                        alignment: Alignment.center,
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(isFB ? Icons.facebook_rounded : Icons.camera_alt, color: Colors.white, size: 20),
                          const SizedBox(width: 10),
                          Text('Đăng bài lên ${isFB ? "Facebook" : "Instagram"}', style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
                        ]),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocalImagePreview() {
    final fileName = _controller.selectedLocalImagePath!.split('\\').last.split('/').last;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.primary.withOpacity(0.3))),
      child: Row(children: [
        Container(
          width: 48, height: 48,
          decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
          child: const Icon(Icons.image_rounded, color: AppColors.secondary, size: 24),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Ảnh đã chọn từ máy', style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
            const SizedBox(height: 2),
            Text(fileName, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(fontSize: 14, color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
          ]),
        ),
        IconButton(
          onPressed: () => _controller.clearLocalImage(() => setState(() {})),
          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
        ),
      ]),
    );
  }

  Widget _buildConfigTab() {
    final isFB = _controller.selectedPlatform == SocialPlatform.facebook;
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Kết nối tài khoản ${isFB ? "Facebook Page" : "Instagram Business"}', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.08), borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.primary.withOpacity(0.2))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.info_outline, color: AppColors.secondary, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Sử dụng các thông tin định danh và Access Token từ Meta Developers để thực hiện đăng bài.',
                    style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 20),
            _buildTextField(
              controller: isFB ? _controller.fbPageIdController : _controller.igBusinessIdController, 
              label: isFB ? 'Facebook Page ID' : 'Instagram Business Account ID', 
              hint: 'Nhập ID...', 
              icon: Icons.pages
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: isFB ? _controller.fbAccessTokenController : _controller.igAccessTokenController, 
              label: 'Access Token', 
              hint: 'Nhập mã truy cập (Access Token)...', 
              icon: Icons.vpn_key_outlined, 
              obscureText: true
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => _controller.saveSettings(
                () => _showFeedback('Đã lưu cấu hình API thành công!', false),
                (err) => _showFeedback(err, true),
              ),
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50), backgroundColor: AppColors.secondary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              child: Text('Lưu cấu hình', style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
    bool obscureText = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          obscureText: obscureText,
          style: GoogleFonts.inter(fontSize: 14, color: AppColors.textPrimary),
          decoration: InputDecoration(hintText: hint, prefixIcon: Icon(icon, color: AppColors.textMuted, size: 20)),
        ),
      ],
    );
  }

  Widget _buildLoadingProgress() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
      child: Column(children: [
        const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3, valueColor: AlwaysStoppedAnimation(AppColors.secondary))),
        const SizedBox(height: 12),
        Text(_controller.statusMessage ?? 'Đang tải...', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
      ]),
    );
  }
}
