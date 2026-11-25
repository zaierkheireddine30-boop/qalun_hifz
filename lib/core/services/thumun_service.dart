import '../../data/models/ayah_model.dart';

class ThumunBlock {
  final int globalThumunNumber;
  final int hizbNumber;
  final int thumunInHizb;
  final AyahModel startAyah;
  final AyahModel endAyah;
  final List<AyahModel> ayahs;

  const ThumunBlock({
    required this.globalThumunNumber,
    required this.hizbNumber,
    required this.thumunInHizb,
    required this.startAyah,
    required this.endAyah,
    required this.ayahs,
  });

  String get arabicThumunName {
    const names = [
      'الثُّمُن ١',
      'الثُّمُن ٢ (رُبع الحزب)',
      'الثُّمُن ٣',
      'الثُّمُن ٤ (نِصف الحزب)',
      'الثُّمُن ٥',
      'الثُّمُن ٦ (ثلاثة أرباع)',
      'الثُّمُن ٧',
      'الثُّمُن ٨ (بداية الحزب)',
    ];
    return names[(thumunInHizb - 1).clamp(0, 7)];
  }

  String get titleAr => 'الحزب $hizbNumber • $arabicThumunName';
  String get subtitleAr =>
      '${startAyah.surahNameAr} (${startAyah.ayahNumber}) ← ${endAyah.surahNameAr} (${endAyah.ayahNumber}) • ص ${startAyah.pageNumber}';
}

class ThumunService {
  static List<ThumunBlock> buildAllThumuns(Map<int, List<AyahModel>> pages) {
    final List<AyahModel> allAyahs = [];
    final sortedPages = pages.keys.toList()..sort();
    for (final p in sortedPages) {
      allAyahs.addAll(pages[p]!);
    }
    if (allAyahs.isEmpty) return [];

    final List<int> rubStartIndices = <int>[0];
    for (int i = 1; i < allAyahs.length; i++) {
      if (allAyahs[i].textUthmani.contains('۞')) {
        rubStartIndices.add(i);
      }
    }

    final List<int> thumunStartIndices = <int>[];
    for (int r = 0; r < rubStartIndices.length; r++) {
      final start = rubStartIndices[r];
      final end = (r + 1 < rubStartIndices.length)
          ? rubStartIndices[r + 1]
          : allAyahs.length;
      thumunStartIndices.add(start);
      final count = end - start;
      if (count >= 4) {
        final mid = start + (count ~/ 2);
        thumunStartIndices.add(mid);
      }
    }

    final List<ThumunBlock> result = <ThumunBlock>[];
    for (int t = 0; t < thumunStartIndices.length; t++) {
      final startIdx = thumunStartIndices[t];
      final endIdx = (t + 1 < thumunStartIndices.length)
          ? thumunStartIndices[t + 1] - 1
          : allAyahs.length - 1;
      if (startIdx > endIdx) continue;

      final slice = allAyahs.sublist(startIdx, endIdx + 1);
      final globalNum = t + 1;
      final hizb = ((t ~/ 8) + 1).clamp(1, 60);
      final inHizb = (t % 8) + 1;

      result.add(
        ThumunBlock(
          globalThumunNumber: globalNum,
          hizbNumber: hizb,
          thumunInHizb: inHizb,
          startAyah: slice.first,
          endAyah: slice.last,
          ayahs: slice,
        ),
      );
    }
    return result;
  }

  static ThumunBlock? findThumunForAyah(
    List<ThumunBlock> allThumuns,
    AyahModel target,
  ) {
    for (final block in allThumuns) {
      if (target.id >= block.startAyah.id && target.id <= block.endAyah.id) {
        return block;
      }
    }
    return allThumuns.isNotEmpty ? allThumuns.first : null;
  }
}
