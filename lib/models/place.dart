/// Uniform scanned place (mirrors backend `Place`).
class Place {
  final String? id;
  final String provider;
  final String? providerId;
  final String? name;
  final List<String> categories;
  final String? address;
  final String? city;
  final String? country;
  final String? postcode;
  final double? lat;
  final double? lon;
  final String? phone;
  final String? website;
  final String? email;
  final String? openingHours;
  final double? rating;
  final int? reviewsCount;
  final String? url;
  final bool complete;
  final List<String> missingFields;
  final String? duplicateOf;

  const Place({
    this.id,
    this.provider = '',
    this.providerId,
    this.name,
    this.categories = const <String>[],
    this.address,
    this.city,
    this.country,
    this.postcode,
    this.lat,
    this.lon,
    this.phone,
    this.website,
    this.email,
    this.openingHours,
    this.rating,
    this.reviewsCount,
    this.url,
    this.complete = true,
    this.missingFields = const <String>[],
    this.duplicateOf,
  });

  factory Place.fromJson(Map<String, dynamic> j) {
    List<String> strList(dynamic v) =>
        (v is List ? v : const []).map((e) => e.toString()).toList();
    return Place(
      id: j['id'] as String?,
      provider: (j['provider'] as String?) ?? '',
      providerId: j['provider_id'] as String?,
      name: j['name'] as String?,
      categories: strList(j['categories']),
      address: j['address'] as String?,
      city: j['city'] as String?,
      country: j['country'] as String?,
      postcode: j['postcode'] as String?,
      lat: (j['lat'] as num?)?.toDouble(),
      lon: (j['lon'] as num?)?.toDouble(),
      phone: j['phone'] as String?,
      website: j['website'] as String?,
      email: j['email'] as String?,
      openingHours: j['opening_hours'] as String?,
      rating: (j['rating'] as num?)?.toDouble(),
      reviewsCount: (j['reviews_count'] as num?)?.toInt(),
      url: j['url'] as String?,
      complete: j['complete'] as bool? ?? true,
      missingFields: strList(j['missing_fields']),
      duplicateOf: j['duplicate_of'] as String?,
    );
  }
}
