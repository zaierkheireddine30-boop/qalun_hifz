import 'package:flutter/material.dart';
import 'core/controllers/recitation_tadqiq_controller.dart';
import 'core/services/qalun_audio_service.dart';
import 'core/theme/app_theme.dart';
import 'data/models/ayah_model.dart';
import 'data/repositories/quran_repository.dart';
import 'presentation/screens/surah_index_screen.dart';
import 'presentation/widgets/mp3_bottom_bar.dart';
import 'presentation/widgets/mushaf_page_widget.dart';
import 'presentation/widgets/mushaf_top_bar.dart';

void main() {
  runApp(const QalunHifzApp());
}

class QalunHifzApp extends StatefulWidget {
  const QalunHifzApp({super.key});

  @override
  State<QalunHifzApp> createState() => _QalunHifzAppState();
}

class _QalunHifzAppState extends State<QalunHifzApp> {
  bool _isDarkMode = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Qalun Hifz',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: MushafHomeScreen(
        isDarkMode: _isDarkMode,
        onToggleTheme: () => setState(() => _isDarkMode = !_isDarkMode),
      ),
    );
  }
}

class MushafHomeScreen extends StatefulWidget {
  final bool isDarkMode;
  final VoidCallback onToggleTheme;

  const MushafHomeScreen({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  @override
  State<MushafHomeScreen> createState() => _MushafHomeScreenState();
}

class _MushafHomeScreenState extends State<MushafHomeScreen> {
  final QuranRepository _repository = QuranRepository();
  final PageController _pageController = PageController();
  late final QalunAudioService _audioService;
  late final RecitationTadqiqController _recitationController;

  Map<int, List<AyahModel>> _pages = {};

  int _currentPage = 1;
  AyahModel? _selectedAyah;

  HifzRangeMode _rangeMode = HifzRangeMode.singleAyah;
  int _rangeStartAyah = 1;
  int _rangeEndAyah = 1;

  double _playbackSpeed = 1.0;
  bool _showWajhanColors = true;

  @override
  void initState() {
    super.initState();
    _audioService = QalunAudioService(
      onStateChanged: () {
        if (mounted) setState(() {});
      },
      onAyahProgress: (currentAyah, repeat) {
        if (!mounted) return;
        setState(() {
          _selectedAyah = currentAyah;
        });
        if (currentAyah.pageNumber != _currentPage) {
          final targetIdx = (currentAyah.pageNumber - 1).clamp(0, 603);
          _pageController.animateToPage(
            targetIdx,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeInOut,
          );
        }
      },
      onError: (msg) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg, textDirection: TextDirection.rtl),
            duration: const Duration(seconds: 4),
          ),
        );
      },
    );

    _recitationController = RecitationTadqiqController(
      onActiveAyahChanged: (activeAyah) {
        if (!mounted) return;
        setState(() {
          _selectedAyah = activeAyah;
        });
        if (activeAyah.pageNumber != _currentPage) {
          final targetIdx = (activeAyah.pageNumber - 1).clamp(0, 603);
          _pageController.animateToPage(
            targetIdx,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeInOut,
          );
        }
      },
    );

    _loadData();
  }

  @override
  void dispose() {
    _audioService.dispose();
    _recitationController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final loaded = await _repository.loadPages();
    setState(() {
      _pages = loaded;
    });
  }

  List<AyahModel> _getAllAyahsOfSurah(int surahNumber) {
    final List<AyahModel> result = [];
    final sortedPages = _pages.keys.toList()..sort();
    for (final p in sortedPages) {
      for (final a in _pages[p]!) {
        if (a.surahNumber == surahNumber) {
          result.add(a);
        }
      }
    }
    return result;
  }

  List<AyahModel> _buildActivePlaylist() {
    if (_selectedAyah == null) return [];
    if (_rangeMode == HifzRangeMode.singleAyah) {
      return [_selectedAyah!];
    } else {
      final surahAyahs = _getAllAyahsOfSurah(_selectedAyah!.surahNumber);
      return surahAyahs
          .where((a) =>
              a.ayahNumber >= _rangeStartAyah && a.ayahNumber <= _rangeEndAyah)
          .toList();
    }
  }

  Future<void> _startPlaybackWithCurrentSettings() async {
    final playlist = _buildActivePlaylist();
    if (playlist.isEmpty) return;
    await _audioService.playRange(
      ayahs: playlist,
      targetRepeats: 1,
      speed: _playbackSpeed,
      loopRange: false,
    );
  }

  void _onSelectAyahFromPage(AyahModel ayah) {
    final surahAyahs = _getAllAyahsOfSurah(ayah.surahNumber);
    final maxAyah =
        surahAyahs.isNotEmpty ? surahAyahs.last.ayahNumber : ayah.ayahNumber;

    setState(() {
      _selectedAyah = ayah;
      _rangeMode = HifzRangeMode.singleAyah;
      _rangeStartAyah = ayah.ayahNumber;
      _rangeEndAyah = (ayah.ayahNumber + 4).clamp(1, maxAyah);
    });
  }

  void _jumpToPage(int pageNumber) {
    final targetIndex = (pageNumber - 1).clamp(0, 603);
    _pageController.jumpToPage(targetIndex);
    _recitationController.closeSession();
    setState(() {
      _currentPage = pageNumber;
      _selectedAyah = null;
    });
    _audioService.stop();
  }

  void _openSurahIndex() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SurahIndexScreen(
          pages: _pages,
          onSelectPage: _jumpToPage,
        ),
      ),
    );
  }

  void _showWajhBottomNote(WajhHighlight note) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(note.noteAr, textDirection: TextDirection.rtl),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentAyahs = _pages[_currentPage] ?? [];
    final currentSurahName =
        currentAyahs.isNotEmpty ? currentAyahs.first.surahNameAr : 'المصحف الشريف';

    final maxAyahInSelectedSurah = _selectedAyah != null
        ? (_getAllAyahsOfSurah(_selectedAyah!.surahNumber)
                .lastOrNull
                ?.ayahNumber ??
            _selectedAyah!.ayahNumber)
        : 1;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Column(
          children: [
            MushafTopBar(
              surahName: currentSurahName,
              pageNumber: _currentPage,
              streakDays: 5,
              xpPoints: 320,
              isDarkMode: widget.isDarkMode,
              onMenuSelected: (value) {
                if (value == 'fahras') {
                  _openSurahIndex();
                } else if (value == 'theme') {
                  widget.onToggleTheme();
                }
              },
            ),
                        Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: 604,
                physics: const BouncingScrollPhysics(),
                onPageChanged: (index) =>
                    setState(() => _currentPage = index + 1),
                itemBuilder: (context, index) {
                  final pageNum = index + 1;
                  return ListenableBuilder(
                    listenable: _recitationController,
                    builder: (context, _) {
                      return MushafPageWidget(
                        pageNumber: pageNum,
                        ayahs: _pages[pageNum] ?? [],
                        selectedAyahKey: _selectedAyah?.key,
                        activeRangeAyahs: _buildActivePlaylist(), // <--- AJOUTEZ CETTE LIGNE ICI
                        showWajhanColors: _showWajhanColors,
                        isRecitingMode: _recitationController.isPanelOpen,
                        revealedWordCount:
                            _recitationController.revealedWordCount,
                        isDarkMode: widget.isDarkMode,
                        onSelectAyah: _onSelectAyahFromPage,
                        onTapWajhNote: _showWajhBottomNote,
                      );
                    },
                  );
                },
              ),
            ),

            if (_selectedAyah != null)
              Mp3BottomBar(
                selectedAyah: _selectedAyah!,
                activePlaylist: _buildActivePlaylist(),
                rangeMode: _rangeMode,
                rangeStartAyah: _rangeStartAyah,
                rangeEndAyah: _rangeEndAyah,
                maxAyahInSurah: maxAyahInSelectedSurah,
                isPlaying: _audioService.isPlaying,
                playbackSpeed: _playbackSpeed,
                showWajhanColors: _showWajhanColors,
                recitationController: _recitationController,
                onChangeRangeMode: (mode) =>
                    setState(() => _rangeMode = mode),
                onChangeCustomRange: (start, end) => setState(() {
                  _rangeStartAyah = start;
                  _rangeEndAyah = end;
                }),
                onTogglePlayPause: () async {
                  if (_audioService.currentAyah == null) {
                    await _startPlaybackWithCurrentSettings();
                  } else {
                    await _audioService.togglePlayPause();
                  }
                },
                onStop: () => _audioService.stop(),
                onChangeSpeed: (spd) {
                  setState(() => _playbackSpeed = spd);
                  _audioService.setSpeed(spd);
                },
                onToggleWajhanColors: (val) =>
                    setState(() => _showWajhanColors = val),
                onCloseBar: () {
                  _audioService.stop();
                  setState(() => _selectedAyah = null);
                },
),
],
),
),
);
}
}