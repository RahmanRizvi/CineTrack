import 'dart:convert';

class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.bio,
    this.preferredGenres = const [],
    this.updatedAt,
  });

  final int id;
  final String name;
  final String email;
  final String role;
  final String? bio;
  final List<int> preferredGenres;
  final String? updatedAt;

  bool get isAdmin => role == 'admin';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final rawGenres = json['preferred_genres'];
    final genres = rawGenres is List
        ? rawGenres.map((e) => int.tryParse(e.toString()) ?? 0).where((e) => e > 0).toList()
        : <int>[];

    return UserModel(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: json['role'] as String? ?? 'user',
      bio: json['bio'] as String?,
      preferredGenres: genres,
      updatedAt: json['updated_at'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role,
        'bio': bio,
        'preferred_genres': preferredGenres,
        'updated_at': updatedAt,
      };

  Map<String, dynamic> toSqfliteMap() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role,
        'bio': bio,
        'preferred_genres_json': jsonEncode(preferredGenres),
        'updated_at': updatedAt,
      };

  factory UserModel.fromSqfliteMap(Map<String, dynamic> map) {
    final raw = map['preferred_genres_json'] as String?;
    final decoded = raw != null && raw.isNotEmpty ? jsonDecode(raw) : [];
    return UserModel(
      id: (map['id'] as num).toInt(),
      name: map['name'] as String? ?? '',
      email: map['email'] as String? ?? '',
      role: map['role'] as String? ?? 'user',
      bio: map['bio'] as String?,
      preferredGenres: decoded is List
          ? decoded.map((e) => (e as num).toInt()).toList()
          : const [],
      updatedAt: map['updated_at'] as String?,
    );
  }
}

class GenreStat {
  const GenreStat({
    required this.genreId,
    required this.genre,
    required this.count,
  });

  final int genreId;
  final String genre;
  final int count;

  factory GenreStat.fromJson(Map<String, dynamic> json) => GenreStat(
        genreId: (json['genre_id'] as num?)?.toInt() ?? 0,
        genre: json['genre'] as String? ?? '',
        count: (json['count'] as num?)?.toInt() ?? 0,
      );
}

class MonthlyWatchStat {
  const MonthlyWatchStat({
    required this.month,
    required this.label,
    required this.count,
  });

  final String month;
  final String label;
  final int count;

  factory MonthlyWatchStat.fromJson(Map<String, dynamic> json) =>
      MonthlyWatchStat(
        month: json['month'] as String? ?? '',
        label: json['label'] as String? ?? '',
        count: (json['count'] as num?)?.toInt() ?? 0,
      );
}

class UserStatsModel {
  const UserStatsModel({
    required this.totalWatched,
    required this.totalWatchlist,
    required this.totalWatching,
    required this.totalFavorites,
    required this.totalRuntimeMinutes,
    required this.averageRatingGiven,
    required this.reviewsCount,
    required this.collectionsCount,
    required this.topGenres,
    required this.monthlyWatches,
    this.isOfflineComputed = false,
  });

  final int totalWatched;
  final int totalWatchlist;
  final int totalWatching;
  final int totalFavorites;
  final int totalRuntimeMinutes;
  final double averageRatingGiven;
  final int reviewsCount;
  final int collectionsCount;
  final List<GenreStat> topGenres;
  final List<MonthlyWatchStat> monthlyWatches;
  final bool isOfflineComputed;

  double get totalHours => totalRuntimeMinutes / 60.0;

  factory UserStatsModel.fromJson(Map<String, dynamic> json) {
    final genresList = (json['top_genres'] as List? ?? [])
        .map((e) => GenreStat.fromJson(e as Map<String, dynamic>))
        .toList();
    final monthlyList = (json['monthly_watches'] as List? ?? [])
        .map((e) => MonthlyWatchStat.fromJson(e as Map<String, dynamic>))
        .toList();

    return UserStatsModel(
      totalWatched: (json['total_watched'] as num?)?.toInt() ?? 0,
      totalWatchlist: (json['total_watchlist'] as num?)?.toInt() ?? 0,
      totalWatching: (json['total_watching'] as num?)?.toInt() ?? 0,
      totalFavorites: (json['total_favorites'] as num?)?.toInt() ?? 0,
      totalRuntimeMinutes: (json['total_runtime_minutes'] as num?)?.toInt() ?? 0,
      averageRatingGiven: (json['average_rating_given'] as num?)?.toDouble() ?? 0.0,
      reviewsCount: (json['reviews_count'] as num?)?.toInt() ?? 0,
      collectionsCount: (json['collections_count'] as num?)?.toInt() ?? 0,
      topGenres: genresList,
      monthlyWatches: monthlyList,
    );
  }
}
