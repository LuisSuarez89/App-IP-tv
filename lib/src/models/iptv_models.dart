class IptvSource {
  const IptvSource({
    required this.id,
    required this.name,
    required this.url,
    required this.enabled,
    this.description,
  });

  final String id;
  final String name;
  final String url;
  final bool enabled;
  final String? description;

  factory IptvSource.fromJson(Map<String, dynamic> json) {
    return IptvSource(
      id: json['id'] as String,
      name: json['name'] as String,
      url: json['url'] as String,
      enabled: json['enabled'] as bool? ?? true,
      description: json['description'] as String?,
    );
  }
}

class IptvChannel {
  const IptvChannel({
    required this.id,
    required this.name,
    required this.streamUrl,
    required this.category,
    required this.subcategory,
    this.logoUrl,
  });

  final String id;
  final String name;
  final String streamUrl;
  final String category;
  final String subcategory;
  final String? logoUrl;
}
