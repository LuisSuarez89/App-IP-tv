import 'package:flutter/material.dart';

import '../models/iptv_models.dart';
import '../services/config_service.dart';
import '../services/iptv_service.dart';
import '../storage/favorites_storage.dart';
import 'player_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _configService = ConfigService();
  final _iptvService = IptvService();
  final _favoritesStorage = FavoritesStorage();

  bool _loading = true;
  String? _error;

  List<IptvSource> _sources = const [];
  String? _selectedSourceId;

  List<IptvChannel> _channels = const [];
  Set<String> _favoriteIds = {};
  Set<String> _hiddenCategories = {};
  Set<String> _hiddenSubcategories = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final config = await _configService.loadConfig();
      final favorites = await _favoritesStorage.loadFavorites();
      final enabledSources = config.sources.where((s) => s.enabled).toList();
      if (enabledSources.isEmpty) {
        throw Exception('No hay fuentes habilitadas en el archivo de configuración.');
      }
      _selectedSourceId ??= enabledSources.first.id;
      final selected =
          enabledSources.firstWhere((s) => s.id == _selectedSourceId, orElse: () => enabledSources.first);
      final channels = await _iptvService.fetchChannels(selected.url);

      if (!mounted) {
        return;
      }

      setState(() {
        _sources = enabledSources;
        _selectedSourceId = selected.id;
        _channels = channels;
        _favoriteIds = favorites;
        _hiddenCategories = {...config.hiddenCategories};
        _hiddenSubcategories = {...config.hiddenSubcategories};
        _loading = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _changeSource(String sourceId) async {
    setState(() {
      _selectedSourceId = sourceId;
    });
    await _load();
  }

  Future<void> _toggleFavorite(IptvChannel channel) async {
    final updated = {..._favoriteIds};
    if (updated.contains(channel.id)) {
      updated.remove(channel.id);
    } else {
      updated.add(channel.id);
    }
    await _favoritesStorage.saveFavorites(updated);
    setState(() => _favoriteIds = updated);
  }

  void _toggleCategoryVisibility(String category) {
    setState(() {
      if (_hiddenCategories.contains(category)) {
        _hiddenCategories.remove(category);
      } else {
        _hiddenCategories.add(category);
      }
    });
  }

  void _toggleSubcategoryVisibility(String subcategory) {
    setState(() {
      if (_hiddenSubcategories.contains(subcategory)) {
        _hiddenSubcategories.remove(subcategory);
      } else {
        _hiddenSubcategories.add(subcategory);
      }
    });
  }

  List<IptvChannel> get _visibleChannels => _channels.where((channel) {
        return !_hiddenCategories.contains(channel.category) &&
            !_hiddenSubcategories.contains(channel.subcategory);
      }).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cliente IPTV'),
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
            tooltip: 'Recargar',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(_error!, textAlign: TextAlign.center),
                ))
              : _buildContent(),
    );
  }

  Widget _buildContent() {
    final categories = _channels.map((c) => c.category).toSet().toList()..sort();
    final subcategories = _channels.map((c) => c.subcategory).toSet().toList()
      ..sort();

    final grouped = <String, Map<String, List<IptvChannel>>>{};
    for (final channel in _visibleChannels) {
      grouped.putIfAbsent(channel.category, () => {});
      grouped[channel.category]!.putIfAbsent(channel.subcategory, () => []);
      grouped[channel.category]![channel.subcategory]!.add(channel);
    }

    final favoriteChannels = _visibleChannels
        .where((channel) => _favoriteIds.contains(channel.id))
        .toList();

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        DropdownButtonFormField<String>(
          value: _selectedSourceId,
          decoration: const InputDecoration(labelText: 'Fuente IPTV'),
          items: _sources
              .map((source) => DropdownMenuItem(
                    value: source.id,
                    child: Text(source.name),
                  ))
              .toList(),
          onChanged: (value) {
            if (value != null) {
              _changeSource(value);
            }
          },
        ),
        const SizedBox(height: 16),
        Text('Categorías (${categories.length})',
            style: Theme.of(context).textTheme.titleMedium),
        Wrap(
          spacing: 8,
          children: categories
              .map(
                (category) => FilterChip(
                  selected: !_hiddenCategories.contains(category),
                  label: Text(category),
                  onSelected: (_) => _toggleCategoryVisibility(category),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 12),
        Text('Subcategorías (${subcategories.length})',
            style: Theme.of(context).textTheme.titleMedium),
        Wrap(
          spacing: 8,
          children: subcategories
              .map(
                (subcategory) => FilterChip(
                  selected: !_hiddenSubcategories.contains(subcategory),
                  label: Text(subcategory),
                  onSelected: (_) => _toggleSubcategoryVisibility(subcategory),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 16),
        if (favoriteChannels.isNotEmpty) ...[
          Text('Favoritos', style: Theme.of(context).textTheme.titleLarge),
          ...favoriteChannels.map((channel) => _ChannelTile(
                channel: channel,
                isFavorite: true,
                onFavoriteToggle: () => _toggleFavorite(channel),
              )),
          const Divider(height: 28),
        ],
        for (final categoryEntry in grouped.entries) ...[
          Text(categoryEntry.key, style: Theme.of(context).textTheme.titleLarge),
          for (final subEntry in categoryEntry.value.entries) ...[
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: Text(
                '• ${subEntry.key}',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            ...subEntry.value.map(
              (channel) => _ChannelTile(
                channel: channel,
                isFavorite: _favoriteIds.contains(channel.id),
                onFavoriteToggle: () => _toggleFavorite(channel),
              ),
            ),
          ],
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _ChannelTile extends StatelessWidget {
  const _ChannelTile({
    required this.channel,
    required this.isFavorite,
    required this.onFavoriteToggle,
  });

  final IptvChannel channel;
  final bool isFavorite;
  final VoidCallback onFavoriteToggle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: channel.logoUrl?.isNotEmpty == true
            ? ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.network(
                  channel.logoUrl!,
                  width: 48,
                  height: 48,
                  errorBuilder: (_, __, ___) => const Icon(Icons.tv),
                ),
              )
            : const Icon(Icons.tv),
        title: Text(channel.name),
        subtitle: Text(channel.streamUrl),
        trailing: IconButton(
          onPressed: onFavoriteToggle,
          icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border),
        ),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => PlayerPage(channel: channel),
            ),
          );
        },
      ),
    );
  }
}
