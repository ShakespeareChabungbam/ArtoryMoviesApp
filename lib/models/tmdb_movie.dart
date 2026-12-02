class TmdbMovie {
  final int id;
  final String title;
  final String? posterPath;
  final String? backdropPath;
  final double voteAverage;
  final String overview;
  final bool isTvShow;

  TmdbMovie({
    required this.id,
    required this.title,
    this.posterPath,
    this.backdropPath,
    required this.voteAverage,
    required this.overview,
    this.isTvShow = false,
  });

  factory TmdbMovie.fromJson(Map<String, dynamic> json) {
    if (json['id'] is! int || (json['id'] as int) <= 0) {
      throw const FormatException('A title must have a valid TMDB ID');
    }
    bool isTv = false;
    if (json['media_type'] == 'tv') {
      isTv = true;
    } else if (json['media_type'] == 'movie') {
      isTv = false;
    } else {
      isTv = json.containsKey('first_air_date') ||
          (json['title'] == null && json['name'] != null);
    }

    return TmdbMovie(
      id: json['id'] as int,
      title: json['title'] ?? json['name'] ?? 'Unknown',
      posterPath: json['poster_path'],
      backdropPath: json['backdrop_path'],
      voteAverage: (json['vote_average'] as num?)?.toDouble() ?? 0.0,
      overview: json['overview'] ?? '',
      isTvShow: isTv,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'poster_path': posterPath,
        'backdrop_path': backdropPath,
        'vote_average': voteAverage,
        'overview': overview,
        'media_type': isTvShow ? 'tv' : 'movie',
      };

  String get posterUrl => posterPath?.isNotEmpty == true
      ? 'https://image.tmdb.org/t/p/w500$posterPath'
      : '';

  String get backdropUrl => backdropPath?.isNotEmpty == true
      ? 'https://image.tmdb.org/t/p/w1280$backdropPath'
      : posterUrl;
}
