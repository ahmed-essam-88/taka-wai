/// One day's snapshot of the user's ESTIMATED consumption (not a meter reading).
class EnergyRecord {
  final String date; // yyyy-MM-dd
  final double dailyKwh;
  final double monthlyKwh;
  final double cost;
  const EnergyRecord(this.date, this.dailyKwh, this.monthlyKwh, this.cost);

  DateTime get day => DateTime.parse(date);

  Map<String, dynamic> toJson() =>
      {'date': date, 'daily': dailyKwh, 'monthly': monthlyKwh, 'cost': cost};
  factory EnergyRecord.fromJson(Map<String, dynamic> j) => EnergyRecord(
      j['date'] as String,
      (j['daily'] as num).toDouble(),
      (j['monthly'] as num).toDouble(),
      (j['cost'] as num).toDouble());

  static String dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
