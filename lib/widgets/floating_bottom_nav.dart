import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

class NavItemData {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const NavItemData(this.icon, this.activeIcon, this.label);
}

// Bottom bar melayang berbentuk pil. Setiap menu menampilkan ikon dan label; menu aktif berlatar biru.
class FloatingBottomNav extends StatelessWidget {
  final List<NavItemData> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const FloatingBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Di mode gelap bayangan biru dihilangkan karena terlihat seperti cahaya yang menyala.
    final gelap = Theme.of(context).brightness == Brightness.dark;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
        child: Container(
          height: 72,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(36),
            border: Border.all(color: AppColors.divider),
            boxShadow: gelap
                ? null
                : [
                    BoxShadow(
                      color: AppColors.primaryBlue.withValues(alpha: 0.22),
                      blurRadius: 22,
                      offset: const Offset(0, 8),
                    ),
                  ],
          ),
          child: Row(
            children: [
              for (int i = 0; i < items.length; i++) _item(items[i], i, gelap),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(NavItemData data, int index, bool gelap) {
    final selected = index == currentIndex;

    // Latar biru hanya di belakang ikon; tulisan selalu tampil di bawahnya.
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: data.label,
        child: GestureDetector(
          onTap: () => onTap(index),
          behavior: HitTestBehavior.opaque,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                height: 30,
                width: 52,
                decoration: BoxDecoration(
                  color: !selected
                      ? Colors.transparent
                      : gelap
                          // Di mode gelap latar menu aktif dibuat redup agar tidak terlihat menyala.
                          ? Color.alphaBlend(AppColors.primaryBlue.withValues(alpha: 0.22), AppColors.surface)
                          : AppColors.primaryBlue,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: selected && !gelap
                      ? [
                          BoxShadow(
                            color: AppColors.primaryBlue.withValues(alpha: 0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  selected ? data.activeIcon : data.icon,
                  size: 21,
                  color: selected ? (gelap ? AppColors.primaryBlue : Colors.white) : AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                data.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppColors.primaryBlue : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
