import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:animate_do/animate_do.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../data/services/social_media_service.dart';
import '../widgets/glass_card.dart';

class PostScreen extends StatefulWidget {
  const PostScreen({super.key});

  @override
  State<PostScreen> createState() => _PostScreenState();
}

class _PostScreenState extends State<PostScreen> {
  final TextEditingController _messageController = TextEditingController();
  final TextEditingController _linkController = TextEditingController();
  final TextEditingController _tokenController = TextEditingController();
  final TextEditingController _pageIdController = TextEditingController();
  final TextEditingController _igIdController = TextEditingController();

  File? _selectedImage;
  DateTime? _scheduledTime;
  bool _isLoading = false;
  String? _statusMessage;
  bool _isSuccess = false;
  
  bool _postToFacebook = true;
  bool _postToInstagram = false;

  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _selectedImage = File(image.path);
      });
    }
  }

  Future<void> _selectSchedule() async {
    final DateTime minDate = DateTime.now().add(const Duration(minutes: 25));
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: minDate.isAfter(DateTime.now()) ? minDate : DateTime.now().add(const Duration(minutes: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 75)),
    );

    if (pickedDate != null) {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(minDate),
      );

      if (pickedTime != null) {
        final selected = DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
          pickedTime.hour,
          pickedTime.minute,
        );

        if (selected.isBefore(minDate)) {
          _showError('Thời gian lên lịch phải cách hiện tại ít nhất 20 phút!');
          return;
        }

        setState(() {
          _scheduledTime = selected;
        });
      }
    }
  }

  Future<void> _handlePost() async {
    final token = _tokenController.text.trim();
    final message = _messageController.text.trim();
    
    if (token.isEmpty || message.isEmpty) {
      _showError('Vui lòng nhập Access Token và Nội dung!');
      return;
    }

    if (!_postToFacebook && !_postToInstagram) {
      _showError('Vui lòng chọn ít nhất một nền tảng!');
      return;
    }

    setState(() {
      _isLoading = true;
      _statusMessage = "";
    });

    final service = SocialMediaService(accessToken: token);
    List<String> results = [];
    bool allSuccess = true;

    if (_postToFacebook) {
      if (_pageIdController.text.isEmpty) {
        results.add("Facebook: Thiếu Page ID");
        allSuccess = false;
      } else {
        final res = await service.publishToFacebook(
          message: message,
          link: _linkController.text.isNotEmpty ? _linkController.text.trim() : null,
          pageId: _pageIdController.text.trim(),
          imageFile: _selectedImage,
          scheduleTime: _scheduledTime,
        );
        if (res['success']) {
          results.add("Facebook: Thành công");
        } else {
          results.add("Facebook: ${res['message']}");
          allSuccess = false;
        }
      }
    }

    if (_postToInstagram) {
      if (_igIdController.text.isEmpty || _selectedImage == null) {
        results.add("Instagram: Thiếu ID hoặc Ảnh");
        allSuccess = false;
      } else {
        final res = await service.publishToInstagram(
          instagramBusinessId: _igIdController.text.trim(),
          imageFile: _selectedImage!,
          caption: message,
        );
        if (res['success']) {
          results.add("Instagram: Thành công");
        } else {
          results.add("Instagram: ${res['message']}");
          allSuccess = false;
        }
      }
    }

    setState(() {
      _isLoading = false;
      _isSuccess = allSuccess;
      _statusMessage = results.join("\n");
    });

    if (allSuccess) {
      _messageController.clear();
      _linkController.clear();
      setState(() {
        _selectedImage = null;
        _scheduledTime = null;
      });
    }
  }

  void _showError(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: AnimationLimiter(
              child: Column(
                children: AnimationConfiguration.toStaggeredList(
                  duration: const Duration(milliseconds: 500),
                  childAnimationBuilder: (w) => FadeInUp(child: w),
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 24),
                    _buildPlatformSelector(),
                    const SizedBox(height: 20),
                    _buildConfigSection(),
                    const SizedBox(height: 20),
                    _buildMediaSection(),
                    const SizedBox(height: 20),
                    _buildScheduleSection(),
                    const SizedBox(height: 32),
                    _buildStatusDisplay(),
                    const SizedBox(height: 20),
                    _buildPublishButton(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('PostFlow Pro', style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
            Text('Facebook & Instagram Automation', style: TextStyle(color: Colors.white60, fontSize: 13)),
          ],
        ),
        const CircleAvatar(backgroundColor: Colors.blueAccent, child: Icon(Icons.rocket_launch, color: Colors.white)),
      ],
    );
  }

  Widget _buildPlatformSelector() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Chọn nền tảng đăng bài:", style: TextStyle(fontSize: 14, color: Colors.white70)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _platformButton(
                  icon: Icons.facebook,
                  label: 'Facebook',
                  isSelected: _postToFacebook,
                  onTap: () => setState(() => _postToFacebook = !_postToFacebook),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _platformButton(
                  icon: Icons.camera_alt,
                  label: 'Instagram',
                  isSelected: _postToInstagram,
                  onTap: () => setState(() => _postToInstagram = !_postToInstagram),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _platformButton({required IconData icon, required String label, required bool isSelected, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blueAccent.withOpacity(0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? Colors.blueAccent : Colors.white10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: isSelected ? Colors.blueAccent : Colors.white60),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(color: isSelected ? Colors.white : Colors.white60, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildConfigSection() {
    return GlassCard(
      child: Column(
        children: [
          _buildTextField(controller: _tokenController, label: 'Access Token', hint: 'Dùng chung cho cả FB & IG', isPassword: true),
          const SizedBox(height: 12),
          if (_postToFacebook)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildTextField(controller: _pageIdController, label: 'Facebook Page ID', hint: 'ID Fanpage của bạn'),
            ),
          if (_postToInstagram)
            _buildTextField(controller: _igIdController, label: 'Instagram Business ID', hint: 'ID tài khoản Instagram Business'),
        ],
      ),
    );
  }

  Widget _buildMediaSection() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTextField(controller: _messageController, label: 'Nội dung', hint: 'Viết gì đó...', maxLines: 4),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: _pickImage,
                  child: Container(
                    height: 100,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white10),
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.white.withOpacity(0.05),
                    ),
                    child: _selectedImage == null
                        ? const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [Icon(Icons.add_photo_alternate, color: Colors.blueAccent), Text('Thêm ảnh/Video', style: TextStyle(fontSize: 12))],
                          )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(_selectedImage!, fit: BoxFit.cover),
                          ),
                  ),
                ),
              ),
              if (_selectedImage != null)
                IconButton(onPressed: () => setState(() => _selectedImage = null), icon: const Icon(Icons.cancel, color: Colors.redAccent)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleSection() {
    return GlassCard(
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.calendar_month, color: Colors.orangeAccent),
        title: const Text('Lên lịch đăng bài', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        subtitle: Text(_scheduledTime == null ? 'Đăng ngay lập tức' : DateFormat('HH:mm - dd/MM/yyyy').format(_scheduledTime!), style: const TextStyle(fontSize: 12)),
        trailing: TextButton(onPressed: _selectSchedule, child: const Text('Chọn giờ')),
      ),
    );
  }

  Widget _buildStatusDisplay() {
    if (_statusMessage == null || _statusMessage!.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(12),
      width: double.infinity,
      decoration: BoxDecoration(
        color: _isSuccess ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _isSuccess ? Colors.green : Colors.red, width: 0.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(_isSuccess ? Icons.check_circle : Icons.error, color: _isSuccess ? Colors.green : Colors.red, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(_statusMessage!, style: TextStyle(color: _isSuccess ? Colors.greenAccent : Colors.redAccent, fontSize: 13))),
        ],
      ),
    );
  }

  Widget _buildPublishButton() {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _handlePost,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blueAccent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
        child: _isLoading 
          ? const CircularProgressIndicator(color: Colors.white) 
          : Text('XÁC NHẬN ĐĂNG BÀI', style: GoogleFonts.inter(fontWeight: FontWeight.bold, letterSpacing: 1)),
      ),
    );
  }

  Widget _buildTextField({required TextEditingController controller, required String label, required String hint, int maxLines = 1, bool isPassword = false}) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      obscureText: isPassword,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        labelStyle: const TextStyle(fontSize: 13, color: Colors.white60),
      ),
    );
  }
}
