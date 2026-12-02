enum UserReportReason {
  inappropriateName('inappropriate_name', 'اسم غير لائق'),
  harassment('harassment', 'إساءة أو مضايقة'),
  spam('spam', 'إزعاج متكرر'),
  other('other', 'سبب آخر');

  const UserReportReason(this.value, this.arabicLabel);

  final String value;
  final String arabicLabel;
}
