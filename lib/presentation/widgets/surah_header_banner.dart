import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class SurahHeaderBanner extends StatelessWidget {
  final String surahNameAr;
  final int surahNumber;
  final bool isDarkMode;

  const SurahHeaderBanner({
    super.key,
    required this.surahNameAr,
    required this.surahNumber,
    required this.isDarkMode,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isDarkMode
        ? AppTheme.emeraldPrimary.withOpacity(0.22)
        : AppTheme.emeraldPrimary.withOpacity(0.08);
    const borderColor = AppTheme.goldAccent;

    return Column(
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 6, bottom: 12),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor, width: 1.4),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Icon(Icons.auto_awesome, color: borderColor, size: 18),
              Text(
                surahNameAr,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: isDarkMode ? Colors.white : AppTheme.emeraldPrimary,
                ),
              ),
              const Icon(Icons.auto_awesome, color: borderColor, size: 18),
            ],
          ),
        ),
        if (surahNumber != 1 && surahNumber != 9)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(
              'بِسْمِ اللَّهِ الرَّحْمَـٰنِ الرَّحِيمِ',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 23,
                color: isDarkMode ? Colors.white70 : const Color(0xFF2D3748),
              ),
            ),
          ),
      ],
    );
  }
}
