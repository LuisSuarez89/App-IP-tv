import 'package:flutter/material.dart';

import '../models/iptv_models.dart';
import '../services/config_service.dart';
import '../services/iptv_service.dart';
import '../storage/favorites_storage.dart';
import 'widgets/category_selector.dart';
import 'widgets/channel_card.dart';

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

  Set<String> _configHiddenCategories = {};
  Set<String> _configHiddenSubcategories = {};

  String _selectedCategory = 'Favoritos';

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
        _configHiddenCategories = {...config.hiddenCategories};
        _configHiddenSubcategories = {...config.hiddenSubcategories};
        _loading = false;

        if (_selectedCategory != 'Favoritos') {
          final visibleCategories = _getAvailableCategories();
          if (!visibleCategories.contains(_selectedCategory)) {
            _selectedCategory = 'Favoritos';
          }
        }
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

  List<IptvChannel> get _visibleChannels {
    return _channels.where((channel) {
      if (_configHiddenCategories.contains(channel.category) ||
          _configHiddenSubcategories.contains(channel.subcategory)) {
        return false;
      }
      return true;
    }).toList();
  }

  List<String> _getAvailableCategories() {
    final categories = _visibleChannels.map((c) => c.category).toSet().toList()..sort();
    return ['Favoritos', ...categories];
  }

  List<IptvChannel> get _displayedChannels {
    if (_selectedCategory == 'Favoritos') {
      return _visibleChannels.where((c) => _favoriteIds.contains(c.id)).toList();
    }
    return _visibleChannels.where((c) => c.category == _selectedCategory).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cliente IPTV', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        elevation: 0,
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
              ? _buildErrorView()
              : _buildContentView(),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 60, color: Colors.redAccent),
            const SizedBox(height: 16),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContentView() {
    final categories = _getAvailableCategories();
    final displayedChannels = _displayedChannels;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: DropdownButtonFormField<String>(
            value: _selectedSourceId,
            decoration: InputDecoration(
              labelText: 'Fuente IPTV',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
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
        ),
        CategorySelector(
          categories: categories,
          selectedCategory: _selectedCategory,
          onCategorySelected: (category) {
            setState(() {
              _selectedCategory = category;
            });
          },
        ),
        const SizedBox(height: 12),
        Expanded(
          child: displayedChannels.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: displayedChannels.length,
                  itemBuilder: (context, index) {
                    final channel = displayedChannels[index];
                    return ChannelCard(
                      channel: channel,
                      isFavorite: _favoriteIds.contains(channel.id),
                      onFavoriteToggle: () => _toggleFavorite(channel),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    final isFavorites = _selectedCategory == 'Favoritos';
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isFavorites ? Icons.favorite_border : Icons.tv_off,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            isFavorites
                ? 'No tienes canales favoritos aún'
                : 'No hay canales en esta categoría',
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
