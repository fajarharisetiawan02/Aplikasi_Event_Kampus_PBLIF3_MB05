import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import '../utils/tema_controller.dart';

// Pilihan tema di Profil: tiga ikon (terang, gelap, ikuti sistem). Pilihan disimpan di HP.
class PilihTema extends StatelessWidget {
  const PilihTema({super.key});

  static const _pilihan = <(ThemeMode, IconData, String)>[
    (ThemeMode.light, Icons.light_mode_rounded, 'Terang'),
    (ThemeMode.dark, Icons.dark_mode_rounded, 'Gelap'),
    (ThemeMode.system, Icons.brightness_auto_rounded, 'Ikuti sistem'),
  ];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: TemaController.mode,
      builder: (context, mode, _) {
        return Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              for (final (nilai, ikon, label) in _pilihan)
                Expanded(
                  child: _TombolTema(
                    ikon: ikon,
                    label: label,
                    terpilih: mode == nilai,
                    onTap: () => TemaController.atur(nilai),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _TombolTema extends StatelessWidget {
  final IconData ikon;
  final String label;
  final bool terpilih;
  final VoidCallback onTap;

  const _TombolTema({
    required this.ikon,
    required this.label,
    required this.terpilih,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        selected: terpilih,
        label: label,
        child: Material(
          color: terpilih ? AppColors.primaryBlue : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: SizedBox(
              height: 54,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    ikon,
                    size: 20,
                    color: terpilih ? Colors.white : AppColors.textMuted,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    label == 'Ikuti sistem' ? 'Otomatis' : label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: terpilih ? FontWeight.w700 : FontWeight.w500,
                      color: terpilih ? Colors.white : AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
