import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class MushafTopBar extends StatelessWidget {
  final String surahName;
  final int pageNumber;
  final int streakDays;
  final int xpPoints;
  final bool isDarkMode;
  final Function(String) onMenuSelected;

  const MushafTopBar({
    super.key,
    required this.surahName,
    required this.pageNumber,
    required this.streakDays,
    required this.xpPoints,
    required this.isDarkMode,
    required this.onMenuSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Colors.grey.withOpacity(0.2)),
          ),
        ),
        child: Row(
          children: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded),
              tooltip: 'القائمة',
              onSelected: onMenuSelected,
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'fahras',
                  child: ListTile(
                    leading: Icon(Icons.format_list_numbered_rtl_rounded,
                        color: AppTheme.emeraldPrimary),
                    title: Text('فهرس السور (١١٤ سورة)',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: 'dashboard',
                  child: ListTile(
                    leading: Icon(Icons.dashboard_rounded),
                    title: Text('لوحة المتابعة والترتيب'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                const PopupMenuItem(
                  value: 'qawaid',
                  child: ListTile(
                    leading: Icon(Icons.menu_book_rounded),
                    title: Text('قواعد قالون (طريق الشاطبية)'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem(
                  value: 'theme',
                  child: ListTile(
                    leading: Icon(isDarkMode ? Icons.light_mode : Icons.dark_mode),
                    title: Text(isDarkMode ? 'الوضع النهاري' : 'الوضع الليلي'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                const PopupMenuItem(
                  value: 'premium',
                  child: ListTile(
                    leading: Icon(Icons.workspace_premium, color: AppTheme.goldAccent),
                    title: Text('النسخة الكاملة / رمز تفعيل'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    surahName,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Text(
                    'صفحة $pageNumber / 604 • قالون (طريق أبي نشيط)',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppTheme.goldAccent.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('🔥 $streakDays',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  const SizedBox(width: 6),
                  Text('⭐ $xpPoints',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
