import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/facebook_service.dart';
import '../services/instagram_service.dart';

enum SocialPlatform { facebook, instagram }

class SocialMediaController {
  final FacebookService _facebookService = FacebookService();
  final InstagramService _instagramService = InstagramService();
  final ImagePicker _picker = ImagePicker();

  final TextEditingController fbPageIdController = TextEditingController();
  final TextEditingController fbAccessTokenController = TextEditingController();
  
  final TextEditingController igBusinessIdController = TextEditingController();
  final TextEditingController igAccessTokenController = TextEditingController();

  final TextEditingController contentController = TextEditingController();
  final TextEditingController imageUrlController = TextEditingController();

  SocialPlatform selectedPlatform = SocialPlatform.facebook;
  String? selectedLocalImagePath;
  bool isLoading = false;
  String? statusMessage;
  bool isSuccess = false;

  Future<void> init() async {
    final fbCreds = await _facebookService.loadCredentials();
    fbPageIdController.text = fbCreds['pageId'] ?? '';
    fbAccessTokenController.text = fbCreds['accessToken'] ?? '';

    final igCreds = await _instagramService.loadCredentials();
    igBusinessIdController.text = igCreds['instagramId'] ?? '';
    igAccessTokenController.text = igCreds['accessToken'] ?? '';
  }

  Future<void> saveSettings(VoidCallback onDone, Function(String) onError) async {
    try {
      if (selectedPlatform == SocialPlatform.facebook) {
        await _facebookService.saveCredentials(
          fbPageIdController.text,
          fbAccessTokenController.text,
        );
      } else {
        await _instagramService.saveCredentials(
          igBusinessIdController.text,
          igAccessTokenController.text,
        );
      }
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
        imageUrlController.text = ''; 
        onStateChanged();
      }
    } catch (e) {
      // Silent error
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

    if (selectedPlatform == SocialPlatform.instagram && imgUrl.isEmpty) {
      onError('Instagram yêu cầu URL hình ảnh công khai.');
      return;
    }

    isLoading = true;
    statusMessage = 'Đang kết nối ${selectedPlatform == SocialPlatform.facebook ? "Facebook" : "Instagram"} API...';
    isSuccess = false;
    onStateChanged();

    try {
      String postId;
      if (selectedPlatform == SocialPlatform.facebook) {
        postId = await _facebookService.publishToPage(
          message: text,
          imageUrl: imgUrl.isNotEmpty ? imgUrl : null,
          localImagePath: selectedLocalImagePath,
        );
      } else {
        postId = await _instagramService.publishToInstagram(
          caption: text,
          imageUrl: imgUrl,
        );
      }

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
    fbPageIdController.dispose();
    fbAccessTokenController.dispose();
    igBusinessIdController.dispose();
    igAccessTokenController.dispose();
    contentController.dispose();
    imageUrlController.dispose();
  }
}
