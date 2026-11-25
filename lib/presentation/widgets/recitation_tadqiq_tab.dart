import 'package:flutter/material.dart';
import '../../core/controllers/recitation_tadqiq_controller.dart';
import '../../core/services/qalun_tajweed_analyzer.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/ayah_model.dart';

class RecitationTadqiqTab extends StatelessWidget {
  final AyahModel selectedAyah;
  final RecitationTadqiqController controller;

  const RecitationTadqiqTab({
    super.key,
    required this.selectedAyah,
    required this.controller,
  });

  QalunRuleMatch? _findRule(AyahModel ayah, int revealedCount) {
    final words = ayah.words;
    if (words.isEmpty) return null;
    final idx = revealedCount.clamp(0, words.length - 1);
    final next = (idx + 1 < words.length) ? words[idx + 1] : null;
    return QalunTajweedAnalyzer.analyzeWord(words[idx], nextWord: next);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final activeAyah = controller.targetAyah ?? selectedAyah;
        final rule = _findRule(activeAyah, controller.revealedWordCount);
        final totalInRange = controller.playlist.length;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (totalInRange > 1)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  'الآية ${controller.currentIndex + 1} من $totalInRange (آية ${activeAyah.ayahNumber})',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.goldAccent,
                  ),
                ),
              ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.emeraldPrimary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: AppTheme.emeraldPrimary.withValues(alpha: 0.25)),
              ),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 4,
                children: activeAyah.words.asMap().entries.map((e) {
                  final idx = e.key;
                  final w = e.value;
                  final isLast = idx == activeAyah.words.length - 1;
                  final isPrompted =
                      controller.promptedWordIndices.contains(idx);
                  final revealed = isLast ||
                      idx < controller.revealedWordCount ||
                      controller.tadqiqResult != null;

                  final color = !revealed
                      ? Colors.grey.shade400
                      : (isLast
                          ? AppTheme.goldAccent
                          : (isPrompted
                              ? Colors.amber.shade800
                              : AppTheme.emeraldPrimary));

                  return Text(
                    revealed ? w : ('ـ' * w.length),
                    style: TextStyle(
                      fontFamily: 'KFGQPCQaloon',
                      fontSize: 21,
                      height: 1.5,
                      color: color,
                    ),
                  );
                }).toList(),
              ),
            ),
            if (rule != null) ...[
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppTheme.goldAccent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'تنبيه قالون (${rule.ruleNameAr}): ${rule.ruleSummaryAr}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
            if (controller.errorMessage != null) ...[
              const SizedBox(height: 4),
              Text(
                controller.errorMessage!,
                style: TextStyle(color: Colors.red.shade700, fontSize: 11.5),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: controller.restartWordByWord,
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const Text('إعادة التسميع',
                      style: TextStyle(fontSize: 12)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.emeraldPrimary,
                    side: const BorderSide(color: AppTheme.emeraldPrimary),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                ),
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: controller.isTadqiqAnalyzing
                      ? null
                      : controller.toggleTadqiq,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: controller.isTadqiqRecording
                        ? Colors.red.shade700
                        : AppTheme.goldAccent,
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  ),
                  icon: Icon(
                    controller.isTadqiqRecording
                        ? Icons.stop_circle
                        : Icons.verified_user,
                    size: 17,
                  ),
                  label: Text(
                    controller.isTadqiqAnalyzing
                        ? 'جاري التدقيق...'
                        : (controller.isTadqiqRecording
                            ? 'إيقاف وتدقيق'
                            : 'تدقيق قالون (AI)'),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            if (controller.tadqiqResult != null) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.emeraldPrimary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    Text(
                      'النتيجة: ${controller.tadqiqResult!.accuracyScore}% • ${controller.tadqiqResult!.selectedWajhAr}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: AppTheme.emeraldPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      controller.tadqiqResult!.detailedFeedbackAr,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
