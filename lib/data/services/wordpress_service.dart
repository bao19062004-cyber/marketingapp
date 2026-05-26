import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class WordPressService {
  final String siteUrl;
  final String username;
  final String appPassword;

  WordPressService({
    required this.siteUrl,
    required this.username,
    required this.appPassword,
  });

  String _apiUrl(String endpoint, {bool useProxy = true}) {
    final url = siteUrl.trimRight().replaceAll(RegExp(r'/$'), '');
    final cleanEp = endpoint.contains('?') ? endpoint.replaceFirst('?', '&') : endpoint;
    final fullUrl = '$url/?rest_route=/wp/v2$cleanEp';
    return (useProxy && kIsWeb) ? 'https://api.allorigins.win/get?url=${Uri.encodeComponent(fullUrl)}' : fullUrl;
  }
  String _directUrl(String ep) => _apiUrl(ep, useProxy: false);
  String _postUrl(String ep) => _apiUrl(ep, useProxy: true);

  Map<String, String> get _authHeaders => {
    'Authorization': 'Basic ${base64Encode(utf8.encode('$username:$appPassword'))}',
    'Content-Type': 'application/json',
  };

  /// Kiểm tra kết nối tới WordPress site (Thử nhiều phương án)
  Future<Map<String, dynamic>> testConnection() async {
    // Phương án 1: Thử qua Proxy (Được ưu tiên trên Web vì CORS)
    try {
      final response = await http.get(
        Uri.parse(_apiUrl('/users/me', useProxy: true)),
        headers: _authHeaders,
      ).timeout(const Duration(seconds: 15));
      
      if (response.statusCode == 200) {
        String body = response.body;
        // Nếu dùng AllOrigins, dữ liệu nằm trong field 'contents'
        if (body.contains('"contents":')) {
          final wrapper = json.decode(body);
          body = wrapper['contents'];
        }
        final data = json.decode(body);
        if (data['id'] != null) return {'success': true};
      }
    } catch (e) {
      debugPrint('testConnection proxy error: $e');
    }

    // Phương án 2: Thử trực tiếp (Dành cho Mobile/Desktop hoặc Web có plugin)
    try {
      final response = await http.get(
        Uri.parse(_apiUrl('/users/me', useProxy: false)),
        headers: _authHeaders,
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) return {'success': true};
    } catch (_) {}

    return {'success': false, 'message': 'Không thể kết nối tới WordPress. Hãy kiểm tra lại URL và Application Password.'};
  }

  /// Lấy danh sách danh mục bài viết
  Future<List<Map<String, dynamic>>> getCategories() async {
    try {
      final response = await http.get(
        Uri.parse(_directUrl('/categories?per_page=100&orderby=count&order=desc')),
        headers: _authHeaders,
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((c) => {
          'id': c['id'],
          'name': c['name'],
          'slug': c['slug'] ?? '',
          'count': c['count'] ?? 0,
          'description': c['description'] ?? '',
          'parent': c['parent'] ?? 0,
        }).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  /// Tạo danh mục mới
  Future<Map<String, dynamic>> createCategory(String name, {String description = '', int parent = 0}) async {
    try {
      final response = await http.post(
        Uri.parse(_postUrl('/categories')),
        headers: _authHeaders,
        body: json.encode({'name': name, 'description': description, 'parent': parent}),
      ).timeout(const Duration(seconds: 20));
      if (response.statusCode == 201) {
        final d = json.decode(response.body);
        return {'success': true, 'id': d['id'], 'name': d['name']};
      }
      return {'success': false, 'message': 'Lỗi ${response.statusCode}'};
    } catch (e) {
      return {'success': false, 'message': '$e'};
    }
  }

  /// Xóa danh mục
  Future<bool> deleteCategory(int id) async {
    try {
      final response = await http.delete(
        Uri.parse(_directUrl('/categories/$id?force=true')),
        headers: _authHeaders,
      ).timeout(const Duration(seconds: 20));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Cập nhật danh mục (đổi tên / mô tả)
  Future<Map<String, dynamic>> updateCategory(int id, {required String name, String description = ''}) async {
    try {
      final response = await http.post(
        Uri.parse(_directUrl('/categories/$id')),
        headers: _authHeaders,
        body: json.encode({'name': name, 'description': description}),
      ).timeout(const Duration(seconds: 20));
      if (response.statusCode == 200) {
        final d = json.decode(response.body);
        return {'success': true, 'id': d['id'], 'name': d['name']};
      }
      return {'success': false, 'message': 'Lỗi ${response.statusCode}'};
    } catch (e) {
      return {'success': false, 'message': '$e'};
    }
  }

  /// Cập nhật tag (đổi tên)
  Future<Map<String, dynamic>> updateTag(int id, {required String name, String description = ''}) async {
    try {
      final response = await http.post(
        Uri.parse(_directUrl('/tags/$id')),
        headers: _authHeaders,
        body: json.encode({'name': name, 'description': description}),
      ).timeout(const Duration(seconds: 20));
      if (response.statusCode == 200) {
        final d = json.decode(response.body);
        return {'success': true, 'id': d['id'], 'name': d['name']};
      }
      return {'success': false, 'message': 'Lỗi ${response.statusCode}'};
    } catch (e) {
      return {'success': false, 'message': '$e'};
    }
  }


  /// Lấy danh sách Tags
  Future<List<Map<String, dynamic>>> getTags() async {
    try {
      final response = await http.get(
        Uri.parse(_directUrl('/tags?per_page=100&orderby=count&order=desc')),
        headers: _authHeaders,
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((t) => {
          'id': t['id'],
          'name': t['name'],
          'slug': t['slug'] ?? '',
          'count': t['count'] ?? 0,
          'description': t['description'] ?? '',
        }).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  /// Xóa tag
  Future<bool> deleteTag(int id) async {
    try {
      final response = await http.delete(
        Uri.parse(_directUrl('/tags/$id?force=true')),
        headers: _authHeaders,
      ).timeout(const Duration(seconds: 20));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Lấy danh sách Media (ảnh)
  Future<List<Map<String, dynamic>>> getMedia({int page = 1, int perPage = 30}) async {
    try {
      final response = await http.get(
        Uri.parse(_directUrl('/media?page=$page&per_page=$perPage')),
        headers: _authHeaders,
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((m) => {
          'id': m['id'],
          'url': m['source_url'],
          'title': m['title']?['rendered'] ?? '',
          'date': m['date'],
          'mime_type': m['mime_type'],
          'media_details': m['media_details'],
        }).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  /// Xóa Media
  Future<bool> deleteMedia(int id) async {
    try {
      final response = await http.delete(
        Uri.parse(_directUrl('/media/$id?force=true')),
        headers: _authHeaders,
      ).timeout(const Duration(seconds: 20));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Upload ảnh từ bytes (raw binary POST — WordPress REST API native).
  Future<Map<String, dynamic>> uploadMediaFromBytes(
      Uint8List bytes, String fileName) async {
    try {
      final credentials = base64Encode(utf8.encode('$username:$appPassword'));
      final ext = fileName.split('.').last.toLowerCase();
      final mimeType = (ext == 'png') ? 'image/png' : 'image/jpeg';

      final response = await http.post(
        Uri.parse(_postUrl('/media')), // POST qua proxy
        headers: {
          'Authorization': 'Basic $credentials',
          'Content-Type': mimeType,
          'Content-Disposition': 'attachment; filename="$fileName"',
        },
        body: bytes,
      ).timeout(const Duration(seconds: 90));

      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        return {'success': true, 'id': data['id'], 'url': data['source_url']};
      } else {
        String message = 'Lỗi upload ảnh (${response.statusCode})';
        try {
          final err = json.decode(response.body);
          message = err['message'] ?? message;
        } catch (_) {}
        if (kDebugMode) {
          debugPrint('[WP Upload] ${response.statusCode}: ${response.body.substring(0, response.body.length.clamp(0, 300))}');
        }
        return {'success': false, 'message': message};
      }
    } catch (e) {
      return {'success': false, 'message': 'Lỗi kết nối upload: $e'};
    }
  }

  /// Upload ảnh từ File (Mobile/Desktop only)
  Future<Map<String, dynamic>> uploadMedia(File imageFile) async {
    try {
      final bytes = await imageFile.readAsBytes();
      final fileName = imageFile.path.split('/').last.split('\\').last;
      return await uploadMediaFromBytes(bytes, fileName);
    } catch (e) {
      return {'success': false, 'message': 'Lỗi đọc file: $e'};
    }
  }

  /// Sideload ảnh từ URL bên ngoài — WordPress server tự tải về.
  Future<Map<String, dynamic>> sideloadMediaFromUrl(
      String imageUrl, String fileName) async {
    try {
      final response = await http.post(
        Uri.parse(_postUrl('/media')), // POST qua proxy
        headers: _authHeaders,
        body: json.encode({
          'source_url': imageUrl,
          'title': fileName,
        }),
      ).timeout(const Duration(seconds: 90));

      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        return {'success': true, 'id': data['id'], 'url': data['source_url']};
      } else {
        String message = 'Sideload thất bại (${response.statusCode})';
        try {
          final err = json.decode(response.body);
          message = err['message'] ?? message;
        } catch (_) {}
        return {'success': false, 'message': message};
      }
    } catch (e) {
      return {'success': false, 'message': 'Lỗi sideload: $e'};
    }
  }

  /// Tạo bài viết mới trên WordPress
  Future<Map<String, dynamic>> createPost({
    required String title,
    required String content,
    String status = 'publish',
    int? categoryId,
    int? featuredMediaId,
    DateTime? date,
    String? excerpt,
    List<int>? tags,
  }) async {
    try {
      final body = {
        'title': title,
        'content': content,
        'status': status,
        if (categoryId != null) 'categories': [categoryId],
        if (featuredMediaId != null) 'featured_media': featuredMediaId,
        if (date != null) 'date': date.toIso8601String(),
        if (excerpt != null) 'excerpt': excerpt,
        if (tags != null && tags.isNotEmpty) 'tags': tags,
      };

      final response = await http.post(
        Uri.parse(_postUrl('/posts')), // POST qua proxy
        headers: _authHeaders,
        body: json.encode(body),
      ).timeout(const Duration(seconds: 30));

      if (kDebugMode) {
        debugPrint('[WP createPost] status=${response.statusCode}');
        debugPrint('[WP createPost] body=${response.body.substring(0, response.body.length.clamp(0, 300))}');
      }

      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'id': data['id'],
          'link': data['link'],
          'message': 'Bài viết đã được đăng thành công!',
        };
      } else {
        String message = 'Lỗi tạo bài viết (${response.statusCode})';
        try {
          final err = json.decode(response.body);
          message = err['message'] ?? message;
        } catch (_) {}
        return {'success': false, 'message': message};
      }
    } catch (e) {
      return {'success': false, 'message': 'Lỗi kết nối: $e'};
    }
  }

  /// Lấy danh sách bài viết mới nhất (bao gồm cả bản nháp và hẹn giờ)
  Future<List<Map<String, dynamic>>> getPosts({int perPage = 10, int page = 1}) async {
    try {
      final response = await http.get(
        Uri.parse(_directUrl('/posts?per_page=$perPage&page=$page&status=publish,future,draft&_embed=true')),
        headers: _authHeaders,
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  /// Cập nhật bài viết
  Future<Map<String, dynamic>> updatePost({
    required int postId,
    String? title,
    String? content,
    String? status,
    int? categoryId,
    int? featuredMediaId,
    DateTime? date,
    String? excerpt,
    List<int>? tags,
  }) async {
    try {
      final body = {
        if (title != null) 'title': title,
        if (content != null) 'content': content,
        if (status != null) 'status': status,
        if (categoryId != null) 'categories': [categoryId],
        if (featuredMediaId != null) 'featured_media': featuredMediaId,
        if (date != null) 'date': date.toIso8601String(),
        if (excerpt != null) 'excerpt': excerpt,
        if (tags != null && tags.isNotEmpty) 'tags': tags,
      };

      final response = await http.post(
        Uri.parse(_postUrl('/posts/$postId')),
        headers: _authHeaders,
        body: json.encode(body),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return {'success': true, 'message': 'Cập nhật thành công!'};
      }
      return {'success': false, 'message': 'Lỗi: ${response.statusCode}'};
    } catch (e) {
      return {'success': false, 'message': 'Lỗi: $e'};
    }
  }

  /// Xóa bài viết
  Future<Map<String, dynamic>> deletePost(int postId) async {
    try {
      final response = await http.delete(
        Uri.parse(_postUrl('/posts/$postId?force=true')),
        headers: _authHeaders,
      ).timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        return {'success': true, 'message': 'Đã xóa bài viết!'};
      }
      return {'success': false, 'message': 'Lỗi: ${response.statusCode}'};
    } catch (e) {
      return {'success': false, 'message': 'Lỗi: $e'};
    }
  }

  /// Tạo hoặc lấy Tag ID từ tên tag
  Future<int?> getOrCreateTag(String tagName) async {
    try {
      // 1. Search existing tag
      final searchRes = await http.get(
        Uri.parse(_directUrl('/tags?search=${Uri.encodeComponent(tagName)}')),
        headers: _authHeaders,
      );
      if (searchRes.statusCode == 200) {
        final List<dynamic> tags = json.decode(searchRes.body);
        for (var t in tags) {
          if (t['name'].toString().toLowerCase() == tagName.toLowerCase()) return t['id'];
        }
      }

      // 2. Create if not found
      final createRes = await http.post(
        Uri.parse(_postUrl('/tags')),
        headers: _authHeaders,
        body: json.encode({'name': tagName}),
      );
      if (createRes.statusCode == 201) {
        return json.decode(createRes.body)['id'];
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}
