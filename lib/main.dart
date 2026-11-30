import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'models/place.dart';
import 'services/scan_service.dart';

void main() {
  runApp(const MapsScraperApp());
}

class MapsScraperApp extends StatelessWidget {
  const MapsScraperApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Maps Scraper',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.teal),
      home: const MapScanScreen(),
    );
  }
}

/// Internet-only live map + scanning screen.
class MapScanScreen extends StatefulWidget {
  const MapScanScreen({super.key});

  @override
  State<MapScanScreen> createState() => _MapScanScreenState();
}

class _MapScanScreenState extends State<MapScanScreen> {
  final ScanService _service;
  final MapController _map = MapController();
  final TextEditingController _query = TextEditingController();
  final List<Place> _places = <Place>[];
  final Set<String> _ids = <String>{};

  bool _osm = true;
  bool _overture = true;
  bool _google = false;
  bool _scanning = false;
  String _status = 'جاهز. الاتصال بالإنترنت مطلوب. / Ready. Internet required.';
  int _scanned = 0, _unique = 0, _matching = 0, _requests = 0;
  String? _verification;

  _MapScanScreenState() : _service = ScanService(baseUrl: const String.fromEnvironment('API_BASE', defaultValue: 'http://127.0.0.1:8000'));

  @override
  void dispose() {
    _query.dispose();
    _service.dispose();
    super.dispose();
  }

  Future<void> _startScan() async {
    final providers = <String>[
      if (_osm) 'osm',
      if (_overture) 'overture',
      if (_google) 'google',
    ];
    if (providers.isEmpty) {
      _setStatus('اختر مصدراً / pick a provider');
      return;
    }
    setState(() {
      _scanning = true;
      _places.clear();
      _ids.clear();
      _scanned = _unique = _matching = _requests = 0;
      _verification = null;
      _status = 'بدء المسح… / starting';
    });

    // scan current visible bounds for completeness
    final bounds = _map.camera.visibleBounds;
    await _service.scan(
      query: _query.text.trim(),
      providers: providers,
      bbox: <String, double>{
        'min_lon': bounds.west,
        'min_lat': bounds.south,
        'max_lon': bounds.east,
        'max_lat': bounds.north,
      },
      onEvent: _onEvent,
    );
  }

  void _onEvent(Map<String, dynamic> ev) {
    switch (ev['type']) {
      case 'start':
        _setStatus('بدء… / starting');
      case 'online':
        _setStatus('متصل… / online');
      case 'tiles':
        _setStatus('تقسيم: ${ev['count']} خلية / tiles');
      case 'found':
        final p = Place.fromJson(ev['place'] as Map<String, dynamic>);
        setState(() {
          _scanned++;
          if (p.id != null && _ids.add(p.id!)) _unique++;
          _places.add(p);
        });
      case 'merge':
        _setStatus('دمج… / merging');
      case 'done':
        final v = ev['verification'] as Map<String, dynamic>? ?? <String, dynamic>{};
        setState(() {
          _matching = (ev['matching'] as num?)?.toInt() ?? 0;
          _unique = (ev['unique'] as num?)?.toInt() ?? _unique;
          _scanned = (ev['scanned'] as num?)?.toInt() ?? _scanned;
          _requests = (v['requests_made'] as num?)?.toInt() ?? _requests;
          _scanning = false;
          _status = (v['complete'] == true) ? 'اكتمل ✓ / complete' : 'انتهى مع ملاحظات / done (see verification)';
          _verification = _pretty(v);
        });
      case 'fatal':
        setState(() { _scanning = false; _status = 'خطأ: ${ev['message']}'; });
      case 'error':
        // non-fatal provider error; keep going
        break;
    }
  }

  void _setStatus(String s) => setState(() => _status = s);

  String _pretty(Map<String, dynamic> v) {
    const keys = ['scan_complete', 'complete', 'total_scanned', 'total_unique', 'total_matching', 'count_shortfall', 'duplicates_flagged', 'provider_errors', 'unmet_requirements'];
    final b = StringBuffer();
    for (final k in keys) { b.writeln('$k: ${v[k]}'); }
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('🗺️ مسح الخرائط الحيّ / Maps Scanner')),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              children: <Widget>[
                TextField(
                  controller: _query,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: 'مثال: مطاعم / restaurants',
                    labelText: 'البحث / Query',
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: <Widget>[
                    FilterChip(label: const Text('OpenStreetMap'), selected: _osm, onSelected: (v) => setState(() => _osm = v)),
                    FilterChip(label: const Text('Overture'), selected: _overture, onSelected: (v) => setState(() => _overture = v)),
                    FilterChip(label: const Text('Google scraping'), selected: _google, onSelected: (v) => setState(() => _google = v)),
                  ],
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _scanning ? null : _startScan,
                  icon: const Icon(Icons.search),
                  label: Text(_scanning ? 'جارٍ المسح…' : 'ابدأ المسح / Start scan'),
                ),
              ],
            ),
          ),
          // stats + status
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Wrap(
              spacing: 12,
              children: <Widget>[
                Text('مطابقة $_matching'),
                Text('فريدة $_unique'),
                Text('الكل $_scanned'),
                Text('طلبات $_requests'),
                Text(_status),
              ],
            ),
          ),
          Expanded(
            child: FlutterMap(
              mapController: _map,
              options: const MapOptions(
                // ONLY OpenStreetMap; internet-only; no offline packages.
                initialCenter: LatLng(24.7136, 46.6753),
                initialZoom: 11,
              ),
              children: <Widget>[
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'maps_scraper_app',
                ),
                MarkerLayer(
                  markers: _places.where((p) => p.lat != null && p.lon != null).map((p) => Marker(
                        point: LatLng(p.lat!, p.lon!),
                        width: 36, height: 36,
                        child: Tooltip(message: p.name ?? '', child: const Icon(Icons.location_on, color: Colors.red)),
                      )).toList(),
                ),
              ],
            ),
          ),
          if (_verification != null)
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxHeight: 140),
              padding: const EdgeInsets.all(8),
              color: Colors.black12,
              child: SingleChildScrollView(child: Text(_verification!, style: const TextStyle(fontFamily: 'monospace', fontSize: 11))),
            ),
        ],
      ),
    );
  }
}
