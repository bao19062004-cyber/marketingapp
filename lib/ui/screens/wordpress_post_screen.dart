import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/services/wordpress_service.dart';
import '../../data/services/ai_service.dart';
import '../../core/theme/app_colors.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/glass_card.dart';

class WordPressPostScreen extends StatefulWidget {
  const WordPressPostScreen({super.key});

  @override
  State<WordPressPostScreen> createState() => WordPressPostScreenState();
}

class WordPressPostScreenState extends State<WordPressPostScreen> {
  // Controllers
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _siteUrlController = TextEditingController();
  final _usernameController = TextEditingController();
  final _appPasswordController = TextEditingController();
  final _excerptController = TextEditingController();
  final _tagsController = TextEditingController(); // Phân cách bằng dấu phẩy

  // State
  File? _featuredImage;
  List<File> _galleryImages = [];
  bool _isLoading = false;
  bool _isTesting = false;
  bool _isGenerating = false;
  bool _isGeneratingImage = false;   // AI image generating state
  bool _isConnected = false;
  String? _statusMessage;
  bool _isSuccess = false;
  String _postStatus = 'publish';
  bool _showGeminiKey = false;
  
  // Advanced Features State
  DateTime? _scheduledDate;
  bool _isGeneratingExcerpt = false;
  bool _isGeneratingTags = false;
  List<String> _suggestedTags = [];

  // AI generated image
  Uint8List? _aiImageBytes;
  String? _aiImageUrl;

  // Groq API key controller
  final _geminiKeyController = TextEditingController();

  // Categories
  List<Map<String, dynamic>> _categories = [];
  int? _selectedCategoryId;
  bool _loadingCategories = false;

  final ImagePicker _picker = ImagePicker();

  // Last posted item for preview
  String? _lastPostTitle;
  String? _lastPostLink;
  Uint8List? _lastPostImageBytes;
  
  // SharedPreferences keys
  static const _kSiteUrl    = 'wp_site_url';
  static const _kUsername   = 'wp_username';
  static const _kPassword   = 'wp_password';
  static const _kGroqKey    = 'wp_groq_key';

  @override
  void initState() {
    super.initState();
    loadSavedConfig();
    _geminiKeyController.addListener(_saveGroqKey);
  }

  void _saveGroqKey() {
    SharedPreferences.getInstance().then((prefs) {
      prefs.setString(_kGroqKey, _geminiKeyController.text.trim());
    });
  }

  /// Tải cấu hình đã lưu từ SharedPreferences
  Future<void> loadSavedConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString(_kSiteUrl) ?? '';
    // Chỉ dùng URL nếu hợp lệ, nếu không thì xóa khỏi storage
    final validUrl = (savedUrl.startsWith('http://') || savedUrl.startsWith('https://'))
        ? savedUrl : '';
    if (validUrl.isEmpty && savedUrl.isNotEmpty) {
      await prefs.remove(_kSiteUrl); // Xóa giá trị sai như "admin"
    }
    setState(() {
      _siteUrlController.text     = validUrl;
      _usernameController.text    = prefs.getString(_kUsername)   ?? '';
      _appPasswordController.text = prefs.getString(_kPassword)   ?? '';
      _geminiKeyController.text   = prefs.getString(_kGroqKey)    ?? '';
    });
    // Tự động tải danh mục nếu đã có cấu hình
    if (validUrl.isNotEmpty &&
        (prefs.getString(_kUsername) ?? '').isNotEmpty &&
        (prefs.getString(_kPassword) ?? '').isNotEmpty) {
      _isConnected = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadCategories());
    }
  }

  /// Lưu cấu hình vào SharedPreferences
  Future<void> _saveConfig() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSiteUrl,  _siteUrlController.text.trim());
    await prefs.setString(_kUsername, _usernameController.text.trim());
    await prefs.setString(_kPassword, _appPasswordController.text.trim());
    await prefs.setString(_kGroqKey,  _geminiKeyController.text.trim());
  }

  Future<void> _pickGalleryImages() async {
    final List<XFile> images = await _picker.pickMultiImage();
    if (images.isNotEmpty) {
      setState(() => _galleryImages.addAll(images.map((e) => File(e.path))));
    }
  }

  @override
  void dispose() {
    _geminiKeyController.removeListener(_saveGroqKey);
    _titleController.dispose();
    _contentController.dispose();
    _siteUrlController.dispose();
    _usernameController.dispose();
    _appPasswordController.dispose();
    _geminiKeyController.dispose();
    _excerptController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  Future<void> _generateWithAI() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      _showSnack('Vui lòng nhập tiêu đề trước!', isError: true);
      return;
    }
    final key = _geminiKeyController.text.trim();
    if (key.isEmpty) {
      _showSnack('Vui lòng nhập Groq API Key!', isError: true);
      return;
    }
    setState(() => _isGenerating = true);
    try {
      final content = await AiService(apiKey: key).generatePostContent(title);
      _contentController.text = content;
      _showSnack('✨ AI đã viết nội dung thành công!', isError: false);
    } catch (e) {
      _showSnack('Lỗi AI: $e', isError: true);
    } finally {
      setState(() => _isGenerating = false);
    }
  }

  Future<void> _generateExcerpt() async {
    final content = _contentController.text.trim();
    if (content.isEmpty) { _showSnack('Hãy viết nội dung trước khi tạo tóm tắt!', isError: true); return; }
    final key = _geminiKeyController.text.trim();
    if (key.isEmpty) { _showSnack('Vui lòng nhập Groq API Key!', isError: true); return; }
    
    setState(() => _isGeneratingExcerpt = true);
    try {
      final excerpt = await AiService(apiKey: key).generateExcerpt(content);
      _excerptController.text = excerpt;
      _showSnack('✨ AI đã tạo tóm tắt thành công!', isError: false);
    } catch (e) {
      _showSnack('Lỗi: $e', isError: true);
    } finally {
      setState(() => _isGeneratingExcerpt = false);
    }
  }

  Future<void> _generateTags() async {
    final content = _contentController.text.trim();
    if (content.isEmpty) { _showSnack('Hãy viết nội dung trước khi tạo Tags!', isError: true); return; }
    final key = _geminiKeyController.text.trim();
    if (key.isEmpty) { _showSnack('Vui lòng nhập Groq API Key!', isError: true); return; }
    
    setState(() => _isGeneratingTags = true);
    try {
      final tags = await AiService(apiKey: key).generateTags(content);
      setState(() {
        _suggestedTags = tags;
        _tagsController.text = tags.join(', ');
      });
      _showSnack('✨ AI đã gợi ý Tags thành công!', isError: false);
    } catch (e) {
      _showSnack('Lỗi: $e', isError: true);
    } finally {
      setState(() => _isGeneratingTags = false);
    }
  }

  Future<void> _selectSchedule() async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (pickedDate != null) {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );
      if (pickedTime != null) {
        setState(() {
          _scheduledDate = DateTime(
            pickedDate.year, pickedDate.month, pickedDate.day,
            pickedTime.hour, pickedTime.minute,
          );
          _postStatus = 'future'; // WP auto handles scheduling when date is in future
        });
      }
    }
  }

  /// Nén ảnh xuống JPEG 750x500, đảm bảo dung lượng < 80KB.
  Future<Uint8List> _compressToJpeg750x500(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 750, targetHeight: 500);
    final img = (await codec.getNextFrame()).image;
    for (final q in [85, 65, 45]) {
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      if (data != null && data.lengthInBytes <= 81920) { img.dispose(); return data.buffer.asUint8List(); }
    }
    img.dispose(); return bytes;
  }

  Future<void> _generateAIImage() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      _showSnack('Vui lòng nhập tiêu đề trước để tạo ảnh!', isError: true);
      return;
    }

    final key = _geminiKeyController.text.trim();
    if (key.isEmpty) {
      _showSnack('Vui lòng nhập Groq API Key để tối ưu prompt ảnh!', isError: true);
      return;
    }

    setState(() {
      _isGeneratingImage = true;
      _aiImageBytes = null;
      _aiImageUrl = null;
    });

    try {
      // Bước 1: Tạo prompt tiếng Anh tối ưu bằng Groq AI
      final aiPrompt = await AiService(apiKey: key).generateImagePrompt(title);
      final cleanPrompt = aiPrompt.replaceAll(RegExp(r'["\\\n]'), '').trim();
      final encodedPrompt = Uri.encodeComponent(cleanPrompt);

      final seed = DateTime.now().millisecondsSinceEpoch % 9999;
      // Yêu cầu kích thước 750x500 từ Pollinations
      final imageUrl =
          'https://image.pollinations.ai/prompt/$encodedPrompt'
          '?width=750&height=500&seed=$seed&nologo=true&enhance=true&model=flux';

      // Bước 2: Tải ảnh – dùng weserv.nl proxy để bypass CORS trên Web
      final fetchUrl = kIsWeb
          ? 'https://images.weserv.nl/?url=${Uri.encodeComponent(imageUrl)}&w=750&h=500&fit=cover&output=jpg&q=80'
          : imageUrl;

      final response = await http
          .get(Uri.parse(fetchUrl))
          .timeout(const Duration(seconds: 60));

      if (response.statusCode == 200) {
        // Bước 3: Nén về 750x500, JPEG <80KB
        Uint8List compressed;
        try {
          compressed = await _compressToJpeg750x500(response.bodyBytes);
        } catch (_) {
          compressed = response.bodyBytes; // fallback nếu lỗi nén
        }

        final sizeKB = (compressed.length / 1024).toStringAsFixed(1);
        setState(() {
          _aiImageBytes = compressed;
          _aiImageUrl = imageUrl;
          _featuredImage = null;
        });
        
        // Tăng biến đếm số ảnh AI đã tạo
        final prefs = await SharedPreferences.getInstance();
        final currentCount = prefs.getInt('ai_image_count') ?? 0;
        await prefs.setInt('ai_image_count', currentCount + 1);

        _showSnack('🖼️ AI tạo ảnh thành công! (750×500, ${sizeKB}KB)', isError: false);
      } else {
        _showSnack('Lỗi máy chủ ảnh (${response.statusCode}). Hãy thử lại!', isError: true);
      }
    } catch (e) {
      _showSnack('Lỗi tạo ảnh: $e', isError: true);
    } finally {
      setState(() => _isGeneratingImage = false);
    }
  }

  WordPressService get _service => WordPressService(
        siteUrl: _siteUrlController.text.trim(),
        username: _usernameController.text.trim(),
        appPassword: _appPasswordController.text.trim(),
      );

  Future<void> _testConnection() async {
    final siteUrl = _siteUrlController.text.trim();
    if (siteUrl.isEmpty || _usernameController.text.isEmpty || _appPasswordController.text.isEmpty) {
      _showSnack('Vui lòng điền đầy đủ thông tin kết nối!', isError: true);
      return;
    }
    // Validate URL phải có giao thức https:// hoặc http://
    if (!siteUrl.startsWith('http://') && !siteUrl.startsWith('https://')) {
      _showSnack('Site URL phải bắt đầu bằng https:// (vd: https://tenwebsite.com)', isError: true);
      return;
    }
    setState(() => _isTesting = true);
    final result = await _service.testConnection();
    final ok = result['success'] == true;
    setState(() {
      _isTesting = false;
      _isConnected = ok;
    });
    if (ok) {
      await _saveConfig(); // Lưu config sau khi kết nối thành công
      _showSnack('✅ Kết nối thành công! Cấu hình đã được lưu.', isError: false);
      _loadCategories();
    } else {
      _showSnack('❌ Lỗi: ${result['message']}', isError: true);
    }
  }

  Future<void> _loadCategories() async {
    setState(() => _loadingCategories = true);
    final cats = await _service.getCategories();
    setState(() {
      _categories = cats;
      _loadingCategories = false;
      if (cats.isNotEmpty) _selectedCategoryId = cats.first['id'];
    });
  }

  Future<void> _pickImage() async {
    final XFile? img = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (img != null) setState(() => _featuredImage = File(img.path));
  }

  Future<void> _handlePublish() async {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (title.isEmpty) { _showSnack('Vui lòng nhập tiêu đề bài viết!', isError: true); return; }
    if (content.isEmpty) { _showSnack('Vui lòng nhập nội dung bài viết!', isError: true); return; }
    if (_usernameController.text.isEmpty || _appPasswordController.text.isEmpty) {
      _showSnack('Vui lòng điền thông tin xác thực WordPress!', isError: true);
      return;
    }

    setState(() { _isLoading = true; _statusMessage = null; });

    int? mediaId;
    String finalContent = content;

    // Upload gallery images and append to content
    if ((_galleryImages ?? []).isNotEmpty) {
      finalContent += '\n\n<!-- Gallery -->\n<div class="wp-block-gallery has-nested-images columns-3 is-cropped">';
      for (var img in (_galleryImages ?? [])) {
        final res = await _service.uploadMedia(img);
        if (res['success']) {
          finalContent += '<figure class="wp-block-image size-large"><img src="${res['url']}" alt="" /></figure>';
        }
      }
      finalContent += '</div>';
    }

    // Bước 1: Xử lý ảnh (3 cấp fallback)
    if (_aiImageBytes != null) {
      final fileName = 'ai-image-${DateTime.now().millisecondsSinceEpoch}.png';

      // Cấp 1: Upload binary PNG
      final uploadRes = await _service.uploadMediaFromBytes(_aiImageBytes!, fileName);
      if (uploadRes['success'] == true) {
        mediaId = uploadRes['id'];
      } else if (_aiImageUrl != null) {
        // Cấp 2: Sideload ảnh từ URL gốc Pollinations
        final sideloadRes = await _service.sideloadMediaFromUrl(_aiImageUrl!, fileName);
        if (sideloadRes['success'] == true) {
          mediaId = sideloadRes['id'];
        } else {
          // Cấp 3: Nhúng ảnh vào đầu nội dung bài viết
          finalContent =
              '<figure class="wp-block-image size-large">'
              '<img src="$_aiImageUrl" alt="$title" style="max-width:100%;height:auto;"/>'
              '</figure>\n\n$content';
          _showSnack('⚠️ Không upload được ảnh, đã nhúng ảnh vào nội dung.', isError: false);
        }
      }
    } else if (_featuredImage != null) {
      final uploadRes = await _service.uploadMedia(_featuredImage!);
      if (uploadRes['success'] == true) {
        mediaId = uploadRes['id'];
      } else {
        setState(() {
          _isLoading = false;
          _isSuccess = false;
          _statusMessage = 'Lỗi upload ảnh: ${uploadRes['message']}';
        });
        return;
      }
    }

    // Bước 1.5: Xử lý Tags (Chuyển từ chuỗi sang ID)
    List<int> tagIds = [];
    final tagNames = _tagsController.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    for (var name in tagNames) {
      final id = await _service.getOrCreateTag(name);
      if (id != null) tagIds.add(id);
    }

    // Bước 2: Tạo bài viết
    final result = await _service.createPost(
      title: title,
      content: finalContent,
      status: _scheduledDate != null ? 'future' : _postStatus,
      categoryId: _selectedCategoryId,
      featuredMediaId: mediaId,
      date: _scheduledDate,
      excerpt: _excerptController.text.trim(),
      tags: tagIds,
    );

    setState(() {
      _isLoading = false;
      _isSuccess = result['success'];
      _statusMessage = result['success']
          ? '✅ ${result['message']}\n🔗 ${result['link']}'
          : '❌ ${result['message']}';
    });

    if (result['success']) {
      // Lưu lại thông tin để xem lại
      setState(() {
        _lastPostTitle = title;
        _lastPostLink = result['link'];
        _lastPostImageBytes = _aiImageBytes;
      });

      _titleController.clear();
      _contentController.clear();
      setState(() { _featuredImage = null; _aiImageBytes = null; _aiImageUrl = null; });
    }
  }

  void _showSnack(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? AppColors.error : AppColors.success,
      behavior: SnackBarBehavior.floating,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      child: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 28),
              _buildConnectionSection(),
              const SizedBox(height: 20),
              _buildContentSection(),
              const SizedBox(height: 20),
              _buildSeoSection(),
              const SizedBox(height: 20),
              _buildImageSection(),
              const SizedBox(height: 20),
              _buildGallerySection(),
              const SizedBox(height: 20),
              _buildOptionsSection(),
              const SizedBox(height: 20),
              _buildSchedulingSection(),
              const SizedBox(height: 28),
              if (_statusMessage != null) ...[
                _buildStatusDisplay(),
                const SizedBox(height: 20),
              ],
              if (_isSuccess && _lastPostLink != null) ...[
                _buildLastPostPreview(),
                const SizedBox(height: 20),
              ],
              _buildPublishButton(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('WordPress', style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.w900, color: const Color(0xFF21759B))),
              Text(
                'Đăng bài lên website WordPress của bạn', 
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 11),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFF21759B).withOpacity(0.15),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.language_rounded, color: Color(0xFF21759B), size: 26),
        ),
      ],
    );
  }

  Widget _buildConnectionSection() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.link_rounded, size: 16, color: _isConnected ? AppColors.success : AppColors.textMuted),
              const SizedBox(width: 8),
              Text(
                'KẾT NỐI WORDPRESS',
                style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 1.2),
              ),
              const Spacer(),
              if (_isConnected)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: AppColors.success.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                  child: Text('Đã kết nối', style: TextStyle(color: AppColors.success, fontSize: 10, fontWeight: FontWeight.w600)),
                ),
            ],
          ),
          const SizedBox(height: 14),
          _buildTextField(_siteUrlController, 'SITE URL', 'https://', false, Icons.public_rounded),
          const SizedBox(height: 12),
          _buildTextField(_usernameController, 'TÊN ĐĂNG NHẬP', 'WordPress username...', false, Icons.person_rounded),
          const SizedBox(height: 12),
          _buildTextField(_appPasswordController, 'APPLICATION PASSWORD', 'xxxx xxxx xxxx xxxx xxxx xxxx', true, Icons.key_rounded),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _isTesting ? null : _testConnection,
              icon: _isTesting ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.wifi_protected_setup_rounded, size: 16),
              label: Text(_isTesting ? 'Đang kiểm tra...' : 'Kiểm tra kết nối & tải danh mục'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF21759B),
                side: const BorderSide(color: Color(0xFF21759B), width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContentSection() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.edit_note_rounded, size: 16, color: AppColors.textMuted),
            const SizedBox(width: 8),
            Text('NỘI DUNG BÀI VIẾT', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 1.2)),
          ]),
          const SizedBox(height: 14),
          _buildTextField(_titleController, 'TIÊU ĐỀ', 'Nhập tiêu đề bài viết...', false, Icons.title_rounded),
          const SizedBox(height: 12),
          // ── Gemini API Key ──────────────────────────────────────────────
          TextField(
            controller: _geminiKeyController,
            obscureText: !_showGeminiKey,
            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
            decoration: InputDecoration(
              labelText: 'GROQ API KEY',
              labelStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
              hintText: 'gsk_...',
              hintStyle: const TextStyle(fontSize: 12, color: AppColors.textMuted),
              prefixIcon: const Icon(Icons.vpn_key_rounded, size: 18, color: AppColors.textMuted),
              suffixIcon: IconButton(
                icon: Icon(_showGeminiKey ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 18, color: AppColors.textMuted),
                onPressed: () => setState(() => _showGeminiKey = !_showGeminiKey),
              ),
            ),
          ),
          const SizedBox(height: 10),
          // ── AI Generate Button ──────────────────────────────────────────
          SizedBox(
            width: double.infinity,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: _isGenerating
                    ? null
                    : const LinearGradient(
                        colors: [Color(0xFF7C3AED), Color(0xFFDB2777)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                color: _isGenerating ? AppColors.surfaceLight : null,
                boxShadow: _isGenerating
                    ? []
                    : [
                        BoxShadow(
                          color: const Color(0xFF7C3AED).withOpacity(0.4),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
              ),
              child: ElevatedButton.icon(
                onPressed: _isGenerating ? null : _generateWithAI,
                icon: _isGenerating
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 18),
                label: Text(
                  _isGenerating ? 'AI đang viết nội dung...' : '✨ AI Viết nội dung',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // ── Content field ───────────────────────────────────────────────
          _buildTextField(_contentController, 'NỘI DUNG', 'Viết nội dung bài viết của bạn...', false, Icons.article_rounded, maxLines: 8),
        ],
      ),
    );
  }

  Widget _buildSeoSection() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.search_rounded, size: 16, color: AppColors.textMuted),
            const SizedBox(width: 8),
            Text('SEO & TAGS', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 1.2)),
          ]),
          const SizedBox(height: 14),
          // Excerpt
          _buildTextField(_excerptController, 'TÓM TẮT (EXCERPT)', 'Đoạn giới thiệu ngắn...', false, Icons.short_text_rounded, maxLines: 2),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _isGeneratingExcerpt ? null : _generateExcerpt,
            icon: _isGeneratingExcerpt 
              ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.auto_awesome_rounded, size: 14),
            label: const Text('AI tạo tóm tắt', style: TextStyle(fontSize: 12)),
          ),
          const SizedBox(height: 12),
          // Tags
          _buildTextField(_tagsController, 'TAGS (CÁCH NHAU BẰNG DẤU PHẨY)', 'Marketing, AI, Tech...', false, Icons.label_outline_rounded),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _isGeneratingTags ? null : _generateTags,
            icon: _isGeneratingTags
              ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.psychology_rounded, size: 14),
            label: const Text('AI gợi ý Tags', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildSchedulingSection() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.calendar_today_rounded, size: 16, color: AppColors.warning),
            const SizedBox(width: 8),
            Text('LÊN LỊCH ĐĂNG BÀI', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 1.2)),
          ]),
          const SizedBox(height: 14),
          ListTile(
            onTap: _selectSchedule,
            contentPadding: EdgeInsets.zero,
            title: Text(
              _scheduledDate == null ? 'Đăng ngay lập tức' : 'Đã lên lịch lúc:',
              style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
            ),
            subtitle: _scheduledDate == null 
              ? const Text('Nhấn để chọn thời gian', style: TextStyle(fontSize: 11, color: AppColors.textMuted))
              : Text(
                  DateFormat('HH:mm, dd/MM/yyyy').format(_scheduledDate!),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.warning),
                ),
            trailing: _scheduledDate != null 
              ? IconButton(
                  icon: const Icon(Icons.close_rounded, color: AppColors.error),
                  onPressed: () => setState(() { _scheduledDate = null; _postStatus = 'publish'; }),
                )
              : const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildImageSection() {
    final hasImage = _aiImageBytes != null || _featuredImage != null;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.image_rounded, size: 16, color: AppColors.textMuted),
            const SizedBox(width: 8),
            Text('ẢNH ĐẠI DIỆN', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 1.2)),
            const Spacer(),
            if (hasImage)
              TextButton.icon(
                onPressed: () => setState(() {
                  _featuredImage = null;
                  _aiImageBytes = null;
                  _aiImageUrl = null;
                }),
                icon: const Icon(Icons.delete_outline_rounded, size: 14),
                label: const Text('Xóa', style: TextStyle(fontSize: 12)),
                style: TextButton.styleFrom(foregroundColor: AppColors.error),
              ),
          ]),
          const SizedBox(height: 12),
          // AI Generate Image Button
          SizedBox(
            width: double.infinity,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: _isGeneratingImage
                    ? null
                    : const LinearGradient(
                        colors: [Color(0xFF0F766E), Color(0xFF0284C7)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                color: _isGeneratingImage ? AppColors.surfaceLight : null,
                boxShadow: _isGeneratingImage ? [] : [
                  BoxShadow(color: const Color(0xFF0F766E).withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 4)),
                ],
              ),
              child: ElevatedButton.icon(
                onPressed: _isGeneratingImage ? null : _generateAIImage,
                icon: _isGeneratingImage
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.auto_awesome_mosaic_rounded, color: Colors.white, size: 18),
                label: Text(
                  _isGeneratingImage ? 'AI đang tạo ảnh...' : '🖼️ AI Tạo ảnh đại diện',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Image Preview
          InkWell(
            onTap: _pickImage,
            borderRadius: BorderRadius.circular(14),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: double.infinity,
              height: hasImage ? 200 : 110,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: hasImage ? const Color(0xFF21759B) : AppColors.border,
                  width: hasImage ? 2 : 1,
                ),
                color: AppColors.surfaceLight.withOpacity(0.4),
              ),
              child: _aiImageBytes != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(13),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.memory(_aiImageBytes!, fit: BoxFit.cover),
                          Positioned(
                            top: 8, left: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0F766E).withOpacity(0.9),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text('AI · 750×500', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ),
                    )
                  : _featuredImage != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(13),
                          child: Image.file(_featuredImage!, fit: BoxFit.cover, width: double.infinity),
                        )
                      : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const Icon(Icons.add_photo_alternate_rounded, color: AppColors.textMuted, size: 30),
                          const SizedBox(height: 6),
                          Text('Nhấn để chọn ảnh thủ công', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
                        ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionsSection() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.tune_rounded, size: 16, color: AppColors.textMuted),
            const SizedBox(width: 8),
            Text('TÙY CHỌN', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 1.2)),
          ]),
          const SizedBox(height: 14),
          // ── Category ─────────────────────────────────────────────────────
          Row(
            children: [
              const Icon(Icons.folder_rounded, size: 14, color: AppColors.textMuted),
              const SizedBox(width: 6),
              Text('DANH MỤC', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 1)),
              const Spacer(),
              if (_loadingCategories)
                const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
              else
                GestureDetector(
                  onTap: _loadCategories,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.refresh_rounded, size: 12, color: AppColors.primary),
                        const SizedBox(width: 4),
                        Text(
                          _categories.isEmpty ? 'Tải danh mục' : '${_categories.length} danh mục',
                          style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.primary),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (_categories.isEmpty && !_loadingCategories)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.03),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white.withOpacity(0.07)),
              ),
              child: Text(
                'Chưa có danh mục. Hãy kiểm tra kết nối hoặc nhấn “Tải danh mục”.',
                style: GoogleFonts.inter(fontSize: 12, color: AppColors.textMuted),
              ),
            )
          else if (_categories.isNotEmpty)
            DropdownButtonFormField<int>(
              value: _selectedCategoryId,
              dropdownColor: AppColors.surfaceLight,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.folder_open_rounded, size: 18, color: AppColors.primary),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColors.primary.withOpacity(0.3)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.primary),
                ),
              ),
              items: _categories.map((cat) => DropdownMenuItem<int>(
                value: cat['id'],
                child: Row(
                  children: [
                    Text(cat['name'], style: const TextStyle(color: AppColors.textPrimary, fontSize: 14)),
                    if ((cat['count'] ?? 0) > 0) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text('${cat['count']}', style: const TextStyle(fontSize: 10, color: AppColors.primary, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ],
                ),
              )).toList(),
              onChanged: (val) => setState(() => _selectedCategoryId = val),
            ),
          const SizedBox(height: 16),
          // ── Post Status ───────────────────────────────────────────────────
          Text('TRẠNG THÁI', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 1)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _statusButton('publish', Icons.public_rounded, 'Đăng ngay', AppColors.success)),
              const SizedBox(width: 12),
              Expanded(child: _statusButton('draft', Icons.drafts_rounded, 'Lưu nháp', AppColors.warning)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusButton(String value, IconData icon, String label, Color color) {
    final isSelected = _postStatus == value;
    return InkWell(
      onTap: () => setState(() => _postStatus = value),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.15) : AppColors.surfaceLight.withOpacity(0.4),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? color : AppColors.border, width: isSelected ? 2 : 1),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: isSelected ? color : AppColors.textMuted, size: 20),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(color: isSelected ? AppColors.textPrimary : AppColors.textMuted, fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400, fontSize: 12)),
        ]),
      ),
    );
  }

  Widget _buildStatusDisplay() {
    return Container(
      padding: const EdgeInsets.all(14),
      width: double.infinity,
      decoration: BoxDecoration(
        color: _isSuccess ? AppColors.success.withOpacity(0.1) : AppColors.error.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _isSuccess ? AppColors.success : AppColors.error, width: 0.5),
      ),
      child: Text(_statusMessage!, style: TextStyle(color: _isSuccess ? AppColors.success : AppColors.error, fontSize: 13, height: 1.5)),
    );
  }

  Widget _buildLastPostPreview() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.verified_rounded, color: AppColors.success, size: 16),
              const SizedBox(width: 8),
              Text(
                'XEM LẠI BÀI VỪA ĐĂNG',
                style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 1.2),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_lastPostImageBytes != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(_lastPostImageBytes!, width: 80, height: 80, fit: BoxFit.cover),
                )
              else
                Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(color: AppColors.surfaceLight, borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.article_rounded, color: AppColors.textMuted),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _lastPostTitle ?? 'Không có tiêu đề',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: () async {
                        if (_lastPostLink != null) {
                          final uri = Uri.parse(_lastPostLink!);
                          if (await canLaunchUrl(uri)) {
                            await launchUrl(uri, mode: LaunchMode.externalApplication);
                          }
                        }
                      },
                      icon: const Icon(Icons.open_in_new_rounded, size: 14, color: Colors.white),
                      label: const Text('Mở bài viết', style: TextStyle(fontSize: 12, color: Colors.white)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF21759B),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                        minimumSize: const Size(0, 32),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPublishButton() {
    return Container(
      width: double.infinity,
      height: 55,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        color: _isLoading ? AppColors.surfaceLight : null,
        gradient: _isLoading ? null : const LinearGradient(
          colors: [Color(0xFF21759B), Color(0xFF0073AA)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
      ),
      child: ElevatedButton.icon(
        onPressed: _isLoading ? null : _handlePublish,
        icon: _isLoading
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : const Icon(Icons.upload_rounded, color: Colors.white, size: 20),
        label: Text(
          _isLoading ? 'Đang đăng bài...' : 'ĐĂNG LÊN WORDPRESS',
          style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2, color: Colors.white),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, String hint, bool isPass, IconData icon, {int maxLines = 1}) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      obscureText: isPass,
      style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 12, color: AppColors.textMuted),
        prefixIcon: Icon(icon, size: 18, color: AppColors.textMuted),
      ),
    );
  }


  Widget _buildGallerySection() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.collections_rounded, size: 16, color: AppColors.textMuted),
            const SizedBox(width: 8),
            Text('ALBUM ẢNH (GALLERY)', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 1.2)),
            const Spacer(),
            TextButton.icon(
              onPressed: _pickGalleryImages,
              icon: const Icon(Icons.add_photo_alternate_rounded, size: 14),
              label: const Text('Thêm ảnh', style: TextStyle(fontSize: 12)),
            ),
          ]),
          const SizedBox(height: 12),
          if ((_galleryImages ?? []).isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.border, style: BorderStyle.solid),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(child: Text('Chưa có ảnh trong album', style: TextStyle(fontSize: 11, color: AppColors.textMuted))),
            )
          else
            SizedBox(
              height: 80,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: (_galleryImages ?? []).length,
                itemBuilder: (context, index) {
                  return Stack(
                    children: [
                      Container(
                        margin: const EdgeInsets.only(right: 8),
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          image: DecorationImage(image: FileImage(_galleryImages[index]), fit: BoxFit.cover),
                        ),
                      ),
                      Positioned(
                        top: 2, right: 10,
                        child: GestureDetector(
                          onTap: () => setState(() => _galleryImages.removeAt(index)),
                          child: Container(
                            decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                            child: const Icon(Icons.close_rounded, size: 14, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
