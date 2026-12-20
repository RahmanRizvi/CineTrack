import 'review_model.dart';
import 'watchlist_model.dart';

class GenreModel {
  const GenreModel({
    required this.id,
    required this.name,
    required this.slug,
  });

  final int id;
  final String name;
  final String slug;

  factory GenreModel.fromJson(Map<String, dynamic> json) => GenreModel(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String? ?? '',
        slug: json['slug'] as String? ?? '',
      );

  Map<String, dynamic> toSqfliteMap() => {
        'id': id,
        'name': name,
        'slug': slug,
      };
}

class MovieModel {
  const MovieModel({
    required this.id,
    required this.title,
    required this.slug,
    required this.synopsis,
    required this.releaseYear,
    required this.runtimeMinutes,
    required this.director,
    required this.castSummary,
    this.posterUrl,
    this.backdropUrl,
    this.averageRating = 0.0,
    this.reviewsCount = 0,
    this.genres = const [],
    this.updatedAt,
  });

  final int id;
  final String title;
  final String slug;
  final String synopsis;
  final int releaseYear;
  final int runtimeMinutes;
  final String director;
  final String castSummary;
  final String? posterUrl;
  final String? backdropUrl;
  final double averageRating;
  final int reviewsCount;
  final List<GenreModel> genres;
  final String? updatedAt;

  String get formattedRuntime {
    final h = runtimeMinutes ~/ 60;
    final m = runtimeMinutes % 60;
    if (h == 0) return '${m}m';
    return '${h}h ${m}m';
  }

  factory MovieModel.fromJson(Map<String, dynamic> json) {
    final genresList = (json['genres'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(GenreModel.fromJson)
        .toList();

    return MovieModel(
      id: (json['id'] as num).toInt(),
      title: json['title'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      synopsis: json['synopsis'] as String? ?? '',
      releaseYear: (json['release_year'] as num?)?.toInt() ?? 2024,
      runtimeMinutes: (json['runtime_minutes'] as num?)?.toInt() ?? 120,
      director: json['director'] as String? ?? '',
      castSummary: json['cast_summary'] as String? ?? '',
      posterUrl: json['poster_url'] as String?,
      backdropUrl: json['backdrop_url'] as String?,
      averageRating: (json['average_rating'] as num?)?.toDouble() ?? 0.0,
      reviewsCount: (json['reviews_count'] as num?)?.toInt() ?? 0,
      genres: genresList,
      updatedAt: json['updated_at'] as String?,
    );
  }

  Map<String, dynamic> toSqfliteMap() => {
        'id': id,
        'title': title,
        'slug': slug,
        'synopsis': synopsis,
        'release_year': releaseYear,
        'runtime_minutes': runtimeMinutes,
        'director': director,
        'cast_summary': castSummary,
        'poster_url': posterUrl,
        'backdrop_url': backdropUrl,
        'average_rating': averageRating,
        'reviews_count': reviewsCount,
        'updated_at': updatedAt,
      };

  factory MovieModel.fromSqfliteMap(
    Map<String, dynamic> map, {
    List<GenreModel> genres = const [],
  }) {
    return MovieModel(
      id: (map['id'] as num).toInt(),
      title: map['title'] as String? ?? '',
      slug: map['slug'] as String? ?? '',
      synopsis: map['synopsis'] as String? ?? '',
      releaseYear: (map['release_year'] as num?)?.toInt() ?? 2024,
      runtimeMinutes: (map['runtime_minutes'] as num?)?.toInt() ?? 120,
      director: map['director'] as String? ?? '',
      castSummary: map['cast_summary'] as String? ?? '',
      posterUrl: map['poster_url'] as String?,
      backdropUrl: map['backdrop_url'] as String?,
      averageRating: (map['average_rating'] as num?)?.toDouble() ?? 0.0,
      reviewsCount: (map['reviews_count'] as num?)?.toInt() ?? 0,
      genres: genres,
      updatedAt: map['updated_at'] as String?,
    );
  }
}

class MovieDetailModel {
  const MovieDetailModel({
    required this.movie,
    this.userWatchlist,
    this.userReview,
    this.recentReviews = const [],
    this.isFromCache = false,
  });

  final MovieModel movie;
  final WatchlistItemModel? userWatchlist;
  final ReviewModel? userReview;
  final List<ReviewModel> recentReviews;
  final bool isFromCache;

  MovieDetailModel copyWith({
    MovieModel? movie,
    WatchlistItemModel? userWatchlist,
    bool clearWatchlist = false,
    ReviewModel? userReview,
    bool clearReview = false,
    List<ReviewModel>? recentReviews,
    bool? isFromCache,
  }) {
    return MovieDetailModel(
      movie: movie ?? this.movie,
      userWatchlist: clearWatchlist ? null : (userWatchlist ?? this.userWatchlist),
      userReview: clearReview ? null : (userReview ?? this.userReview),
      recentReviews: recentReviews ?? this.recentReviews,
      isFromCache: isFromCache ?? this.isFromCache,
    );
  }
}

class HomeFeedModel {
  const HomeFeedModel({
    required this.featured,
    required this.topRated,
    required this.recentlyAdded,
    required this.upNext,
    required this.genres,
    this.isFromCache = false,
  });

  final List<MovieModel> featured;
  final List<MovieModel> topRated;
  final List<MovieModel> recentlyAdded;
  final List<WatchlistItemModel> upNext;
  final List<GenreModel> genres;
  final bool isFromCache;
}

class PaginatedMovies {
  const PaginatedMovies({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.total,
    this.isFromCache = false,
  });

  final List<MovieModel> items;
  final int currentPage;
  final int lastPage;
  final int total;
  final bool isFromCache;

  bool get hasMore => currentPage < lastPage;
}
