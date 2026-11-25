import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/ayah_model.dart';

class SurahIndexItem {
  final int surahNumber;
  final String surahNameAr;
  final int startPage;
  final int totalAyahs;
  final int startHizb;

  const SurahIndexItem({
    required this.surahNumber,
    required this.surahNameAr,
    required this.startPage,
    required this.totalAyahs,
    required this.startHizb,
  });
}

class SurahIndexScreen extends StatefulWidget {
  final Map<int, List<AyahModel>> pages;
  final Function(int pageNumber) onSelectPage;

  const SurahIndexScreen({
    super.key,
    required this.pages,
    required this.onSelectPage,
  });

  @override
  State<SurahIndexScreen> createState() => _SurahIndexScreenState();
}

class _SurahIndexScreenState extends State<SurahIndexScreen> {
  String _searchQuery = '';
  late List<SurahIndexItem> _allSurahs;

  @override
  void initState() {
    super.initState();
    _allSurahs = _extractSurahsFromPages(widget.pages);
  }

  List<SurahIndexItem> _extractSurahsFromPages(Map<int, List<AyahModel>> pages) {
    final Map<int, List<AyahModel>> bySurah = {};
    final sortedPageKeys = pages.keys.toList()..sort();

    for (final pageNum in sortedPageKeys) {
      for (final ayah in pages[pageNum]!) {
        bySurah.putIfAbsent(ayah.surahNumber, () => []).add(ayah);
      }
    }

    final sortedSurahNums = bySurah.keys.toList()..sort();
    return sortedSurahNums.map((num) {
      final ayahs = bySurah[num]!;
      return SurahIndexItem(
        surahNumber: num,
        surahNameAr: ayahs.first.surahNameAr,
        startPage: ayahs.first.pageNumber,
        totalAyahs: ayahs.length,
        startHizb: ayahs.first.hizbNumber,
      );
    }).toList();
  }

  String _normalizeArabic(String text) {
    return text
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    final normalizedQuery = _normalizeArabic(_searchQuery);
    final filtered = _allSurahs.where((s) {
      if (normalizedQuery.isEmpty) return true;
      final nameClean = _normalizeArabic(s.surahNameAr);
      return nameClean.contains(normalizedQuery) ||
          s.surahNumber.toString() == normalizedQuery ||
          s.startPage.toString() == normalizedQuery;
    }).toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'فهرس السور (١١٤ سورة)',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
        ),
        body: Column(
          children: [
            // Barre de recherche rapide (Nom de la sourate ou n° de page)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'ابحث باسم السورة أو رقم الصفحة...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (val) => setState(() => _searchQuery = val),
              ),
            ),

            // Liste des 114 sourates
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                itemCount: filtered.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final surah = filtered[index];
                  return ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.emeraldPrimary.withOpacity(0.12),
                      foregroundColor: AppTheme.emeraldPrimary,
                      child: Text(
                        '${surah.surahNumber}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    title: Text(
                      surah.surahNameAr,
                      style: const TextStyle(
                        fontFamily: 'KFGQPCQaloon',
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      'آياتها: ${surah.totalAyahs} • الجزء ${surah.startHizb}',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.goldAccent.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'ص ${surah.startPage}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.goldAccent,
                        ),
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      widget.onSelectPage(surah.startPage);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
