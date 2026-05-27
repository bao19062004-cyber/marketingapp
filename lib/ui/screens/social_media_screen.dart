import 'package:flutter/material.dart';
import 'dart:ui';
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
    final bool isFB = _controller.isFacebookSelected;
    final bool isIG = _controller.isInstagramSelected;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Dynamic Background Orbs based on selected platforms
          if (isFB)
            Positioned(
              top: -80,
              left: -50,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF1877F2).withOpacity(0.09),
                ),
              ),
            ),
          if (isIG)
            Positioned(
              top: 100,
              right: -80,
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFC13584).withOpacity(0.08),
                ),
              ),
            ),
          Positioned(
            bottom: -80,
            left: 80,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withOpacity(0.04),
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
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kênh Mạng Xã Hội', 
                    style: GoogleFonts.outfit(
                      fontSize: 28, 
                      fontWeight: FontWeight.w900, 
                      color: Colors.white,
                      letterSpacing: -0.5,
                    )
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tự động hóa phát hành nội dung lên Facebook và Instagram', 
                    style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary)
                  ),
                  const SizedBox(height: 28),
                  
                  // Platform selection
                  Row(
                    children: [
                      Expanded(
                        child: _buildPlatformChip(
                          SocialPlatform.facebook, 
                          'Facebook Page', 
                          Icons.facebook_rounded,
                          const Color(0xFF1877F2),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _buildPlatformChip(
                          SocialPlatform.instagram, 
                          'Instagram Business', 
                          Icons.camera_alt_rounded,
                          const Color(0xFFE1306C),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),

                  // Sub-Navigation Tab selector
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.02), 
                      borderRadius: BorderRadius.circular(14), 
                      border: Border.all(color: Colors.white.withOpacity(0.05))
                    ),
                    child: Row(
                      children: [
                        _buildTabButton('Tạo & Đăng bài', Icons.post_add_rounded, 0),
                        _buildTabButton('Cấu hình kết nối', Icons.api_rounded, 1),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  _activeTab == 0 ? _buildPublishTab() : _buildConfigTab(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlatformChip(SocialPlatform platform, String label, IconData icon, Color brandColor) {
    final bool isSelected = platform == SocialPlatform.facebook 
        ? _controller.isFacebookSelected 
        : _controller.isInstagramSelected;
        
    return GestureDetector(
      onTap: () {
        setState(() {
          if (platform == SocialPlatform.facebook) {
            _controller.isFacebookSelected = !_controller.isFacebookSelected;
          } else {
            _controller.isInstagramSelected = !_controller.isInstagramSelected;
          }
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        decoration: BoxDecoration(
          color: isSelected ? brandColor.withOpacity(0.12) : Colors.white.withOpacity(0.015),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? brandColor : Colors.white.withOpacity(0.05),
            width: isSelected ? 1.5 : 1,
          ),
          boxShadow: isSelected ? [
            BoxShadow(color: brandColor.withOpacity(0.15), blurRadius: 12, offset: const Offset(0, 4))
          ] : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon, 
              size: 20, 
              color: isSelected ? brandColor : AppColors.textMuted
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label, 
                style: GoogleFonts.inter(
                  fontSize: 13, 
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600, 
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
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
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10), 
            gradient: isActive ? AppColors.primaryGradient : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center, 
            children: [
              Icon(icon, size: 16, color: isActive ? Colors.white : AppColors.textMuted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label, 
                  style: GoogleFonts.inter(
                    fontSize: 13, 
                    fontWeight: FontWeight.bold, 
                    color: isActive ? Colors.white : AppColors.textSecondary
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ]
          ),
        ),
      ),
    );
  }

  Widget _buildPublishTab() {
    final isFB = _controller.isFacebookSelected;
    final isIG = _controller.isInstagramSelected;
    final isBoth = isFB && isIG;
    
    String headerText = 'Đăng lên mạng xã hội';
    String hintText = 'Nhập nội dung đăng bài...';
    if (isBoth) {
      headerText = 'Đăng lên Facebook & Instagram';
      hintText = 'Soạn thảo nội dung chia sẻ lên cả hai nền tảng...';
    } else if (isFB) {
      headerText = 'Đăng bài viết lên Facebook';
      hintText = 'Bạn đang nghĩ gì? Gõ nội dung đăng lên Facebook...';
    } else if (isIG) {
      headerText = 'Đăng hình ảnh lên Instagram';
      hintText = 'Viết chú thích nghệ thuật cho ảnh Instagram...';
    }

    Widget? noteWidget;
    if (isIG) {
      if (isFB) {
        noteWidget = Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF59E0B).withOpacity(0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.2)),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline, color: Color(0xFFF59E0B), size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Lưu ý: Đăng lên Instagram yêu cầu phải có file/URL hình ảnh đi kèm.',
                  style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFFF59E0B), fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        );
      } else {
        noteWidget = Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF8B5CF6).withOpacity(0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF8B5CF6).withOpacity(0.2)),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline, color: Color(0xFF8B5CF6), size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Lưu ý: Instagram yêu cầu đường dẫn hình ảnh công khai để tải lên.',
                  style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF8B5CF6), fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        );
      }
    }

    BoxDecoration btnDecoration;
    if (isBoth) {
      btnDecoration = BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1877F2), Color(0xFFE1306C), Color(0xFFF77737)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
      );
    } else if (isFB) {
      btnDecoration = BoxDecoration(
        color: const Color(0xFF1877F2),
        borderRadius: BorderRadius.circular(12),
      );
    } else if (isIG) {
      btnDecoration = BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFC13584), Color(0xFFFD1D1D), Color(0xFFFCAF45)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
      );
    } else {
      btnDecoration = BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
      );
    }

    IconData btnIcon = Icons.post_add_rounded;
    String btnText = 'Chọn kênh để đăng';
    if (isBoth) {
      btnIcon = Icons.rocket_launch_rounded;
      btnText = 'Đăng lên Facebook & Instagram';
    } else if (isFB) {
      btnIcon = Icons.facebook_rounded;
      btnText = 'Đăng bài lên Facebook';
    } else if (isIG) {
      btnIcon = Icons.camera_alt;
      btnText = 'Đăng bài lên Instagram';
    }

    return GlassCard(
      opacity: 0.03,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              headerText, 
              style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white)
            ),
            const SizedBox(height: 18),
            _buildTextField(
              controller: _controller.contentController, 
              label: 'Nội dung chia sẻ', 
              hint: hintText, 
              maxLines: 5, 
              icon: Icons.chat_bubble_outline_rounded
            ),
            const SizedBox(height: 18),
            
            if (noteWidget != null) noteWidget,

            _controller.selectedLocalImagePath == null
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.end, 
                    children: [
                      Expanded(
                        child: _buildTextField(
                          controller: _controller.imageUrlController, 
                          label: isIG ? 'Đường dẫn hình ảnh (Bắt buộc)' : 'Đường dẫn hình ảnh (Tùy chọn)', 
                          hint: 'https://example.com/image.jpg', 
                          icon: Icons.image_outlined
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () => _controller.pickLocalImage(() => setState(() {})),
                        icon: const Icon(Icons.cloud_upload_rounded, size: 16),
                        label: Text('Tải ảnh', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white.withOpacity(0.02),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12), 
                            side: BorderSide(color: Colors.white.withOpacity(0.08)),
                          ),
                          elevation: 0,
                        ),
                      ),
                    ],
                  )
                : _buildLocalImagePreview(),
            const SizedBox(height: 28),
            
            _controller.isLoading
                ? _buildLoadingProgress()
                : Container(
                    decoration: (isFB || isIG) ? BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                          color: (isBoth 
                              ? const Color(0xFFC13584) 
                              : isFB 
                                  ? const Color(0xFF1877F2) 
                                  : const Color(0xFFE1306C)).withOpacity(0.3),
                          blurRadius: 15,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ) : null,
                    child: ElevatedButton(
                      onPressed: (isFB || isIG) ? () => _controller.publishPost(
                        onStateChanged: () => setState(() {}),
                        onSuccess: (id) => _showFeedback('Đã phát hành bài đăng thành công! ID: $id', false),
                        onError: (err) => _showFeedback(err, true),
                      ) : null,
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(double.infinity, 50), 
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        elevation: 0,
                      ),
                      child: Ink(
                        decoration: btnDecoration,
                        child: Container(
                          height: 52,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center, 
                            children: [
                              Icon(btnIcon, color: (isFB || isIG) ? Colors.white : AppColors.textMuted, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                btnText, 
                                style: GoogleFonts.inter(
                                  fontSize: 14.5, 
                                  fontWeight: FontWeight.w800, 
                                  color: (isFB || isIG) ? Colors.white : AppColors.textMuted
                                ),
                              ),
                            ],
                          ),
                        ),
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
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.015), 
        borderRadius: BorderRadius.circular(14), 
        border: Border.all(color: AppColors.primary.withOpacity(0.2))
      ),
      child: Row(
        children: [
          Container(
            width: 44, 
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.12), 
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.image_rounded, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, 
              children: [
                Text(
                  'Hình ảnh cục bộ đã chọn', 
                  style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w500)
                ),
                const SizedBox(height: 2),
                Text(
                  fileName, 
                  maxLines: 1, 
                  overflow: TextOverflow.ellipsis, 
                  style: GoogleFonts.inter(fontSize: 13, color: Colors.white, fontWeight: FontWeight.bold)
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _controller.clearLocalImage(() => setState(() {})),
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
          ),
        ],
      ),
    );
  }

  Widget _buildConfigTab() {
    return GlassCard(
      opacity: 0.03,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Thiết lập API Mạng Xã Hội', 
              style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white)
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.06), 
                borderRadius: BorderRadius.circular(12), 
                border: Border.all(color: AppColors.primary.withOpacity(0.15))
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start, 
                children: [
                  const Icon(Icons.insights_rounded, color: AppColors.primary, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Nhập "demo" hoặc để trống các trường để tự động khởi chạy môi trường giả lập (Mock API Mode) trực quan, cho phép bạn kiểm tra quy trình đăng bài.',
                      style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary, height: 1.45, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            
            // Facebook Configuration
            Row(
              children: [
                const Icon(Icons.facebook_rounded, color: Color(0xFF1877F2), size: 18),
                const SizedBox(width: 8),
                Text(
                  'Cấu hình Facebook Page', 
                  style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white)
                ),
              ],
            ),
            const SizedBox(height: 14),
            _buildTextField(
              controller: _controller.fbPageIdController, 
              label: 'Facebook Page ID', 
              hint: 'Nhập ID trang hoặc "demo"...', 
              icon: Icons.assignment_ind_outlined
            ),
            const SizedBox(height: 14),
            _buildTextField(
              controller: _controller.fbAccessTokenController, 
              label: 'Facebook Page Access Token', 
              hint: 'EAAXX...', 
              icon: Icons.key_rounded, 
              obscureText: true
            ),
            
            const SizedBox(height: 20),
            const Divider(color: AppColors.border, height: 32),
            
            // Instagram Configuration
            Row(
              children: [
                const Icon(Icons.camera_alt_rounded, color: Color(0xFFE1306C), size: 18),
                const SizedBox(width: 8),
                Text(
                  'Cấu hình Instagram Business', 
                  style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white)
                ),
              ],
            ),
            const SizedBox(height: 14),
            _buildTextField(
              controller: _controller.igBusinessIdController, 
              label: 'Instagram Business Account ID', 
              hint: 'Nhập ID tài khoản doanh nghiệp hoặc "demo"...', 
              icon: Icons.assignment_ind_outlined
            ),
            const SizedBox(height: 14),
            _buildTextField(
              controller: _controller.igAccessTokenController, 
              label: 'Instagram Access Token', 
              hint: 'IGXX...', 
              icon: Icons.key_rounded, 
              obscureText: true
            ),
            
            const SizedBox(height: 28),
            Container(
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(color: AppColors.primary.withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 5)),
                ],
              ),
              child: ElevatedButton(
                onPressed: () => _controller.saveSettings(
                  () => _showFeedback('Đã lưu cấu hình API thành công!', false),
                  (err) => _showFeedback(err, true),
                ),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50), 
                  backgroundColor: AppColors.primary, 
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: Text('Lưu thông tin cấu hình', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white)),
              ),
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
        Text(label, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          obscureText: obscureText,
          style: GoogleFonts.inter(fontSize: 13.5, color: Colors.white),
          decoration: InputDecoration(
            hintText: hint, 
            hintStyle: GoogleFonts.inter(color: AppColors.textMuted, fontSize: 13),
            prefixIcon: Icon(icon, color: AppColors.textMuted, size: 16),
            filled: true,
            fillColor: Colors.white.withOpacity(0.015),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.white.withOpacity(0.06)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.white.withOpacity(0.06)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingProgress() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.02), 
        borderRadius: BorderRadius.circular(14), 
        border: Border.all(color: Colors.white.withOpacity(0.06))
      ),
      child: Column(
        children: [
          const SizedBox(
            width: 24, 
            height: 24, 
            child: CircularProgressIndicator(strokeWidth: 2.5, valueColor: AlwaysStoppedAnimation(AppColors.primary))
          ),
          const SizedBox(height: 14),
          Text(
            _controller.statusMessage ?? 'Đang kết nối API mạng xã hội...', 
            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary)
          ),
        ],
      ),
    );
  }
}
