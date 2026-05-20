import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'history_service.dart';

class InstagramService {
  static const String _kInstagramIdKey = 'ig_business_id';
  static const String _kAccessTokenKey = 'ig_access_token';
  
  final HistoryService _historyService = HistoryService();

  Future<Map<String, String>> loadCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'instagramId': prefs.getString(_kInstagramIdKey) ?? '',
      'accessToken': prefs.getString(_kAccessTokenKey) ?? '',
    };
  }

  Future<void> saveCredentials(String instagramId, String accessToken) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kInstagramIdKey, instagramId.trim());
    await prefs.setString(_kAccessTokenKey, accessToken.trim());
  }

  Future<String> publishToInstagram({
    required String caption,
    required String imageUrl,
  }) async {
    if (caption.trim().isEmpty) {
      throw Exception('Chú thích không được để trống.');
    }
    if (imageUrl.trim().isEmpty) {
      throw Exception('Instagram yêu cầu đường dẫn ảnh (URL) để đăng bài.');
    }

    final creds = await loadCredentials();
    final instagramId = creds['instagramId'] ?? '';
    final accessToken = creds['accessToken'] ?? '';

    // Demo mode if credentials are 'demo'
    if (instagramId.toLowerCase() == 'demo') {
      await Future.delayed(const Duration(milliseconds: 2000));
      final mockId = 'ig_post_${DateTime.now().millisecondsSinceEpoch}';
      await _historyService.saveHistory(
        HistoryItem(
          id: mockId,
          title: caption.length > 30 ? '${caption.substring(0, 30)}...' : caption,
          content: caption,
          platform: 'Instagram',
          dateTime: DateTime.now(),
          imageUrl: imageUrl,
          link: 'https://instagram.com/',
          type: 'image',
        ),
      );
      return mockId;
    }

    try {
      // BƯỚC 1: Tạo Media Container
      final containerUri = Uri.parse('https://graph.facebook.com/v20.0/$instagramId/media');
      final containerRes = await http.post(
        containerUri,
        body: {
          'image_url': imageUrl,
          'caption': caption,
          'access_token': accessToken,
        },
      );

      final containerData = jsonDecode(containerRes.body);
      if (containerRes.statusCode != 200) {
        throw Exception(containerData['error']?['message'] ?? 'Lỗi tạo container Instagram');
      }

      final String creationId = containerData['id'];

      // BƯỚC 2: Publish Media
      final publishUri = Uri.parse('https://graph.facebook.com/v20.0/$instagramId/media_publish');
      final publishRes = await http.post(
        publishUri,
        body: {
          'creation_id': creationId,
          'access_token': accessToken,
        },
      );

      final publishData = jsonDecode(publishRes.body);
      if (publishRes.statusCode != 200) {
        throw Exception(publishData['error']?['message'] ?? 'Lỗi xuất bản bài viết Instagram');
      }

      final String postId = publishData['id'] ?? 'unknown_ig_id';
      
      await _historyService.saveHistory(
        HistoryItem(
          id: postId,
          title: caption.length > 30 ? '${caption.substring(0, 30)}...' : caption,
          content: caption,
          platform: 'Instagram',
          dateTime: DateTime.now(),
          imageUrl: imageUrl,
          link: 'https://instagram.com/',
          type: 'image',
        ),
      );

      return postId;
    } catch (e) {
      throw Exception('Không thể đăng bài lên Instagram: ${e.toString()}');
    }
  }
}
