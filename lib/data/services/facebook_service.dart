import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'history_service.dart';

class FacebookService {
  static const String _kPageIdKey = 'fb_page_id';
  static const String _kAccessTokenKey = 'fb_access_token';
  
  final HistoryService _historyService = HistoryService();

  Future<Map<String, String>> loadCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'pageId': prefs.getString(_kPageIdKey) ?? '',
      'accessToken': prefs.getString(_kAccessTokenKey) ?? '',
    };
  }

  Future<void> saveCredentials(String pageId, String accessToken) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPageIdKey, pageId.trim());
    await prefs.setString(_kAccessTokenKey, accessToken.trim());
  }

  Future<String> publishToPage({
    required String message,
    String? imageUrl,
    String? localImagePath,
  }) async {
    if (message.trim().isEmpty) {
      throw Exception('Nội dung bài đăng không được để trống.');
    }

    final creds = await loadCredentials();
    final pageId = creds['pageId'] ?? '';
    final accessToken = creds['accessToken'] ?? '';
    final isDemo = pageId.isEmpty || accessToken.isEmpty || pageId.toLowerCase() == 'demo';

    if (isDemo) {
      await Future.delayed(const Duration(milliseconds: 1800));
      final mockPostId = 'fb_post_${DateTime.now().millisecondsSinceEpoch}';
      
      await _historyService.saveHistory(
        HistoryItem(
          id: mockPostId,
          title: message.length > 30 ? '${message.substring(0, 30)}...' : message,
          content: message,
          platform: 'Facebook',
          dateTime: DateTime.now(),
          imageUrl: localImagePath ?? imageUrl,
          link: 'https://facebook.com/$mockPostId',
          type: (localImagePath != null || imageUrl != null) ? 'image' : 'post',
        ),
      );
      return mockPostId;
    }

    try {
      http.Response response;
      if (localImagePath != null && localImagePath.isNotEmpty) {
        // Upload local file as multipart source
        final uri = Uri.parse('https://graph.facebook.com/v20.0/$pageId/photos');
        final request = http.MultipartRequest('POST', uri)
          ..fields['caption'] = message
          ..fields['access_token'] = accessToken
          ..files.add(await http.MultipartFile.fromPath('source', localImagePath));
        
        final streamedRes = await request.send();
        response = await http.Response.fromStream(streamedRes);
      } else if (imageUrl != null && imageUrl.isNotEmpty) {
        // Post photo with URL
        final uri = Uri.parse('https://graph.facebook.com/v20.0/$pageId/photos');
        response = await http.post(
          uri,
          body: {
            'url': imageUrl,
            'caption': message,
            'access_token': accessToken,
          },
        );
      } else {
        // Post status message
        final uri = Uri.parse('https://graph.facebook.com/v20.0/$pageId/feed');
        response = await http.post(
          uri,
          body: {
            'message': message,
            'access_token': accessToken,
          },
        );
      }

      final data = jsonDecode(response.body);
      if (response.statusCode != 200) {
        throw Exception(data['error']?['message'] ?? 'Lỗi kết nối Facebook API (Mã: ${response.statusCode})');
      }

      final String postId = data['id'] ?? 'unknown_id';
      await _historyService.saveHistory(
        HistoryItem(
          id: postId,
          title: message.length > 30 ? '${message.substring(0, 30)}...' : message,
          content: message,
          platform: 'Facebook',
          dateTime: DateTime.now(),
          imageUrl: localImagePath ?? imageUrl,
          link: 'https://facebook.com/$postId',
          type: (localImagePath != null || imageUrl != null) ? 'image' : 'post',
        ),
      );

      return postId;
    } catch (e) {
      throw Exception('Không thể đăng bài lên Facebook: ${e.toString()}');
    }
  }
}
