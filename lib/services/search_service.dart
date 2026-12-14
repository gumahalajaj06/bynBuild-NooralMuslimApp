final _marks = RegExp('[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]');

/// تطبيع النص العربي: إزالة التشكيل والتطويل وتوحيد الألف والياء والتاء المربوطة.
String normalizeAr(String s) {
  var t = s.replaceAll(_marks, '');
  t = t
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ٱ', 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه');
  return t.toLowerCase().trim();
}
