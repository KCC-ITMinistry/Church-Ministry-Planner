import 'package:timezone/timezone.dart' as tz;

extension DateTimeIstExtension on DateTime {
  /// Converts this [DateTime] to Indian Standard Time (IST).
  ///
  /// This ensures consistency with the database which is viewed in GMT+05:30.
  DateTime toIst() {
    final istLocation = tz.getLocation('Asia/Kolkata');
    return tz.TZDateTime.from(this, istLocation);
  }

  /// Treats this [DateTime] as if it were in IST, and converts it to UTC.
  ///
  /// Useful for input forms where the user selects "10:00 AM" (implying IST),
  /// and we need to store the corresponding UTC timestamp.
  DateTime fromIstToUtc() {
    final istLocation = tz.getLocation('Asia/Kolkata');
    // Create a TZDateTime in IST with the same face-value components
    final istDate = tz.TZDateTime(
      istLocation,
      year,
      month,
      day,
      hour,
      minute,
      second,
      millisecond,
      microsecond,
    );
    return istDate.toUtc();
  }
}
