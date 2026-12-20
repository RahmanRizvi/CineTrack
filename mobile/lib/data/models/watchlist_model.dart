import 'movie_model.dart';

class WatchlistItemModel {
  const WatchlistItemModel({
    required this.localId,
    this.serverId,
    required this.movieId,
    required this.status,
    this.priority = 'medium',
    this.isFavorite = false,
    this.personalNote,
    this.watchedAt,
    this.syncStatus = 'synced',
    required this.updatedAt,
    this.movie,
  });

  final String localId;
  final int? serverId;
  final int movieId;
  final String status; // want_to_watch, watching, watched
  final String priority; // low, medium, high
  final bool isFavorite;
  final String? personalNote;
  final String? watchedAt;
  final String syncStatus; // synced, pending_create, pending_update, pending_delete
  final String updatedAt;
  final MovieModel? movie;

  bool get isPendingSync => syncStatus != 'synced';

  String get statusLabel {
    switch (status) {
      case 'watched':
        return 'Watched';
      case 'watching':
        return 'Watching';
      default:
        return 'Want to Watch';
    }
  }

  factory WatchlistItemModel.fromJson(Map<String, dynamic> json) {
    final serverId = (json['id'] as num?)?.toInt();
    final movieMap = json['movie'];
    return WatchlistItemModel(
      localId: (json['local_id'] as String?) ?? 'srv-wl-$serverId',
      serverId: serverId,
      movieId: (json['movie_id'] as num).toInt(),
      status: json['status'] as String? ?? 'want_to_watch',
      priority: json['priority'] as String? ?? 'medium',
      isFavorite: json['is_favorite'] == true || json['is_favorite'] == 1,
      personalNote: json['personal_note'] as String?,
      watchedAt: json['watched_at'] as String?,
      syncStatus: 'synced',
      updatedAt: (json['updated_at'] as String?) ??
          DateTime.now().toUtc().toIso8601String(),
      movie: movieMap is Map<String, dynamic>
          ? MovieModel.fromJson(movieMap)
          : null,
    );
  }

  Map<String, dynamic> toSqfliteMap({int isDeleted = 0}) => {
        'local_id': localId,
        'server_id': serverId,
        'movie_id': movieId,
        'status': status,
        'priority': priority,
        'is_favorite': isFavorite ? 1 : 0,
        'personal_note': personalNote,
        'watched_at': watchedAt,
        'sync_status': syncStatus,
        'updated_at': updatedAt,
        'is_deleted': isDeleted,
      };

  factory WatchlistItemModel.fromSqfliteMap(
    Map<String, dynamic> map, {
    MovieModel? movie,
  }) {
    return WatchlistItemModel(
      localId: map['local_id'] as String,
      serverId: (map['server_id'] as num?)?.toInt(),
      movieId: (map['movie_id'] as num).toInt(),
      status: map['status'] as String? ?? 'want_to_watch',
      priority: map['priority'] as String? ?? 'medium',
      isFavorite: (map['is_favorite'] as num? ?? 0) == 1,
      personalNote: map['personal_note'] as String?,
      watchedAt: map['watched_at'] as String?,
      syncStatus: map['sync_status'] as String? ?? 'synced',
      updatedAt: map['updated_at'] as String? ??
          DateTime.now().toUtc().toIso8601String(),
      movie: movie,
    );
  }

  WatchlistItemModel copyWith({
    String? localId,
    int? serverId,
    int? movieId,
    String? status,
    String? priority,
    bool? isFavorite,
    String? personalNote,
    String? watchedAt,
    String? syncStatus,
    String? updatedAt,
    MovieModel? movie,
  }) {
    return WatchlistItemModel(
      localId: localId ?? this.localId,
      serverId: serverId ?? this.serverId,
      movieId: movieId ?? this.movieId,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      isFavorite: isFavorite ?? this.isFavorite,
      personalNote: personalNote ?? this.personalNote,
      watchedAt: watchedAt ?? this.watchedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      updatedAt: updatedAt ?? this.updatedAt,
      movie: movie ?? this.movie,
    );
  }
}
