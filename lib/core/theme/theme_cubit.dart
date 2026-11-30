import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Light by default (it does not follow the phone setting). When the student
/// switches mode on the Account screen the choice is saved and used next time.
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit({
    FlutterSecureStorage storage = const FlutterSecureStorage(),
    ThemeMode initial = ThemeMode.light,
  })  : _storage = storage,
        super(initial);

  static const _key = 'prana_theme_mode';

  final FlutterSecureStorage _storage;

  /// Reads the saved choice (light when nothing is saved or storage fails).
  static Future<ThemeCubit> restore({
    FlutterSecureStorage storage = const FlutterSecureStorage(),
  }) async {
    var mode = ThemeMode.light;
    try {
      mode = (await storage.read(key: _key)) == 'dark'
          ? ThemeMode.dark
          : ThemeMode.light;
    } catch (_) {
      // Keep light.
    }
    return ThemeCubit(storage: storage, initial: mode);
  }

  void useLight() => _set(ThemeMode.light);
  void useDark() => _set(ThemeMode.dark);

  void toggle(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    _set(brightness == Brightness.dark ? ThemeMode.light : ThemeMode.dark);
  }

  void _set(ThemeMode mode) {
    emit(mode);
    // Fire and forget: a storage failure must not block the switch.
    _storage
        .write(key: _key, value: mode == ThemeMode.dark ? 'dark' : 'light')
        .catchError((Object _) {});
  }
}
