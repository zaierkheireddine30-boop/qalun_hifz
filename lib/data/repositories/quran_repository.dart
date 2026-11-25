import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/ayah_model.dart';

class QuranRepository {
  Map<int, List<AyahModel>> _pagesCache = {};

  Future<Map<int, List<AyahModel>>> loadPages() async {
    if (_pagesCache.isNotEmpty) return _pagesCache;

    Map<String, List<WajhHighlight>> annotationsMap = {};
    try {
      final annRaw = await rootBundle.loadString('assets/data/qaloon_annotations.json');
      final Map<String, dynamic> annJson = json.decode(annRaw);
      annJson.forEach((key, value) {
        final items = (value['highlights'] as List<dynamic>)
            .map((e) => WajhHighlight.fromJson(e))
            .toList();
        annotationsMap[key] = items;
      });
    } catch (_) {}

    try {
      final quranRaw = await rootBundle.loadString('assets/data/qaloon_kfgqpc.json');
      final List<dynamic> list = json.decode(quranRaw);
      final Map<int, List<AyahModel>> grouped = {};

      for (final item in list) {
        final sora = item['sura_no'] ?? item['sora'];
        final aya = item['aya_no'];
        final key = '$sora:$aya';
        final ayah = AyahModel.fromJson(item, annotationsMap[key] ?? []);
        grouped.putIfAbsent(ayah.pageNumber, () => []).add(ayah);
      }

      // Tri strict des versets par ID croissant sur chaque page (sans aucun doublon)
      grouped.forEach((_, pageAyahs) {
        pageAyahs.sort((a, b) => a.id.compareTo(b.id));
      });

      _pagesCache = grouped;
      return _pagesCache;
    } catch (_) {
      _pagesCache = _buildDemoPages(annotationsMap);
      return _pagesCache;
    }
  }

  Map<int, List<AyahModel>> _buildDemoPages(
      Map<String, List<WajhHighlight>> annotations) {
    return {
      1: [
        AyahModel(
          surahNumber: 1,
          surahNameAr: 'سورة الفاتحة',
          ayahNumber: 1,
          pageNumber: 1,
          hizbNumber: 1,
          textUthmani: 'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ',
          highlights: annotations['1:1'] ?? [],
        ),
      ],
    };
  }
}
