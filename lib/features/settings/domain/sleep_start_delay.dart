enum SleepStartDelay {
  none(0),
  five(5),
  ten(10),
  fifteen(15),
  thirty(30);

  const SleepStartDelay(this.minutes);

  final int minutes;

  Duration get duration => Duration(minutes: minutes);

  static SleepStartDelay fromStorageValue(String? value) {
    final minutes = int.tryParse(value ?? '');
    return values.firstWhere(
      (option) => option.minutes == minutes,
      orElse: () => none,
    );
  }
}
