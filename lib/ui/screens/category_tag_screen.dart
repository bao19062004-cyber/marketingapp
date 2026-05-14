import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/services/wordpress_service.dart';
import '../../core/theme/app_colors.dart';

class CategoryTagScreen extends StatefulWidget {
  const CategoryTagScreen({super.key});

  @override
  State<CategoryTagScreen> createState() => _CategoryTagScreenState();
}

class _CategoryTagScreenState extends State<CategoryTagScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  WordPressService? _wpService;
  bool _isConfigured = false;
  bool _isLoadingCat = false;
  bool _isLoadingTag = false;

  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _tags = [];

  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _descCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _tabCtrl.addListener(() { if (!_tabCtrl.indexIsChanging) setState(() {}); });
    _init();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final url  = prefs.getString('wp_site_url') ?? '';
    final user = prefs.getString('wp_username') ?? '';
    final pass = prefs.getString('wp_password') ?? '';
    if (url.isEmpty || user.isEmpty || pass.isEmpty) {
      if (mounted) setState(() => _isConfigured = false);
      return;
    }
    _wpService = WordPressService(siteUrl: url, username: user, appPassword: pass);
    if (mounted) setState(() => _isConfigured = true);
    _loadData();
  }

  Future<void> _loadData({bool? isCat}) async {
    if (_wpService == null || !mounted) return;
    if (isCat == null || isCat) {
      setState(() => _isLoadingCat = true);
      final data = await _wpService!.getCategories();
      setState(() { _categories = data; _isLoadingCat = false; });
    }
    if (isCat == null || !isCat) {
      setState(() => _isLoadingTag = true);
      final data = await _wpService!.getTags();
      setState(() { _tags = data; _isLoadingTag = false; });
    }
  }

  // ── Create ────────────────────────────────────────────────────────────────

  void _showCreateDialog(bool isCategory) {
    _nameCtrl.clear();
    _descCtrl.clear();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          isCategory ? 'Tạo danh mục mới' : 'Tạo thẻ mới',
          style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _inputField(_nameCtrl, 'Tên ${isCategory ? "danh mục" : "thẻ"}', Icons.label_rounded),
            const SizedBox(height: 12),
            _inputField(_descCtrl, 'Mô tả (tuỳ chọn)', Icons.notes_rounded, maxLines: 2),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Huỷ', style: GoogleFonts.inter(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              final name = _nameCtrl.text.trim();
              if (name.isEmpty) return;
              Navigator.pop(ctx);
                if (isCategory) {
                  await _wpService!.createCategory(name, description: _descCtrl.text.trim());
                  _loadData(isCat: true);
                } else {
                  await _wpService!.getOrCreateTag(name);
                  _loadData(isCat: false);
                }
              if (mounted) _showSnack('Dã tạo "$name" thành công!');
            },
            child: Text('Tạo', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(Map<String, dynamic> item, bool isCategory) {
    _nameCtrl.text = item['name'] ?? '';
    _descCtrl.text = item['description'] ?? '';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(isCategory ? Icons.folder_rounded : Icons.local_offer_rounded,
                color: AppColors.primary, size: 20),
            const SizedBox(width: 10),
            Text(
              isCategory ? 'Chỉnh sửa danh mục' : 'Chỉnh sửa thẻ',
              style: GoogleFonts.outfit(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _inputField(_nameCtrl, 'Tên ${isCategory ? "danh mục" : "thẻ"}', Icons.label_rounded),
            const SizedBox(height: 12),
            _inputField(_descCtrl, 'Mô tả (tuỳ chọn)', Icons.notes_rounded, maxLines: 2),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Huỷ', style: GoogleFonts.inter(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              final name = _nameCtrl.text.trim();
              if (name.isEmpty) return;
              Navigator.pop(ctx);
              Map<String, dynamic> result;
                if (isCategory) {
                  result = await _wpService!.updateCategory(item['id'], name: name, description: _descCtrl.text.trim());
                  if (result['success'] == true) _loadData(isCat: true);
                } else {
                  result = await _wpService!.updateTag(item['id'], name: name, description: _descCtrl.text.trim());
                  if (result['success'] == true) _loadData(isCat: false);
                }
              if (mounted) {
                _showSnack(
                  result['success'] == true ? 'Dã cập nhật thành công!' : 'Lỗi: ${result['message']}',
                  isError: result['success'] != true,
                );
              }
            },
            child: Text('Lưu', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _inputField(TextEditingController ctrl, String hint, IconData icon, {int maxLines = 1}) {
    return TextField(
      controller: ctrl,
      maxLines: maxLines,
      style: GoogleFonts.inter(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.inter(color: AppColors.textMuted, fontSize: 14),
        prefixIcon: Icon(icon, color: AppColors.textMuted, size: 18),
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
      ),
    );
  }

  // ── Delete ────────────────────────────────────────────────────────────────

  void _confirmDelete(Map<String, dynamic> item, bool isCategory) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Xác nhận xóa',
            style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
        content: Text(
          'Xóa ${isCategory ? "danh mục" : "thẻ"} "${item['name']}"?\nBài viết trong ${isCategory ? "danh mục" : "thẻ"} này sẽ được chuyển sang "Chưa phân loại".',
          style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Huỷ', style: GoogleFonts.inter(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              bool ok;
              if (isCategory) {
                ok = await _wpService!.deleteCategory(item['id']);
                if (ok) _loadData(isCat: true);
              } else {
                ok = await _wpService!.deleteTag(item['id']);
                if (ok) _loadData(isCat: false);
              }
              if (mounted) _showSnack(ok ? 'Đã xóa thành công!' : 'Xóa thất bại!', isError: !ok);
            },
            child: Text('Xóa', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.inter(color: Colors.white)),
      backgroundColor: isError ? AppColors.error : AppColors.success,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      child: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildTabBar(),
            Expanded(
              child: !_isConfigured
                  ? _buildNotConfigured()
                  : TabBarView(
                      controller: _tabCtrl,
                      children: [
                        _buildCategoryTab(),
                        _buildTagTab(),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final isCategory = _tabCtrl.index == 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Danh mục & Thẻ',
                    style: GoogleFonts.outfit(
                        fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white)),
                const SizedBox(height: 4),
                Text('Quản lý phân loại nội dung WordPress',
                    style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary)),
              ],
            ),
          ),
          if (_isConfigured) ...[
            IconButton(
              onPressed: () => _loadData(),
              icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
              tooltip: 'Làm mới',
            ),
            _buildAddButton(isCategory),
          ],
        ],
      ),
    );
  }

  Widget _buildAddButton(bool isCategory) {
    return GestureDetector(
      onTap: () => _showCreateDialog(isCategory),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: Row(
          children: [
            const Icon(Icons.add_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 4),
            Text('Thêm', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight.withOpacity(0.4),
        borderRadius: BorderRadius.circular(14),
      ),
      child: TabBar(
        controller: _tabCtrl,
        indicator: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: AppColors.primaryGradient,
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: Colors.white,
        unselectedLabelColor: AppColors.textMuted,
        labelStyle: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13),
        tabs: [
          Tab(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.folder_rounded, size: 16),
              const SizedBox(width: 6),
              Text('Danh mục (${_categories.length})'),
            ]),
          ),
          Tab(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.local_offer_rounded, size: 16),
              const SizedBox(width: 6),
              Text('Thẻ (${_tags.length})'),
            ]),
          ),
        ],
      ),
    );
  }

  // ── Category Tab ──────────────────────────────────────────────────────────

  Widget _buildCategoryTab() {
    if (_isLoadingCat) return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    if (_categories.isEmpty) return _buildEmpty('Chưa có danh mục nào', Icons.folder_open_rounded);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 80),
      itemCount: _categories.length,
      itemBuilder: (_, i) => _buildCategoryCard(_categories[i]),
    );
  }

  Widget _buildCategoryCard(Map<String, dynamic> cat) {
    final isParent = cat['parent'] == 0;
    final count = cat['count'] as int;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: isParent ? AppColors.primary.withOpacity(0.15) : Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            isParent ? Icons.folder_rounded : Icons.folder_special_rounded,
            color: isParent ? AppColors.primary : AppColors.textMuted,
            size: 20,
          ),
        ),
        title: Text(cat['name'] ?? '',
            style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white)),
        subtitle: cat['description'] != null && cat['description'].toString().isNotEmpty
            ? Text(cat['description'],
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(fontSize: 12, color: AppColors.textMuted))
            : Text('/${cat['slug']}',
                style: GoogleFonts.inter(fontSize: 12, color: AppColors.textMuted)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('$count bài',
                  style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary)),
            ),
            const SizedBox(width: 4),
            IconButton(
              onPressed: () => _showEditDialog(cat, true),
              icon: Icon(Icons.edit_rounded, color: AppColors.primary.withOpacity(0.7), size: 19),
              tooltip: 'Chỉnh sửa',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            ),
          ],
        ),
      ),
    );
  }

  // ── Tag Tab ───────────────────────────────────────────────────────────────

  Widget _buildTagTab() {
    if (_isLoadingTag) return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    if (_tags.isEmpty) return _buildEmpty('Chưa có thẻ nào', Icons.local_offer_outlined);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 80),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: _tags.map((tag) => _buildTagChip(tag)).toList(),
      ),
    );
  }

  Widget _buildTagChip(Map<String, dynamic> tag) {
    final count = tag['count'] as int;
    return GestureDetector(
      onTap: () => _showEditDialog(tag, false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: count > 0 ? AppColors.primary.withOpacity(0.3) : Colors.white.withOpacity(0.1),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.local_offer_rounded,
                size: 12,
                color: count > 0 ? AppColors.primary : AppColors.textMuted),
            const SizedBox(width: 5),
            Text(tag['name'] ?? '',
                style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: count > 0 ? Colors.white : AppColors.textMuted)),
            if (count > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('$count',
                    style: GoogleFonts.inter(
                        fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.primary)),
              ),
            ],
            const SizedBox(width: 5),
            Icon(Icons.edit_rounded, size: 11, color: AppColors.primary.withOpacity(0.5)),
          ],
        ),
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  Widget _buildEmpty(String msg, IconData icon) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 64, color: Colors.white.withOpacity(0.12)),
          const SizedBox(height: 16),
          Text(msg, style: GoogleFonts.inter(fontSize: 14, color: AppColors.textMuted)),
          const SizedBox(height: 8),
          Text('Nhấn "+ Thêm" để tạo mới',
              style: GoogleFonts.inter(fontSize: 12, color: AppColors.textMuted.withOpacity(0.6))),
        ],
      ),
    );
  }

  Widget _buildNotConfigured() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.settings_rounded, size: 56, color: Colors.white.withOpacity(0.12)),
            const SizedBox(height: 16),
            Text('Chưa kết nối WordPress',
                style: GoogleFonts.outfit(
                    fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 10),
            Text('Vào Cài đặt để cấu hình WordPress trước khi sử dụng tính năng này.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}
