import 'shared_pref.dart';

class WebSessionStorage {
  static void setItem(String key, String value) {
    LocalStoragePref.pref.setString(key, value);
  }

  static String? getItem(String key) {
    return LocalStoragePref.pref.getString(key);
  }

  static void removeItem(String key) {
    LocalStoragePref.pref.remove(key);
  }

  static void setBool(String key, bool value) {
    LocalStoragePref.pref.setBool(key, value);
  }

  static bool? getBool(String key) {
    return LocalStoragePref.pref.getBool(key);
  }
}
