import '../data/json_fields.dart';

/// 保存データの日付の項目。無ければ null、日付でなければ [FormatException]。
Day? readOptionalDay(JsonMap json, String key) =>
    json.containsKey(key) ? Day.parse(readField<String>(json, key)) : null;

/// 時刻を持たない暦の日付（端末の年月日）。
class Day implements Comparable<Day> {
  const Day(this.year, this.month, this.day);

  factory Day.fromDateTime(DateTime time) =>
      Day(time.year, time.month, time.day);

  /// `yyyy-MM-dd` だけを受ける。存在しない日付は [FormatException]。
  factory Day.parse(String text) {
    final match = _pattern.firstMatch(text);
    if (match == null) throw FormatException('Invalid day: $text');
    final day = Day(
      int.parse(match[1]!),
      int.parse(match[2]!),
      int.parse(match[3]!),
    );
    if (day._utc.month != day.month || day._utc.day != day.day) {
      throw FormatException('Invalid day: $text');
    }
    return day;
  }

  static final _pattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  final int year;
  final int month;
  final int day;

  /// 端末の暦の0時。表示と日付選択に使う。
  DateTime toDateTime() => DateTime(year, month, day);

  DateTime get _utc => DateTime.utc(year, month, day);

  /// [other] までの日数。UTC の暦で数えるので、夏時間の日もずれない。
  int daysUntil(Day other) => other._utc.difference(_utc).inDays;

  @override
  int compareTo(Day other) => _utc.compareTo(other._utc);

  @override
  bool operator ==(Object other) =>
      other is Day &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';
}
