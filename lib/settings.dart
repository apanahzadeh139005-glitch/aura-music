import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ترجمه: اول فارسی بعد انگلیسی
String tr(String fa, String en) => Settings.instance.isFa ? fa : en;

/// عدد با رقم فارسی یا انگلیسی
String nf(int n) {
  if (!Settings.instance.isFa) return n.toString();
  const d = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  return n.toString().split('').map((c) {
    final i = int.tryParse(c);
    return i == null ? c : d[i];
  }).join();
}

class Settings extends ChangeNotifier {
  Settings._();
  static final Settings instance = Settings._();

  ThemeMode themeMode = ThemeMode.system;
  String lang = 'fa';
  int minSeconds = 30;
  bool reopenSettings = false;
  SharedPreferences? _prefs;

  bool get isFa => lang == 'fa';
  TextDirection get direction => isFa ? TextDirection.rtl : TextDirection.ltr;

  Future<void> init() async {
    final p = await SharedPreferences.getInstance();
    _prefs = p;
    switch (p.getString('theme')) {
      case 'light':
        themeMode = ThemeMode.light;
      case 'dark':
        themeMode = ThemeMode.dark;
      default:
        themeMode = ThemeMode.system;
    }
    lang = p.getString('lang') == 'en' ? 'en' : 'fa';
    minSeconds = p.getInt('min_sec') ?? 30;
  }

  void setThemeMode(ThemeMode m) {
    themeMode = m;
    notifyListeners();
    final v = m == ThemeMode.light
        ? 'light'
        : (m == ThemeMode.dark ? 'dark' : 'system');
    _prefs?.setString('theme', v);
  }

  void setLang(String l) {
    if (l == lang) return;
    lang = l;
    reopenSettings = true;
    notifyListeners();
    _prefs?.setString('lang', l);
  }

  void setMinSeconds(int s) {
    minSeconds = s;
    notifyListeners();
    _prefs?.setInt('min_sec', s);
  }
}