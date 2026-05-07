import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class SocialMediaService {
  final String accessToken;

  SocialMediaService({required this.accessToken});

  /// Đăng bài lên Facebook (Hỗ trợ Text, Link, Hình ảnh và Lên lịch)
  Future<Map<String, dynamic>> publishToFacebook({
    required String message,
    String? link,
    String? pageId,
    File? imageFile,
    DateTime? scheduleTime,
  }) async {
    try {
      final id = pageId ?? 'me';
      
      // Nếu có ảnh, sử dụng endpoint /photos
      if (imageFile != null) {
        final url = Uri.parse('https://graph.facebook.com/v19.0/$id/photos');
        var request = http.MultipartRequest('POST', url)
          ..fields['caption'] = message
          ..fields['access_token'] = accessToken
          ..files.add(await http.MultipartFile.fromPath('source', imageFile.path));

        if (scheduleTime != null) {
          request.fields['published'] = 'false';
          request.fields['scheduled_publish_time'] = (scheduleTime.millisecondsSinceEpoch ~/ 1000).toString();
        }

        final streamedResponse = await request.send();
        final response = await http.Response.fromStream(streamedResponse);
        return _handleResponse(response);
      } else {
        // Đăng bài viết thường hoặc link
        final url = Uri.parse('https://graph.facebook.com/v19.0/$id/feed');
        final Map<String, String> body = {
          'message': message,
          if (link != null && link.isNotEmpty) 'link': link,
          'access_token': accessToken,
        };

        if (scheduleTime != null) {
          body['published'] = 'false';
          body['scheduled_publish_time'] = (scheduleTime.millisecondsSinceEpoch ~/ 1000).toString();
        }

        final response = await http.post(url, body: body);
        return _handleResponse(response);
      }
    } catch (e) {
      return {'success': false, 'message': 'Lỗi kết nối: ${e.toString()}'};
    }
  }

  /// Đăng bài lên Instagram (Yêu cầu Instagram Business ID)
  /// Instagram API yêu cầu URL ảnh công khai, nên việc upload trực tiếp từ máy là khá phức tạp
  /// Trong phạm vi này, ta giả định ảnh đã được upload hoặc dùng API hỗ trợ.
  Future<Map<String, dynamic>> publishToInstagram({
    required String instagramBusinessId,
    required String imageUrl,
    required String caption,
    DateTime? scheduleTime,
  }) async {
    try {
      // Bước 1: Tạo Container cho Media
      final containerUrl = Uri.parse('https://graph.facebook.com/v19.0/$instagramBusinessId/media');
      final containerResponse = await http.post(containerUrl, body: {
        'image_url': imageUrl,
        'caption': caption,
        'access_token': accessToken,
      });

      final containerResult = json.decode(containerResponse.body);
      if (containerResponse.statusCode != 200) return _handleResponse(containerResponse);

      final creationId = containerResult['id'];

      // Bước 2: Publish Media
      final publishUrl = Uri.parse('https://graph.facebook.com/v19.0/$instagramBusinessId/media_publish');
      final publishResponse = await http.post(publishUrl, body: {
        'creation_id': creationId,
        'access_token': accessToken,
      });

      return _handleResponse(publishResponse);
    } catch (e) {
      return {'success': false, 'message': 'Lỗi Instagram: ${e.toString()}'};
    }
  }

  Map<String, dynamic> _handleResponse(http.Response response) {
    final result = json.decode(response.body);
    if (response.statusCode == 200) {
      return {
        'success': true,
        'id': result['id'] ?? result['post_id'],
        'message': 'Đăng bài thành công!',
      };
    } else {
      final error = result['error']?['message'] ?? 'Lỗi không xác định';
      return {
        'success': false,
        'message': 'Lỗi API: $error',
      };
    }
  }
}
