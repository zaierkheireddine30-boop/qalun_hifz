class WajhHighlight {
  final int wordIndex;
  final String type;
  final String noteAr;

  const WajhHighlight({
    required this.wordIndex,
    required this.type,
    required this.noteAr,
  });

  factory WajhHighlight.fromJson(Map<String, dynamic> json) {
    return WajhHighlight(
      wordIndex: json['word_index'] as int,
      type: json['type'] as String,
      noteAr: json['note_ar'] as String,
    );
  }
}

class AyahModel {
  final int id;
  final int surahNumber;
  final String surahNameAr;
  final int ayahNumber;
  final int pageNumber;
  final int hizbNumber;
  final int lineStart;
  final int lineEnd;
  final String textUthmani;
  final List<WajhHighlight> highlights;

  const AyahModel({
    this.id = 0,
    required this.surahNumber,
    required this.surahNameAr,
    required this.ayahNumber,
    required this.pageNumber,
    required this.hizbNumber,
    this.lineStart = 1,
    this.lineEnd = 15,
    required this.textUthmani,
    this.highlights = const [],
  });

  String get key => '$surahNumber:$ayahNumber';

  /// Nettoie le chiffre oriental final du JSON et le remplace par la rosace avec chiffre arabe tunisien (1, 2, 3...)
  List<String> get words {
    final cleanedText = textUthmani
        .trim()
        .replaceAll(RegExp(r'[\u0660-\u0669\u06F0-\u06F90-9۝]+$'), '')
        .trim();
    final tokens = cleanedText.split(RegExp(r'\s+'));
    tokens.add('﴿$ayahNumber﴾');
    return tokens;
  }

  static int _parseFirstInt(dynamic raw, int fallback) {
    if (raw == null) return fallback;
    if (raw is int) return raw;
    final match = RegExp(r'\d+').firstMatch(raw.toString());
    if (match == null) return fallback;
    return int.tryParse(match.group(0)!) ?? fallback;
  }

  factory AyahModel.fromJson(
    Map<String, dynamic> json,
    List<WajhHighlight> highlights,
  ) {
    return AyahModel(
      id: _parseFirstInt(json['id'], 0),
      surahNumber: _parseFirstInt(json['sura_no'] ?? json['sora'], 1),
      surahNameAr: '${json['sura_name_ar'] ?? json['sora_name_ar'] ?? ''}'.trim(),
      ayahNumber: _parseFirstInt(json['aya_no'], 1),
      pageNumber: _parseFirstInt(json['page'], 1),
      hizbNumber: _parseFirstInt(json['jozz'], 1),
      lineStart: _parseFirstInt(json['line_start'], 1),
      lineEnd: _parseFirstInt(json['line_end'], 15),
      textUthmani: '${json['aya_text'] ?? ''}'.trim(),
      highlights: highlights,
    );
  }
}
