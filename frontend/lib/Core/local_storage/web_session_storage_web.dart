import 'dart:html' as html;

class WebSessionStorage {
  static void setItem(String key, String value) {
    html.window.sessionStorage[key] = value;
  }

  static String? getItem(String key) {
    return html.window.sessionStorage[key];
  }

  static void removeItem(String key) {
    html.window.sessionStorage.remove(key);
  }

  static void setBool(String key, bool value) {
    html.window.sessionStorage[key] = value.toString();
  }

  static bool? getBool(String key) {
    final val = html.window.sessionStorage[key];
    if (val == null) return null;
    return val == 'true';
  }
}
