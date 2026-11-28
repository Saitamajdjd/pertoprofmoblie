import 'dart:collection';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../errors/app_failure.dart';

/// Log em memória sem dados pessoais (só origem, tipo e código).
class AppLogEntry {
  const AppLogEntry({
    required this.at,
    required this.source,
    required this.type,
    this.code,
  });
  final DateTime at;
  final String source, type;
  final String? code;

  @override
  String toString() =>
      '[${at.toIso8601String()}] $source: $type${code == null ? '' : ' ($code)'}';
}

abstract final class AppLogger {
  static const capacity = 50;
  static final _entries = ListQueue<AppLogEntry>();

  static List<AppLogEntry> get entries => List.unmodifiable(_entries);

  static void error(String source, Object error) {
    final entry = AppLogEntry(
      at: DateTime.now(),
      source: source,
      type: _typeOf(error),
      code: _codeOf(error),
    );
    _entries.addLast(entry);
    while (_entries.length > capacity) {
      _entries.removeFirst();
    }
    if (kDebugMode) debugPrint('PertoProf erro: $entry');
  }

  static void clear() => _entries.clear();

  /// Nunca grava error.toString() para não vazar dados pessoais.
  static String _typeOf(Object error) => switch (error) {
    FirebaseException() => 'FirebaseException',
    AppFailure() => 'AppFailure',
    FlutterError() => 'FlutterError',
    StateError() => 'StateError',
    ArgumentError() => 'ArgumentError',
    TypeError() => 'TypeError',
    _ => error.runtimeType.toString(),
  };

  static String? _codeOf(Object error) => switch (error) {
    FirebaseException(:final plugin, :final code) => '$plugin/$code',
    _ => null,
  };

  static void installGlobalHandlers() {
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      error('flutter', details.exception);
      previous?.call(details);
    };
    PlatformDispatcher.instance.onError = (exception, stack) {
      error('platform', exception);
      return false;
    };
  }
}
