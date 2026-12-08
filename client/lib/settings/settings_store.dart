import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_settings.dart';
import 'settings_codec.dart';

/// アプリ全体の設定を端末に読み書きする。
class SettingsStore {
  const SettingsStore(this._preferences);

  final SharedPreferencesAsync _preferences;

  static const key = 'itcertexam.settings';

  /// 読めなければ既定値として返す。投げない。
  Future<AppSettings> load() async {
    try {
      return SettingsCodec.decode(await _preferences.getString(key));
    } catch (e) {
      debugPrint('設定を読めなかった: $e');
      return AppSettings.defaults;
    }
  }

  Future<void> save(AppSettings settings) =>
      _preferences.setString(key, SettingsCodec.encode(settings));
}
