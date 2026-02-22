import 'dart:convert';

import 'package:flutter/services.dart';

class AppConfig {
  static late String baseURL;
  static Future<void> load() async {
    final jsonString = await rootBundle.loadString('assets/config.json');
    final jsonMap = jsonDecode(jsonString);
    baseURL = jsonMap['baseURL'];
  }
}
