import 'movie_model.dart';

class MovieCollectionModel {
  const MovieCollectionModel({
    required this.localId,
    this.serverId,
    required this.name,
    this.description,
    this.moviesCount = 0,
    this.movieIds = const [],
    this.previewPosters = const [],
    this.movies = const [],
    this.syncStatus = 'synced',
    required this.updatedAt,
  });

  final String localId;
  final int? serverId;
  final String name;
  final String? description;
  final int moviesCount;
  final List<int> movieIds;
  final List<String> previewPosters;
  final List<MovieModel> movies;
  final String syncStatus;
  final String updatedAt;

  bool get isPendingSync => syncStatus != 'synced';

  factory MovieCollectionModel.fromJson(Map<String, dynamic> json) {
    final serverId = (json['id'] as num?)?.toInt();
    final moviesList = (json['movies'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(MovieModel.fromJson)
        .toList();
    final idsList = (json['movie_ids'] as List? ?? [])
        .map((e) => (e as num).toInt())
        .toList();
    final postersList = (json['preview_posters'] as List? ?? [])
        .map((e) => e.toString())
        .toList();

    return MovieCollectionModel(
      localId: (json['local_id'] as String?) ?? 'srv-col-$serverId',
      serverId: serverId,
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      moviesCount: (json['movies_count'] as num?)?.toInt() ??
          (moviesList.isNotEmpty ? moviesList.length : idsList.length),
      movieIds: idsList.isNotEmpty
          ? idsList
          : moviesList.map((m) => m.id).toList(),
      previewPosters: postersList.isNotEmpty
          ? postersList
          : moviesList
              .map((m) => m.posterUrl)
              .whereType<String>()
              .take(4)
              .toList(),
      movies: moviesList,
      syncStatus: 'synced',
      updatedAt: (json['updated_at'] as String?) ??
          DateTime.now().toUtc().toIso8601String(),
    );
  }

  Map<String, dynamic> toSqfliteMap({int isDeleted = 0}) => {
        'local_id': localId,
        'server_id': serverId,
        'name': name,
        'description': description,
        'sync_status': syncStatus,
        'updated_at': updatedAt,
        'is_deleted': isDeleted,
      };
}
