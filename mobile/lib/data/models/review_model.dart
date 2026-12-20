import 'movie_model.dart';

class ReviewModel {
  const ReviewModel({
    required this.localId,
    this.serverId,
    required this.movieId,
    required this.userId,
    required this.authorName,
    required this.rating,
    this.title,
    this.body,
    this.isMine = false,
    this.syncStatus = 'synced',
    required this.updatedAt,
    this.movie,
  });

  final String localId;
  final int? serverId;
  final int movieId;
  final int userId;
  final String authorName;
  final double rating;
  final String? title;
  final String? body;
  final bool isMine;
  final String syncStatus;
  final String updatedAt;
  final MovieModel? movie;

  bool get isPendingSync => syncStatus != 'synced';
  String get formattedRating =>
      rating % 1 == 0 ? '${rating.toInt()}.0' : rating.toStringAsFixed(1);

  factory ReviewModel.fromJson(
    Map<String, dynamic> json, {
    int? currentUserId,
  }) {
    final serverId = (json['id'] as num?)?.toInt();
    final userId = (json['user_id'] as num?)?.toInt() ?? 0;
    final movieMap = json['movie'];
    return ReviewModel(
      localId: (json['local_id'] as String?) ?? 'srv-rev-$serverId',
      serverId: serverId,
      movieId: (json['movie_id'] as num).toInt(),
      userId: userId,
      authorName: json['author_name'] as String? ?? 'CineTrack Member',
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      title: json['title'] as String?,
      body: json['body'] as String?,
      isMine: currentUserId != null && userId == currentUserId,
      syncStatus: 'synced',
      updatedAt: (json['updated_at'] as String?) ??
          (json['created_at'] as String?) ??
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
        'user_id': userId,
        'author_name': authorName,
        'rating': rating,
        'title': title,
        'body': body,
        'is_mine': isMine ? 1 : 0,
        'sync_status': syncStatus,
        'updated_at': updatedAt,
        'is_deleted': isDeleted,
      };

  factory ReviewModel.fromSqfliteMap(
    Map<String, dynamic> map, {
    MovieModel? movie,
  }) {
    return ReviewModel(
      localId: map['local_id'] as String,
      serverId: (map['server_id'] as num?)?.toInt(),
      movieId: (map['movie_id'] as num).toInt(),
      userId: (map['user_id'] as num).toInt(),
      authorName: map['author_name'] as String? ?? 'CineTrack Member',
      rating: (map['rating'] as num).toDouble(),
      title: map['title'] as String?,
      body: map['body'] as String?,
      isMine: (map['is_mine'] as num? ?? 0) == 1,
      syncStatus: map['sync_status'] as String? ?? 'synced',
      updatedAt: map['updated_at'] as String? ??
          DateTime.now().toUtc().toIso8601String(),
      movie: movie,
    );
  }
}
