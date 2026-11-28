import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef Clock = DateTime Function();

final clockProvider = Provider<Clock>((ref) => DateTime.now);

/// Recalcula periodicamente telas e lembretes dependentes de horário.
final nowProvider = NotifierProvider<NowNotifier, DateTime>(NowNotifier.new);

class NowNotifier extends Notifier<DateTime> {
  static const tick = Duration(seconds: 20);

  @override
  DateTime build() {
    final clock = ref.watch(clockProvider);
    final timer = Timer.periodic(tick, (_) => state = clock());
    ref.onDispose(timer.cancel);
    return clock();
  }

  void refresh() => state = ref.read(clockProvider)();
}
