class QalunRuleMatch {
  final String ruleNameAr;
  final String ruleSummaryAr;
  final bool hasTwoWajhan;

  const QalunRuleMatch({
    required this.ruleNameAr,
    required this.ruleSummaryAr,
    required this.hasTwoWajhan,
  });
}

class QalunTajweedAnalyzer {
  static QalunRuleMatch? analyzeWord(String word, {String? nextWord}) {
    if (word.contains('مُۥ') ||
        (word.endsWith('مُ') && nextWord != null && nextWord.isNotEmpty)) {
      return const QalunRuleMatch(
        ruleNameAr: 'صلة ميم الجمع',
        ruleSummaryAr: 'لقالون وجهان: الإسكان (مُقَدَّم) أو الصلة بواو مدية (حركتان)',
        hasTwoWajhan: true,
      );
    }
    if ((word.endsWith('آ') || word.endsWith('وٓ') || word.endsWith('يٓ') || word.endsWith('ىٓ')) &&
        nextWord != null &&
        (nextWord.startsWith('أ') || nextWord.startsWith('إ') || nextWord.startsWith('ء'))) {
      return const QalunRuleMatch(
        ruleNameAr: 'المد المنفصل',
        ruleSummaryAr: 'لقالون وجهان: القصر حركتان (مُقَدَّم) أو التوسط أربع حركات',
        hasTwoWajhan: true,
      );
    }
    if (word.contains('\u06EC') || word.contains('ءَا۬') || word.contains('أَا۬')) {
      return const QalunRuleMatch(
        ruleNameAr: 'تسهيل الهمزة',
        ruleSummaryAr: 'تسهيل الهمزة الثانية بين الهمزة والألف مع الإدخال لقالون',
        hasTwoWajhan: false,
      );
    }
    if (word.contains('\u065C') || word.contains('التَّوْرَىٰ')) {
      return const QalunRuleMatch(
        ruleNameAr: 'التقليل (بين الفتح والإمالة)',
        ruleSummaryAr: 'تقليل الألف نحو الياء في المواضع المخصوصة لقالون',
        hasTwoWajhan: true,
      );
    }
    return null;
  }
}