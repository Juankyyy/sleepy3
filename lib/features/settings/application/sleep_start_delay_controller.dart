import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/sleep_start_delay.dart';
import 'settings_providers.dart';

final initialSleepStartDelayProvider = Provider<SleepStartDelay>(
  (ref) => SleepStartDelay.none,
);

final sleepStartDelayProvider =
    NotifierProvider<SleepStartDelayController, SleepStartDelay>(
      SleepStartDelayController.new,
    );

class SleepStartDelayController extends Notifier<SleepStartDelay> {
  Future<void> _writeQueue = Future<void>.value();

  @override
  SleepStartDelay build() => ref.watch(initialSleepStartDelayProvider);

  Future<bool> select(SleepStartDelay delay) async {
    final store = ref.read(settingsStoreProvider);
    final write = _writeQueue.then((_) => store.saveSleepStartDelay(delay));
    _writeQueue = write.catchError((Object error, StackTrace stackTrace) {
      debugPrint(
        'Sleepy3: could not save the sleep start delay: $error\n$stackTrace',
      );
    });
    try {
      await write;
      if (ref.mounted) state = delay;
      return true;
    } catch (_) {
      return false;
    }
  }
}
