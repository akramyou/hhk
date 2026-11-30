import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Talks to the internet-only Python backend (`python -m maps_scraper_app serve`).
///
/// POST /api/scan -> {scan_id, events}
/// GET  /api/scan/<id>/events -> Server-Sent Events stream
class ScanService {
  ScanService({required this.baseUrl, http.Client? client})
      : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  Future<void> scan({
    required String query,
    required List<String> providers,
    Map<String, double>? bbox,
    List<String> requiredFields = const <String>[],
    List<String> categories = const <String>[],
    double? minRating,
    int? maxResults,
    double cellSizeM = 1500,
    required void Function(Map<String, dynamic> event) onEvent,
  }) async {
    final start = await _client.post(
      Uri.parse('$baseUrl/api/scan'),
      headers: <String, String>{'Content-Type': 'application/json'},
      body: jsonEncode(<String, dynamic>{
        'query': query,
        'providers': providers,
        if (bbox != null) 'bbox': bbox,
        'required_fields': requiredFields,
        'categories': categories,
        if (minRating != null) 'min_rating': minRating,
        if (maxResults != null) 'max_results': maxResults,
        'cell_size_m': cellSizeM,
      }),
    );
    final d = jsonDecode(start.body) as Map<String, dynamic>;
    final scanId = d['scan_id'] as String;
    await _streamEvents(scanId, onEvent);
  }

  Future<void> _streamEvents(String scanId, void Function(Map<String, dynamic>) onEvent) async {
    final req = http.Request('GET', Uri.parse('$baseUrl/api/scan/$scanId/events'));
    final resp = await _client.send(req);
    await for (final line in resp.stream.transform(utf8.decoder).transform(const LineSplitter())) {
      if (!line.startsWith('data:')) continue; // skip comments/heartbeats
      final payload = line.substring(5).trim();
      if (payload.isEmpty) continue;
      try {
        onEvent(jsonDecode(payload) as Map<String, dynamic>);
      } catch (_) {/* ignore malformed line */}
    }
  }

  void dispose() => _client.close();
}
