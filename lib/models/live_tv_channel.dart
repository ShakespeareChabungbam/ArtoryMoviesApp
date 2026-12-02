class LiveTvStream {
  final String url;
  final String? quality;
  final Map<String, String> headers;
  final List<String> labels;

  const LiveTvStream({
    required this.url,
    this.quality,
    this.headers = const {},
    this.labels = const [],
  });

  factory LiveTvStream.fromJson(Map<String, dynamic> json) => LiveTvStream(
        url: json['url'] as String,
        quality: json['quality'] as String?,
        headers: {
          ...?((json['headers'] as Map?)?.cast<String, String>()),
          if (json['referrer'] case final String referrer
              when referrer.isNotEmpty)
            'Referer': referrer,
          if (json['user_agent'] case final String userAgent
              when userAgent.isNotEmpty)
            'User-Agent': userAgent,
        },
        labels: (json['labels'] as List? ?? []).cast<String>(),
      );

  bool get browserCompatible =>
      Uri.parse(url).scheme == 'https' && headers.isEmpty;

  String get description => [quality ?? 'Auto', ...labels].join(' · ');

  Map<String, dynamic> toJson() => {
        'url': url,
        if (quality != null) 'quality': quality,
        if (headers.isNotEmpty) 'headers': headers,
        if (labels.isNotEmpty) 'labels': labels,
      };
}

class LiveTvChannel {
  final String id;
  final String name;
  final List<String> alternativeNames;
  final String country;
  final List<String> categories;
  final String? logoUrl;
  final String? website;
  final List<LiveTvStream> streams;

  const LiveTvChannel({
    required this.id,
    required this.name,
    required this.country,
    this.alternativeNames = const [],
    this.categories = const [],
    this.logoUrl,
    this.website,
    this.streams = const [],
  });

  factory LiveTvChannel.fromJson(Map<String, dynamic> json) => LiveTvChannel(
        id: json['id'] as String,
        name: json['name'] as String,
        country: json['country'] as String,
        alternativeNames: (json['alt_names'] as List? ?? []).cast<String>(),
        categories: (json['categories'] as List? ?? []).cast<String>(),
        logoUrl: json['logo'] as String?,
        website: json['website'] as String?,
        streams: (json['streams'] as List? ?? [])
            .map((item) =>
                LiveTvStream.fromJson((item as Map).cast<String, dynamic>()))
            .toList(),
      );

  bool get hasStreams => streams.isNotEmpty;

  bool matches(String query) {
    final words = query.toLowerCase().trim().split(RegExp(r'\s+'));
    final text = '$name ${alternativeNames.join(' ')}'.toLowerCase();
    return words.every(text.contains);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'country': country,
        if (alternativeNames.isNotEmpty) 'alt_names': alternativeNames,
        if (categories.isNotEmpty) 'categories': categories,
        if (logoUrl != null) 'logo': logoUrl,
        if (website != null) 'website': website,
        if (streams.isNotEmpty)
          'streams': streams.map((stream) => stream.toJson()).toList(),
      };
}

class LiveTvCatalog {
  final List<LiveTvChannel> channels;
  final Map<String, String> countries;
  final Map<String, String> categories;
  final DateTime updatedAt;
  final bool isStale;

  const LiveTvCatalog({
    required this.channels,
    required this.countries,
    required this.categories,
    required this.updatedAt,
    this.isStale = false,
  });

  factory LiveTvCatalog.fromJson(Map<String, dynamic> json) => LiveTvCatalog(
        channels: (json['channels'] as List)
            .map((item) =>
                LiveTvChannel.fromJson((item as Map).cast<String, dynamic>()))
            .toList(),
        countries: (json['countries'] as Map).cast<String, String>(),
        categories: (json['categories'] as Map).cast<String, String>(),
        updatedAt: DateTime.parse(json['updated_at'] as String),
      );

  LiveTvCatalog asStale() => LiveTvCatalog(
        channels: channels,
        countries: countries,
        categories: categories,
        updatedAt: updatedAt,
        isStale: true,
      );

  List<LiveTvChannel> filter({
    String query = '',
    String? country,
    String? category,
    bool streamsOnly = true,
    Set<String>? favorites,
    bool browserOnly = false,
  }) =>
      channels.where((channel) {
        return (!streamsOnly ||
                channel.streams.any(
                    (stream) => !browserOnly || stream.browserCompatible)) &&
            (country == null || channel.country == country) &&
            (category == null || channel.categories.contains(category)) &&
            (favorites == null || favorites.contains(channel.id)) &&
            channel.matches(query);
      }).toList();

  Map<String, dynamic> toJson() => {
        'channels': channels.map((channel) => channel.toJson()).toList(),
        'countries': countries,
        'categories': categories,
        'updated_at': updatedAt.toIso8601String(),
      };
}
