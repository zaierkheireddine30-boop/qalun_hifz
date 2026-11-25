import 'package:flutter/foundation.dart';
import '../../data/models/ayah_model.dart';
import '../services/arabic_recitation_service.dart';
import '../services/qalun_tadqiq_service.dart';

class RecitationTadqiqController extends ChangeNotifier {
  late final ArabicRecitationService _recitationService;
  final QalunTadqiqService _tadqiqService = QalunTadqiqService();

  List<AyahModel> _playlist = [];
  int _currentIndex = 0;
  bool _isPanelOpen = false;
  int _revealedWordCount = 0;
  Set<int> _promptedWordIndices = {};
  QalunTadqiqResult? _tadqiqResult;
  String? _errorMessage;

  final Function(AyahModel activeAyah)? onActiveAyahChanged;

  RecitationTadqiqController({this.onActiveAyahChanged}) {
    _recitationService = ArabicRecitationService(
      onStateChanged: notifyListeners,
      onWordProgress: (revealedCount, promptedIndices, isComplete) async {
        _revealedWordCount = revealedCount;
        _promptedWordIndices = promptedIndices;
        notifyListeners();

        // Si le verset en cours est terminé et qu'il reste des versets dans la plage
        if (isComplete && _currentIndex + 1 < _playlist.length) {
          await Future.delayed(const Duration(milliseconds: 700));
          if (!_isPanelOpen) return;
          _currentIndex++;
          _revealedWordCount = 0;
          _promptedWordIndices = {};
          onActiveAyahChanged?.call(_playlist[_currentIndex]);
          notifyListeners();
          await _recitationService.startWordByWordListening(
            targetWords: _playlist[_currentIndex].words,
          );
        }
      },
      onError: (msg) {
        _errorMessage = msg;
        notifyListeners();
      },
    );
  }

  AyahModel? get targetAyah =>
      (_playlist.isNotEmpty && _currentIndex < _playlist.length)
          ? _playlist[_currentIndex]
          : null;
  List<AyahModel> get playlist => _playlist;
  int get currentIndex => _currentIndex;
  bool get isPanelOpen => _isPanelOpen;
  bool get isListening => _recitationService.isListening;
  int get revealedWordCount => _revealedWordCount;
  Set<int> get promptedWordIndices => _promptedWordIndices;
  bool get isTadqiqRecording => _tadqiqService.isRecording;
  bool get isTadqiqAnalyzing => _tadqiqService.isAnalyzing;
  QalunTadqiqResult? get tadqiqResult => _tadqiqResult;
  String? get errorMessage => _errorMessage;

  Future<void> startSession(List<AyahModel> ayahs) async {
    if (ayahs.isEmpty) return;
    _playlist = ayahs;
    _currentIndex = 0;
    _isPanelOpen = true;
    _revealedWordCount = 0;
    _promptedWordIndices = {};
    _tadqiqResult = null;
    _errorMessage = null;
    onActiveAyahChanged?.call(_playlist.first);
    notifyListeners();

    await _recitationService.startWordByWordListening(
      targetWords: _playlist.first.words,
    );
  }

  Future<void> restartWordByWord() async {
    if (_playlist.isEmpty) return;
    _currentIndex = 0;
    _revealedWordCount = 0;
    _promptedWordIndices = {};
    _tadqiqResult = null;
    _errorMessage = null;
    onActiveAyahChanged?.call(_playlist.first);
    notifyListeners();

    await _recitationService.startWordByWordListening(
      targetWords: _playlist.first.words,
    );
  }

  Future<void> toggleTadqiq() async {
    final current = targetAyah;
    if (current == null) return;

    if (_tadqiqService.isRecording) {
      notifyListeners();
      final fullText = _playlist.map((a) => a.textUthmani).join(' ');
      final labelAyah = _playlist.length > 1
          ? _playlist.first.ayahNumber
          : current.ayahNumber;
      final res = await _tadqiqService.stopAndRunTadqiq(
        surahNameAr: current.surahNameAr,
        ayahNumber: labelAyah,
        ayahTextUthmani: fullText,
      );
      _tadqiqResult = res;
      notifyListeners();
    } else {
      await _recitationService.stopListening();
      _tadqiqResult = null;
      _errorMessage = null;
      final started = await _tadqiqService.startTadqiqRecording();
      if (!started) {
        _errorMessage = 'يرجى السماح بصلاحية الميكروفون للتدقيق الصوتي';
      }
      notifyListeners();
    }
  }

  Future<void> closeSession() async {
    await _recitationService.stopListening();
    _isPanelOpen = false;
    _playlist = [];
    _currentIndex = 0;
    _tadqiqResult = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _recitationService.dispose();
    _tadqiqService.dispose();
    super.dispose();
  }
}
