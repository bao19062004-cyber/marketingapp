import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/facebook_service.dart';

class SocialMediaController {
  final FacebookService _facebookService = FacebookService();
  final ImagePicker _picker = ImagePicker();

  final TextEditingController pageIdController = TextEditingController();
  final TextEditingController accessTokenController = TextEditingController();
  final TextEditingController contentController = TextEditingController();
  final TextEditingController imageUrlController = TextEditingController();

  String? selectedLocalImagePath;
  bool isLoading = false;
  String? statusMessage;
  bool isSuccess = false;

  Future<void> init() async {
    final creds = await _facebookService.loadCredentials();
    pageIdController.text = creds['pageId'] ?? '';
    accessTokenController.text = creds['accessToken'] ?? '';
  }

  Future<void> saveSettings(VoidCallback onDone, Function(String) onError) async {
    try {
      await _facebookService.saveCredentials(
        pageIdController.text,
        accessTokenController.text,
      );
      onDone();
    } catch (e) {
      onError(e.toString());
    }
  }

  Future<void> pickLocalImage(VoidCallback onStateChanged) async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        selectedLocalImagePath = image.path;
        imageUrlController.text = ''; // Clear remote URL when local image is picked
        onStateChanged();
      }
    } catch (e) {
      // Silent error or fallback
    }
  }

  void clearLocalImage(VoidCallback onStateChanged) {
    selectedLocalImagePath = null;
    onStateChanged();
  }

  Future<void> publishPost({
    required VoidCallback onStateChanged,
    required Function(String) onSuccess,
    required Function(String) onError,
  }) async {
    final text = contentController.text.trim();
    final imgUrl = imageUrlController.text.trim();

    if (text.isEmpty) {
      onError('Nội dung bài viết không được để trống.');
      return;
    }

    isLoading = true;
    statusMessage = 'Đang kết nối Facebook Graph API...';
    isSuccess = false;
    onStateChanged();

    try {
      await Future.delayed(const Duration(milliseconds: 600));
      statusMessage = 'Đang xác thực thông tin trang...';
      onStateChanged();

      await Future.delayed(const Duration(milliseconds: 600));
      statusMessage = 'Đang tải lên nội dung & hình ảnh...';
      onStateChanged();

      final postId = await _facebookService.publishToPage(
        message: text,
        imageUrl: imgUrl.isNotEmpty ? imgUrl : null,
        localImagePath: selectedLocalImagePath,
      );

      isLoading = false;
      isSuccess = true;
      statusMessage = 'Đăng bài thành công!';
      contentController.clear();
      imageUrlController.clear();
      selectedLocalImagePath = null;
      onStateChanged();
      onSuccess(postId);
    } catch (e) {
      isLoading = false;
      isSuccess = false;
      statusMessage = 'Đăng bài thất bại.';
      onStateChanged();
      onError(e.toString().replaceAll('Exception: ', ''));
    }
  }

  void dispose() {
    pageIdController.dispose();
    accessTokenController.dispose();
    contentController.dispose();
    imageUrlController.dispose();
  }
}
