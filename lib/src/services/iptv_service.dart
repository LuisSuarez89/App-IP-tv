import 'package:http/http.dart' as http;

import '../models/iptv_models.dart';

class IptvService {
  Future<List<IptvChannel>> fetchChannels(String m3uUrl) async {
    final response = await http.get(Uri.parse(m3uUrl));
    if (response.statusCode != 200) {
      throw Exception('No se pudo cargar la lista IPTV. Código ${response.statusCode}');
    }

    return _parseM3u(response.body);
  }

  List<IptvChannel> _parseM3u(String content) {
    final lines = content.split('\n').map((e) => e.trim()).toList();
    final channels = <IptvChannel>[];

    for (var i = 0; i < lines.length - 1; i++) {
      final line = lines[i];
      if (!line.startsWith('#EXTINF')) {
        continue;
      }

      final streamUrl = lines[i + 1];
      if (!streamUrl.startsWith('http')) {
        continue;
      }

      final name = _extractName(line);
      final attrs = _extractAttributes(line);
      final category = attrs['group-title']?.trim().isNotEmpty == true
          ? attrs['group-title']!.trim()
          : 'Sin categoría';
      final subcategory = attrs['tvg-country']?.trim().isNotEmpty == true
          ? attrs['tvg-country']!.trim()
          : (attrs['tvg-language']?.trim().isNotEmpty == true
              ? attrs['tvg-language']!.trim()
              : 'General');

      channels.add(
        IptvChannel(
          id: '${name}_$streamUrl'.hashCode.toString(),
          name: name,
          streamUrl: streamUrl,
          category: category,
          subcategory: subcategory,
          logoUrl: attrs['tvg-logo'],
        ),
      );
    }

    return channels;
  }

  String _extractName(String extInfLine) {
    final commaIndex = extInfLine.indexOf(',');
    if (commaIndex < 0 || commaIndex == extInfLine.length - 1) {
      return 'Canal sin nombre';
    }
    return extInfLine.substring(commaIndex + 1).trim();
  }

  Map<String, String> _extractAttributes(String extInfLine) {
    final regex = RegExp(r'(\w+(?:-\w+)*)="([^"]*)"');
    return {
      for (final m in regex.allMatches(extInfLine)) m.group(1)!: m.group(2)!
    };
  }
}
