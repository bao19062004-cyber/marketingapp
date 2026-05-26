import 'dart:convert';
import 'package:http/http.dart' as http;

class AiService {
  final String apiKey;

  AiService({required this.apiKey});

  // Groq API - Free tier: 30 req/min, 14400 req/day
  static const String _baseUrl =
      'https://api.groq.com/openai/v1/chat/completions';
  static const String _model = 'llama-3.3-70b-versatile';

  /// Sinh nội dung bài viết WordPress dựa trên tiêu đề.
  Future<String> generatePostContent(String title) async {
    if (title.trim().isEmpty) throw Exception('Tiêu đề không được để trống');

    final prompt = '''
Bạn là chuyên gia viết nội dung SEO tiếng Việt cho website.

Hãy viết một bài blog chi tiết, chất lượng cao cho tiêu đề sau:
"$title"

Yêu cầu:
- Viết bằng tiếng Việt, giọng văn chuyên nghiệp, thân thiện
- Độ dài khoảng 400-600 từ
- Có cấu trúc rõ ràng: mở bài, nội dung chính, kết bài
- Tối ưu SEO tự nhiên
- Không dùng markdown headers (##, ###), chỉ dùng đoạn văn thuần
- Kết thúc bằng lời kêu gọi hành động (CTA)

Chỉ trả về nội dung bài viết, không có ghi chú hay giải thích thêm.
''';

    final response = await http.post(
      Uri.parse(_baseUrl),
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': _model,
        'messages': [
          {'role': 'user', 'content': prompt}
        ],
        'temperature': 0.7,
        'max_tokens': 1024,
      }),
    );

    if (response.statusCode != 200) {
      final err = jsonDecode(response.body);
      throw Exception(
          err['error']?['message'] ?? 'Lỗi API: ${response.statusCode}');
    }

    final data = jsonDecode(response.body);
    final text = data['choices']?[0]?['message']?['content'];
    if (text == null || (text as String).trim().isEmpty) {
      throw Exception('AI không trả về nội dung');
    }
    return text.trim();
  }

  /// Tạo prompt tiếng Anh tối ưu cho việc tạo ảnh AI.
  Future<String> generateImagePrompt(String title) async {
    final prompt = '''
Dựa vào tiêu đề bài viết sau: "$title"
Hãy tạo một câu prompt tiếng Anh (khoảng 15-20 từ) để tạo ảnh minh họa chuyên nghiệp, chất lượng cao.
Lưu ý: Sử dụng ngôn từ nghệ thuật, trung lập, tránh các từ ngữ quá nhạy cảm hoặc bạo lực để đảm bảo AI có thể tạo ảnh thành công.
Chỉ trả về duy nhất câu prompt tiếng Anh, không thêm bất kỳ giải thích nào.
''';

    final response = await http.post(
      Uri.parse(_baseUrl),
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': _model,
        'messages': [
          {'role': 'user', 'content': prompt}
        ],
        'temperature': 0.6,
        'max_tokens': 100,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['choices']?[0]?['message']?['content']?.toString().trim() ?? title;
    }
    return title; // Fallback
  }

  /// Tự động tạo tóm tắt bài viết (Excerpt) cho WordPress
  Future<String> generateExcerpt(String content) async {
    final prompt = '''
Dựa vào nội dung bài viết sau, hãy viết một đoạn tóm tắt (excerpt) ngắn gọn, hấp dẫn khoảng 150-200 ký tự để thu hút người đọc và tối ưu SEO.
Nội dung: "${content.length > 1000 ? content.substring(0, 1000) : content}"

Chỉ trả về đoạn tóm tắt tiếng Việt, không thêm giải thích.
''';

    final response = await http.post(
      Uri.parse(_baseUrl),
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': _model,
        'messages': [
          {'role': 'user', 'content': prompt}
        ],
        'temperature': 0.6,
        'max_tokens': 150,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['choices']?[0]?['message']?['content']?.toString().trim() ?? "";
    }
    return "";
  }

  /// Tự động gợi ý Tags dựa trên nội dung
  Future<List<String>> generateTags(String content) async {
    final prompt = '''
Dựa vào nội dung bài viết sau, hãy gợi ý 5-7 từ khóa (tags) ngắn gọn, phù hợp nhất để phân loại bài viết.
Nội dung: "${content.length > 800 ? content.substring(0, 800) : content}"

Yêu cầu: Trả về danh sách các từ khóa, phân cách nhau bởi dấu phẩy. Ví dụ: "Marketing, Flutter, WordPress, AI"
Chỉ trả về danh sách từ khóa, không thêm giải thích.
''';

    final response = await http.post(
      Uri.parse(_baseUrl),
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': _model,
        'messages': [
          {'role': 'user', 'content': prompt}
        ],
        'temperature': 0.5,
        'max_tokens': 100,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final text = data['choices']?[0]?['message']?['content']?.toString().trim() ?? "";
      if (text.isNotEmpty) {
        return text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
      }
    }
    return [];
  }
}
