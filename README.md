# Cliente IPTV Flutter

Aplicación móvil en Flutter que consume listas M3U desde fuentes configurables en archivo JSON externo.

## Características

- Carga de fuentes IPTV desde `assets/config/iptv_sources.json`.
- Soporte inicial para `https://iptv-org.github.io/iptv/index.m3u`.
- Parseo de canales por categoría (`group-title`) y subcategoría (`tvg-country` o `tvg-language`).
- Reproducción de stream dentro de la app.
- Favoritos persistentes con `SharedPreferences`.
- Filtros para mostrar/ocultar categorías y subcategorías.
- Arquitectura preparada para agregar nuevas URL en el JSON sin tocar código.

## Configuración de nuevas fuentes

Edita `assets/config/iptv_sources.json`:

```json
{
  "sources": [
    {
      "id": "nueva_fuente",
      "name": "Mi IPTV",
      "url": "https://ejemplo.com/lista.m3u",
      "enabled": true,
      "description": "Fuente adicional"
    }
  ]
}
```

## Ejecutar

```bash
flutter pub get
flutter run
```
