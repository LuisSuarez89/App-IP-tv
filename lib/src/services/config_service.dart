import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/iptv_models.dart';

class AppConfig {
  const AppConfig({
    required this.sources,
    required this.hiddenCategories,
    required this.hiddenSubcategories,
  });

  final List<IptvSource> sources;
  final Set<String> hiddenCategories;
  final Set<String> hiddenSubcategories;

  factory AppConfig.fromJson(Map<String, dynamic> json) {
    final rawSources = (json['sources'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    final visibility =
        (json['categoryVisibility'] as Map<String, dynamic>? ?? const {});

    return AppConfig(
      sources: rawSources.map(IptvSource.fromJson).toList(growable: false),
      hiddenCategories:
          ((visibility['hiddenCategories'] as List<dynamic>? ?? const [])
                  .cast<String>())
              .toSet(),
      hiddenSubcategories:
          ((visibility['hiddenSubcategories'] as List<dynamic>? ?? const [])
                  .cast<String>())
              .toSet(),
    );
  }
}

class ConfigService {
  static const _configPath = 'assets/config/iptv_sources.json';

  Future<AppConfig> loadConfig() async {
    final content = await rootBundle.loadString(_configPath);
    final json = jsonDecode(content) as Map<String, dynamic>;
    return AppConfig.fromJson(json);
  }
}
