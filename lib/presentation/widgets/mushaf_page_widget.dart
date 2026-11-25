import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/ayah_model.dart';

class MushafPageWidget extends StatelessWidget {
  final int pageNumber;
  final List<AyahModel> ayahs;
  final String? selectedAyahKey;
  final List<AyahModel> activeRangeAyahs;
  final bool showWajhanColors;
  final bool isRecitingMode;
  final int revealedWordCount;
  final bool isDarkMode;
  final Function(AyahModel) onSelectAyah;
  final Function(WajhHighlight) onTapWajhNote;

  const MushafPageWidget({
    super.key,
    required this.pageNumber,
    required this.ayahs,
    required this.selectedAyahKey,
    this.activeRangeAyahs = const [],
    required this.showWajhanColors,
    required this.isRecitingMode,
    required this.revealedWordCount,
    required this.isDarkMode,
    required this.onSelectAyah,
    required this.onTapWajhNote,
  });

  static const double _topFrac = 0.1097;
  static const double _botFrac = 0.8894;
  static const double _leftFrac = 0.1800;
  static const double _rightFrac = 0.8200;

  String get _pageAssetPath {
    final padded = pageNumber.toString().padLeft(3, '0');
    return 'assets/pages_medina/page$padded.jpg';
  }

  (int, int) _getLineRange(AyahModel ayah) {
    if (pageNumber == 1) {
      switch (ayah.ayahNumber) {
        case 1:
          return (5, 5);
        case 2:
        case 3:
          return (6, 6);
        case 4:
        case 5:
          return (7, 7);
        case 6:
          return (8, 8);
        case 7:
          return (9, 10);
      }
    }
    if (pageNumber == 2) {
      switch (ayah.ayahNumber) {
        case 1:
          return (6, 6);
        case 2:
          return (6, 7);
        case 3:
          return (7, 8);
        case 4:
          return (8, 9);
        case 5:
          return (9, 11);
      }
    }
    final s = ayah.lineStart.clamp(1, 15);
    final e = ayah.lineEnd.clamp(s, 15);
    return (s, e);
  }

  AyahModel? _findAyahAtLine(int lineNum) {
    if (ayahs.isEmpty) return null;
    for (final a in ayahs) {
      final r = _getLineRange(a);
      if (lineNum >= r.$1 && lineNum <= r.$2) {
        return a;
      }
    }
    return ayahs.first;
  }

  double _getRevealedRatio(AyahModel ayah) {
    final words = ayah.words;
    if (words.length <= 1) return 1.0;
    final recitableWords = words.sublist(0, words.length - 1);
    final totalChars = recitableWords.fold<int>(0, (sum, w) => sum + w.length);
    if (totalChars == 0) return 1.0;

    final count = revealedWordCount.clamp(0, recitableWords.length);
    final revealedChars =
        recitableWords.take(count).fold<int>(0, (sum, w) => sum + w.length);
    return (revealedChars / totalChars).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth >= 600;
    final double maxContentWidth = isTablet ? 640.0 : double.infinity;

    // Liste des versets à surligner ou masquer sur cette page
    final rangeKeys = activeRangeAyahs.map((a) => a.key).toSet();
    final List<AyahModel> targetAyahsOnPage = ayahs
        .where((a) =>
            rangeKeys.contains(a.key) ||
            (rangeKeys.isEmpty && a.key == selectedAyahKey))
        .toList();

    final activeIndexInRange = activeRangeAyahs
        .indexWhere((a) => a.key == selectedAyahKey);

    final bool isOpeningPage = pageNumber == 1 || pageNumber == 2;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxContentWidth),
        child: Container(
          margin: EdgeInsets.symmetric(
            horizontal: isTablet ? 14 : 4,
            vertical: isTablet ? 6 : 2,
          ),
          decoration: BoxDecoration(
            color: isDarkMode
                ? const Color(0xFF121619)
                : const Color(0xFFFDFBF7),
            borderRadius: BorderRadius.circular(12),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double containerRatio =
                    constraints.maxWidth / constraints.maxHeight;
                const double imageAspectRatio = 765.0 / 1094.0;

                double renderedW;
                double renderedH;
                double offsetX;
                double offsetY;

                if (containerRatio > imageAspectRatio) {
                  renderedH = constraints.maxHeight;
                  renderedW = renderedH * imageAspectRatio;
                  offsetX = (constraints.maxWidth - renderedW) / 2;
                  offsetY = 0;
                } else {
                  renderedW = constraints.maxWidth;
                  renderedH = renderedW / imageAspectRatio;
                  offsetX = 0;
                  offsetY = (constraints.maxHeight - renderedH) / 2;
                }

                final double padTop = renderedH * _topFrac;
                final double padBottom = renderedH * (1.0 - _botFrac);
                final double textBlockH =
                    (renderedH - padTop - padBottom).clamp(80.0, 3000.0);
                final double lineH = textBlockH / 15.0;

                final double leftFrac = isOpeningPage ? 0.2600 : _leftFrac;
                final double rightFrac = isOpeningPage ? 0.7400 : _rightFrac;
                final double rectLeft = offsetX + leftFrac * renderedW;
                final double rectWidth = (rightFrac - leftFrac) * renderedW;

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) {
                    final local = details.localPosition;
                    final relX = (local.dx - offsetX) / renderedW;
                    final relY = (local.dy - offsetY - padTop) / textBlockH;
                    if (relX < 0 || relX > 1 || relY < 0 || relY > 1) return;
                    final lineNum = (relY * 15).floor() + 1;
                    final tapped = _findAyahAtLine(lineNum.clamp(1, 15));
                    if (tapped != null) {
                      onSelectAyah(tapped);
                    }
                  },
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned(
                        left: offsetX,
                        top: offsetY,
                        width: renderedW,
                        height: renderedH,
                        child: ColorFiltered(
                          colorFilter: isDarkMode
                              ? const ColorFilter.matrix(
                                  <double>[
                                    -1, 0, 0, 0, 240,
                                    0, -1, 0, 0, 240,
                                    0, 0, -1, 0, 240,
                                    0, 0, 0, 1, 0,
                                  ],
                                )
                              : const ColorFilter.mode(
                                  Colors.transparent,
                                  BlendMode.dst,
                                ),
                          child: Image.asset(
                            _pageAssetPath,
                            fit: BoxFit.fill,
                          ),
                        ),
                      ),
                      for (final ayah in targetAyahsOnPage) ...[
                        Builder(
                          builder: (_) {
                            final range = _getLineRange(ayah);
                            final idxInRange = activeRangeAyahs
                                .indexWhere((a) => a.key == ayah.key);

                            // Détermine la progression de ce verset dans la plage
                            double globalRatio;
                            if (!isRecitingMode) {
                              globalRatio = 0.0;
                            } else if (activeIndexInRange != -1 &&
                                idxInRange != -1) {
                              if (idxInRange < activeIndexInRange) {
                                globalRatio = 1.0; // Verset déjà récité -> 100% visible
                              } else if (idxInRange == activeIndexInRange) {
                                globalRatio = _getRevealedRatio(ayah); // Verset en cours
                              } else {
                                globalRatio = 0.0; // Versets suivants -> 100% cachés
                              }
                            } else {
                              globalRatio = _getRevealedRatio(ayah);
                            }

                            final totalLines =
                                (range.$2 - range.$1 + 1).clamp(1, 15);

                            return Stack(
                              children: [
                                for (int line = range.$1;
                                    line <= range.$2;
                                    line++)
                                  Builder(
                                    builder: (_) {
                                      final topPos = offsetY +
                                          padTop +
                                          (line - 1) * lineH +
                                          lineH * 0.05;
                                      final heightPos = lineH * 0.90;

                                      if (!isRecitingMode) {
                                        return Positioned(
                                          left: rectLeft,
                                          top: topPos,
                                          width: rectWidth,
                                          height: heightPos,
                                          child: IgnorePointer(
                                            child: Container(
decoration: BoxDecoration(
color: AppTheme.goldAccent
.withValues(
alpha:
isDarkMode ? 0.25 : 0.20,
),
borderRadius:
BorderRadius.circular(4),
),
),
),
);
}
final lineIdx = line - range.$1;
final lineStartRatio =
lineIdx / totalLines;
final lineEndRatio =
(lineIdx + 1) / totalLines;
double lineRevealedFrac;
if (globalRatio >= lineEndRatio) {
lineRevealedFrac = 1.0;
} else if (globalRatio <=
lineStartRatio) {
lineRevealedFrac = 0.0;
} else {
lineRevealedFrac =
(globalRatio - lineStartRatio) /
(lineEndRatio - lineStartRatio);
}
final hiddenWidth =
rectWidth * (1.0 - lineRevealedFrac);
if (hiddenWidth <= 2.0) {
return const SizedBox.shrink();
}
return Positioned(
left: rectLeft,
top: topPos,
width: hiddenWidth,
height: heightPos,
child: IgnorePointer(
child: Container(
decoration: BoxDecoration(
color: isDarkMode
? const Color(0xFF161B22)
: const Color(0xFFF6EFE2),
border: Border.all(
color: AppTheme.emeraldPrimary
.withValues(alpha: 0.60),
width: 1.0,
),
borderRadius:
BorderRadius.circular(4),
),
),
),
);
},
),
],
);
},
),
],
],
),
);
},
),
),
),
),
);
}
}