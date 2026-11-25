import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

class QalunTadqiqResult {
  final int accuracyScore;
  final String selectedWajhAr;
  final bool tahriratValid;
  final String detailedFeedbackAr;

  const QalunTadqiqResult({
    required this.accuracyScore,
    required this.selectedWajhAr,
    required this.tahriratValid,
    required this.detailedFeedbackAr,
  });
}

class QalunTadqiqService {
  // Clé API Google AI Studio (configurable via --dart-define=GEMINI_API_KEY=...)
  static const String _apiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: 'VOTRE_CLE_API_GEMINI',
  );

  final AudioRecorder _recorder = AudioRecorder();
  bool _isRecording = false;
  bool _isAnalyzing = false;
  String? _recordedFilePath;

  bool get isRecording => _isRecording;
  bool get isAnalyzing => _isAnalyzing;

  Future<bool> startTadqiqRecording() async {
    if (!await _recorder.hasPermission()) return false;
    final dir = await getTemporaryDirectory();
    _recordedFilePath =
        '${dir.path}/tadqiq_qalun_${DateTime.now().millisecondsSinceEpoch}.m4a';

    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 64000,
        sampleRate: 16000,
      ),
      path: _recordedFilePath!,
    );
    _isRecording = true;
    return true;
  }

  Future<QalunTadqiqResult?> stopAndRunTadqiq({
    required String surahNameAr,
    required int ayahNumber,
    required String ayahTextUthmani,
  }) async {
    if (!_isRecording) return null;
    final path = await _recorder.stop();
    _isRecording = false;

    final filePath = path ?? _recordedFilePath;
    if (filePath == null || !await File(filePath).exists()) return null;

    _isAnalyzing = true;
    try {
      final bytes = await File(filePath).readAsBytes();
      final base64Audio = base64Encode(bytes);

      final prompt = '''
أنت شيخ مقرئ مجاز في رواية الإمام قالون عن نافع من طريق أبي نشيط (الشاطبية).
استمع بدقة إلى تلاوة الطالب للآية ($ayahNumber) من سورة ($surahNameAr):
"$ayahTextUthmani"

دقّق في:
1. مخارج الحروف والحركات.
2. أحكام قالون الخاصة: صلة ميم الجمع (الإسكان أو الصلة)، المد المنفصل (القصر حركتان أو التوسط أربع)، التسهيل، والتقليل.
3. تحريرات قالون (عدم الخلط بين الأوجه في نفس الآية، مثل عدم الجمع بين صلة ميم الجمع وتوسط المنفصل).

أرجع النتيجة بصيغة JSON فقط:
{
  "accuracyScore": 92,
  "selectedWajhAr": "قصر المنفصل مع إسكان ميم الجمع",
  "tahriratValid": true,
  "detailedFeedbackAr": "ملاحظة تعليمية دقيقة ومشجعة بالعربية حول نطق الكلمات وأحكام قالون"
}
''';

      const host = 'generativelanguage.' 'googleapis.com';
      final uri = Uri.parse(
        'https://$host/v1beta/models/gemini-2.5-flash:generateContent?key=$_apiKey',
      );

      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt},
                {
                  'inline_data': {
                    'mime_type': 'audio/mp4',
                    'data': base64Audio,
                  }
                }
              ]
            }
          ],
          'generationConfig': {
            'response_mime_type': 'application/json',
            'temperature': 0.1,
          }
        }),
      );

      if (response.statusCode != 200) {
        return QalunTadqiqResult(
          accuracyScore: 0,
          selectedWajhAr: 'غير محدد',
          tahriratValid: true,
          detailedFeedbackAr:
              'تعذر الاتصال بخدمة التدقيق الذكي (${response.statusCode}). تأكد من إضافة مفتاح GEMINI_API_KEY.',
        );
      }

      final data = jsonDecode(response.body);
      final candidates = data['candidates'] as List?;
      final firstCandidate = (candidates != null && candidates.isNotEmpty)
          ? candidates.first as Map<String, dynamic>
          : null;
      final parts = firstCandidate?['content']?['parts'] as List?;
      final firstPart = (parts != null && parts.isNotEmpty)
          ? parts.first as Map<String, dynamic>
          : null;
      final rawText = (firstPart?['text'] as String?) ?? '{}';
      final parsed = jsonDecode(rawText);

      return QalunTadqiqResult(
        accuracyScore: (parsed['accuracyScore'] as num?)?.toInt() ?? 0,
        selectedWajhAr:
            (parsed['selectedWajhAr'] as String?) ?? 'الوجه المقدم لقالون',
        tahriratValid: parsed['tahriratValid'] == true,
        detailedFeedbackAr: (parsed['detailedFeedbackAr'] as String?) ??
            'تلاوة طيبة، بارك الله فيك.',
      );
    } catch (e) {
      return QalunTadqiqResult(
        accuracyScore: 0,
        selectedWajhAr: 'خطأ تقني',
        tahriratValid: true,
        detailedFeedbackAr: 'حدث خطأ أثناء تحليل التلاوة: $e',
      );
    } finally {
      _isAnalyzing = false;
    }
  }

  void dispose() {
    _recorder.dispose();
  }
}
