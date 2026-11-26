import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class HifzProgressStorage {
  static const String _keyCompletedAyahs = 'qalun_completed_ayahs';
  static const String _keyLastPage = 'qalun_last_page';
  static const String _keyPendingTadqiq = 'qalun_pending_tadqiq';

  /// Sauvegarde immédiatement un verset mémorisé (hors-ligne ou en ligne)
  static Future<void> markAyahCompleted({
    required String ayahKey,
    required int pageNumber,
    required int promptedWordsCount,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyCompletedAyahs);
    final Map<String, dynamic> data =
        raw != null ? jsonDecode(raw) as Map<String, dynamic> : {};

    data[ayahKey] = {
      'completedAt': DateTime.now().toIso8601String(),
      'promptedWords': promptedWordsCount,
    };

    await prefs.setString(_keyCompletedAyahs, jsonEncode(data));
    await prefs.setInt(_keyLastPage, pageNumber);
  }

  /// Récupère la dernière page ouverte pour reprendre au même endroit
  static Future<int> getLastPage() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyLastPage) ?? 1;
  }

  /// Nombre total de versets validés (XP / progression)
  static Future<int> getCompletedCount() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyCompletedAyahs);
    if (raw == null) return 0;
    return (jsonDecode(raw) as Map<String, dynamic>).length;
  }

  /// Met en file d'attente un enregistrement Tadqiq fait hors-ligne
  static Future<void> enqueueOfflineTadqiq({
    required String audioPath,
    required String surahNameAr,
    required int ayahNumber,
    required String ayahTextUthmani,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_keyPendingTadqiq) ?? [];
    list.add(jsonEncode({
      'audioPath': audioPath,
      'surahNameAr': surahNameAr,
      'ayahNumber': ayahNumber,
      'ayahTextUthmani': ayahTextUthmani,
      'createdAt': DateTime.now().toIso8601String(),
    }));
    await prefs.setStringList(_keyPendingTadqiq, list);
  }

  /// Récupère et vide la file d'attente dès que la tablette retrouve Internet
  static Future<List<Map<String, dynamic>>> popAllPendingTadqiq() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_keyPendingTadqiq) ?? [];
    if (list.isEmpty) return [];
    await prefs.remove(_keyPendingTadqiq);
    return list.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
  }
}
