import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';

class SidebarMenu extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onItemSelected;
  final VoidCallback onLogout;

  const SidebarMenu({
    super.key,
    required this.selectedIndex,
    required this.onItemSelected,
    required this.onLogout,
  });

  @override
  State<SidebarMenu> createState() => _SidebarMenuState();
}

class _SidebarMenuState extends State<SidebarMenu>
    with SingleTickerProviderStateMixin {
  late AnimationController _slideController;
  bool _isWpExpanded = false;

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    // Auto-expand if a post sub-page is active
    if (widget.selectedIndex == 3 || widget.selectedIndex == 4) {
      _isWpExpanded = true;
    }
  }

  @override
  void didUpdateWidget(covariant SidebarMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedIndex == 3 || widget.selectedIndex == 4) {
      _isWpExpanded = true;
    }
  }

  @override
  void dispose() {
    _slideController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(-1, 0),
        end: Offset.zero,
      ).animate(
          CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic)),
      child: Container(
        width: 240,
        decoration: BoxDecoration(
          color: AppColors.background,
          border: const Border(
              right: BorderSide(color: AppColors.border, width: 1)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 30,
              offset: const Offset(5, 0),
            ),
          ],
        ),
        child: Column(
          children: [
            _buildBrandHeader(),
            const SizedBox(height: 8),
            const Divider(height: 1, indent: 20, endIndent: 20),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  // Dashboard
                  _buildFlatItem(
                      icon: Icons.dashboard_rounded,
                      label: 'Trang chủ',
                      pageIndex: 0),
                  const SizedBox(height: 8),

                  // ---- WordPress Group ----
                  _buildAccordionParent('WordPress', Icons.language_rounded, [3, 4, 5], _isWpExpanded, () => setState(() => _isWpExpanded = !_isWpExpanded)),
                  AnimatedCrossFade(
                    firstChild: const SizedBox(width: double.infinity, height: 0),
                    secondChild: _buildSubMenu([
                      (icon: Icons.list_alt_rounded, label: 'Quản lý bài viết', pageIndex: 3),
                      (icon: Icons.label_outline_rounded, label: 'Danh mục & Thẻ', pageIndex: 4),
                      (icon: Icons.photo_library_rounded, label: 'Thư viện Media', pageIndex: 5),
                    ]),
                    crossFadeState: _isWpExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                    duration: const Duration(milliseconds: 250),
                    sizeCurve: Curves.easeOutCubic,
                  ),
                  const SizedBox(height: 4),

                  // ---- AI Studio ----
                  _buildFlatItem(
                      icon: Icons.auto_awesome_rounded,
                      label: '✨ AI Studio',
                      pageIndex: 2),
                  const SizedBox(height: 4),

                  // Lịch đăng bài
                  _buildFlatItem(
                      icon: Icons.calendar_month_rounded,
                      label: 'Lịch đăng bài',
                      pageIndex: 6),
                  const SizedBox(height: 4),

                  // Lịch sử
                  _buildFlatItem(
                      icon: Icons.history_rounded,
                      label: 'Lịch sử',
                      pageIndex: 7),
                  const SizedBox(height: 8),

                  // Cài đặt
                  _buildFlatItem(
                      icon: Icons.settings_rounded,
                      label: 'Cài đặt',
                      pageIndex: 1),
                ],
              ),
            ),
            const Divider(height: 1, indent: 20, endIndent: 20),
            const SizedBox(height: 8),
            _buildLogoutButton(),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text('v1.0.0',
                  style: GoogleFonts.jetBrainsMono(
                      fontSize: 10, color: AppColors.textMuted)),
            ),
          ],
        ),
      ),
    );
  }

  // ── Reusable Accordion Parent ──────────────────────────────────────────
  Widget _buildAccordionParent(String label, IconData icon, List<int> childIndices, bool isExpanded, VoidCallback onTap) {
    final isChildActive = childIndices.contains(widget.selectedIndex);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          splashColor: AppColors.primary.withOpacity(0.1),
          highlightColor: AppColors.primary.withOpacity(0.05),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: isChildActive ? AppColors.surfaceLight : Colors.transparent,
              border: Border.all(
                color: isChildActive
                    ? AppColors.borderLight
                    : Colors.transparent,
                width: 1,
              ),
            ),
            child: Row(
              children: [
                // Active indicator bar
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 3,
                  height: isChildActive ? 20 : 0,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    gradient: AppColors.primaryGradient,
                  ),
                ),
                SizedBox(width: isChildActive ? 12 : 0),
                Icon(
                  icon,
                  size: 20,
                  color:
                      isChildActive ? AppColors.secondary : AppColors.textMuted,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: isChildActive
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: isChildActive
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
                // Chevron rotates when expanded
                AnimatedRotation(
                  turns: isExpanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 250),
                  child: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Sub-menu items ─────────────────────────────────────────────────────────
  Widget _buildSubMenu(List<({IconData icon, String label, int pageIndex})> items) {

    return Padding(
      padding: const EdgeInsets.only(left: 14, bottom: 4),
      child: Column(
        children: items.map((item) {
          final isSelected = widget.selectedIndex == item.pageIndex;
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                onTap: () => widget.onItemSelected(item.pageIndex),
                borderRadius: BorderRadius.circular(10),
                splashColor: AppColors.primary.withOpacity(0.1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: isSelected
                        ? AppColors.primary.withOpacity(0.12)
                        : Colors.transparent,
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primary.withOpacity(0.35)
                          : Colors.transparent,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      // Sub-level connector
                      Container(
                        width: 2,
                        height: 16,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(2),
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Icon(
                        item.icon,
                        size: 17,
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textMuted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          item.label,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: isSelected
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Generic flat menu item ─────────────────────────────────────────────────
  Widget _buildFlatItem({
    required IconData icon,
    required String label,
    required int pageIndex,
  }) {
    final isSelected = widget.selectedIndex == pageIndex;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: () => widget.onItemSelected(pageIndex),
          borderRadius: BorderRadius.circular(12),
          splashColor: AppColors.primary.withOpacity(0.1),
          highlightColor: AppColors.primary.withOpacity(0.05),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: isSelected ? AppColors.surfaceLight : Colors.transparent,
              border: isSelected
                  ? Border.all(color: AppColors.borderLight, width: 1)
                  : Border.all(color: Colors.transparent, width: 1),
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 3,
                  height: isSelected ? 20 : 0,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    gradient: AppColors.primaryGradient,
                  ),
                ),
                SizedBox(width: isSelected ? 12 : 0),
                Icon(
                  icon,
                  size: 20,
                  color:
                      isSelected ? AppColors.secondary : AppColors.textMuted,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                      color: isSelected
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: isSelected ? 1.0 : 0.0,
                  child: const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Brand header ───────────────────────────────────────────────────────────
  Widget _buildBrandHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 16),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: AppColors.primaryGradient,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.4),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(Icons.rocket_launch_rounded,
                color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('MKT App',
                    style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: 0.5)),
                Text('AI Content Automation',
                    style: GoogleFonts.inter(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Logout button ──────────────────────────────────────────────────────────
  Widget _buildLogoutButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: widget.onLogout,
          borderRadius: BorderRadius.circular(12),
          splashColor: AppColors.error.withOpacity(0.15),
          highlightColor: AppColors.error.withOpacity(0.05),
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: AppColors.error.withOpacity(0.15), width: 1),
            ),
            child: Row(
              children: [
                Icon(Icons.logout_rounded,
                    size: 20,
                    color: AppColors.error.withOpacity(0.8)),
                const SizedBox(width: 14),
                Text('Đăng xuất',
                    style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.error.withOpacity(0.8),
                        letterSpacing: 0.3)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
