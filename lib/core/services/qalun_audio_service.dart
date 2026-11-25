import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import '../../data/models/ayah_model.dart';

class QalunAudioService {
  final AudioPlayer _player = AudioPlayer();

  // Carte des minutages officiels Qalun (read=270) : "sourate:verset" -> [debut_ms, fin_ms]
  final Map<String, List<int>> _timingsMap = {};

  List<AyahModel> _playlist = [];
  int _currentIndex = 0;
  int _currentRepeat = 1;
  int _targetRepeats = 4;
  double _speed = 1.0;
  bool _isPlaying = false;
  bool _infiniteLoop = false;

  final VoidCallback onStateChanged;
  final Function(AyahModel currentAyah, int currentRepeat) onAyahProgress;
  final Function(String errorMessage) onError;

  QalunAudioService({
    required this.onStateChanged,
    required this.onAyahProgress,
    required this.onError,
  }) {
    _loadTimings();
    _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        _handleTrackCompleted();
      }
    });
  }

  Future<void> _loadTimings() async {
    if (_timingsMap.isNotEmpty) return;
    try {
      final raw = await rootBundle.loadString('assets/data/qalun_timings.json');
      final Map<String, dynamic> decoded = json.decode(raw);
      decoded.forEach((key, value) {
        if (value is List && value.length >= 2) {
          final startMs = int.tryParse('${value.first}') ?? 0;
          final endMs = int.tryParse('${value.last}') ?? 0;
          if (endMs > startMs) {
            _timingsMap.putIfAbsent(key, () => [startMs, endMs]);
          }
        }
      });
    } catch (_) {}
  }

  bool get isPlaying => _isPlaying;
  int get currentRepeat => _currentRepeat;
  int get targetRepeats => _targetRepeats;
  double get speed => _speed;
  bool get loopRange => _infiniteLoop;
  AyahModel? get currentAyah =>
      (_playlist.isNotEmpty && _currentIndex < _playlist.length)
          ? _playlist[_currentIndex]
          : null;

  Future<void> playRange({
    required List<AyahModel> ayahs,
    int targetRepeats = 4,
    double speed = 1.0,
    bool loopRange = false,
  }) async {
    if (ayahs.isEmpty) return;
    await _loadTimings();
    _playlist = ayahs;
    _currentIndex = 0;
    _currentRepeat = 1;
    _targetRepeats = targetRepeats;
    _speed = speed;
    _infiniteLoop = false;
    _isPlaying = true;
    onStateChanged();
    await _playCurrentTrack();
  }

  Future<void> togglePlayPause() async {
    if (_playlist.isEmpty) return;
    if (_isPlaying) {
      _isPlaying = false;
      await _player.pause();
    } else {
      _isPlaying = true;
      if (_player.processingState == ProcessingState.idle ||
          _player.processingState == ProcessingState.completed) {
        _currentIndex = 0;
        _currentRepeat = 1;
        await _playCurrentTrack();
      } else {
        await _player.play();
      }
    }
    onStateChanged();
  }

  Future<void> stop() async {
    _isPlaying = false;
    _playlist = [];
    _currentIndex = 0;
    _currentRepeat = 1;
    await _player.stop();
    onStateChanged();
  }

  void setRepeats(int repeats) {
    _targetRepeats = repeats;
    if (_currentRepeat > _targetRepeats) {
      _currentRepeat = _targetRepeats;
    }
    onStateChanged();
  }

  Future<void> setSpeed(double newSpeed) async {
    _speed = newSpeed;
    await _player.setSpeed(newSpeed);
    onStateChanged();
  }

  void setLoopRange(bool loop) {
    _infiniteLoop = loop;
    onStateChanged();
  }

  Future<void> _handleTrackCompleted() async {
    if (!_isPlaying || _playlist.isEmpty) return;

    if (_currentRepeat < _targetRepeats) {
      _currentRepeat++;
      onAyahProgress(_playlist[_currentIndex], _currentRepeat);
      await _player.seek(Duration.zero);
      await _player.play();
      return;
    }

    if (_currentIndex + 1 < _playlist.length) {
      _currentIndex++;
      _currentRepeat = 1;
      await _playCurrentTrack();
      return;
    }

    if (_infiniteLoop) {
      _currentIndex = 0;
      _currentRepeat = 1;
      await _playCurrentTrack();
    } else {
      _isPlaying = false;
      _currentIndex = 0;
      _currentRepeat = 1;
      await _player.stop();
      onStateChanged();
    }
  }

  Future<File> _getLocalSurahCacheFile(int surahNumber) async {
    final dir = await getApplicationDocumentsDirectory();
    final audioDir = Directory('${dir.path}/husary_qaloon_r5');
    if (!await audioDir.exists()) {
      await audioDir.create(recursive: true);
    }
    final surahStr = surahNumber.toString().padLeft(3, '0');
    return File('${audioDir.path}/$surahStr.mp3');
  }

  String _buildOfficialQalunR5Url(int surahNumber) {
    final s = surahNumber.toString().padLeft(3, '0');
    const host = 'cdn.' 'mp3quran.net';
    return 'https://$host/audio/mahmoud-husary/r5/$s.mp3';
  }

  AudioSource _buildClippedSource(UriAudioSource baseSource, AyahModel ayah) {
    final bounds = _timingsMap[ayah.key];
    if (bounds != null && bounds.length >= 2 && bounds.last > bounds.first) {
      int startMs;
      if (ayah.ayahNumber == 1) {
        if (ayah.surahNumber == 1 || ayah.surahNumber == 9) {
          startMs = 0;
        } else {
          startMs = (bounds.first - 3200).clamp(5200, bounds.first);
        }
      } else {
        startMs = (bounds.first - 380).clamp(0, bounds.last);
      }

      return ClippingAudioSource(
        child: baseSource,
        start: Duration(milliseconds: startMs),
        end: Duration(milliseconds: bounds.last),
      );
    }
    return baseSource;
  }

  Future<void> _playCurrentTrack() async {
    if (_playlist.isEmpty || _currentIndex >= _playlist.length) return;
    final ayah = _playlist[_currentIndex];
    onAyahProgress(ayah, _currentRepeat);

    try {
      final localFile = await _getLocalSurahCacheFile(ayah.surahNumber);

      if (await localFile.exists() && await localFile.length() > 10000) {
        final fileSource = AudioSource.file(localFile.path);
        final clipped = _buildClippedSource(fileSource, ayah);
        await _player.setAudioSource(clipped);
        await _player.setSpeed(_speed);
        if (_isPlaying) await _player.play();
        return;
      }

      final url = _buildOfficialQalunR5Url(ayah.surahNumber);
      final uriSource = AudioSource.uri(Uri.parse(url));
      final clipped = _buildClippedSource(uriSource, ayah);
      await _player.setAudioSource(clipped).timeout(const Duration(seconds: 12));
      await _player.setSpeed(_speed);
      if (_isPlaying) {
        _player.play();
      }
      _downloadInBackground(url, localFile);
    } catch (e) {
      _isPlaying = false;
      onStateChanged();
      onError(
          'تعذر تحميل تلاوة الشيخ الحصري برواية قالون (${ayah.surahNameAr} ${ayah.ayahNumber}). تأكد من اتصال الواي فاي.');
    }
  }

  Future<void> _downloadInBackground(String url, File targetFile) async {
    try {
      final client = http.Client();
      final request = http.Request('GET', Uri.parse(url));
      final streamedResponse = await client.send(request);
      if (streamedResponse.statusCode == 200) {
        final tempFile = File('${targetFile.path}.tmp');
        final sink = tempFile.openWrite();
        await streamedResponse.stream.pipe(sink);
        await sink.close();
        if (await tempFile.length() > 10000) {
          await tempFile.rename(targetFile.path);
        }
      }
      client.close();
    } catch (_) {}
  }

  void dispose() {
    _player.dispose();
  }
}
