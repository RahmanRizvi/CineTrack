import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../data/models/movie_model.dart';
import '../viewmodels/admin_viewmodel.dart';

class MovieEditorScreen extends ConsumerStatefulWidget {
  const MovieEditorScreen({
    super.key,
    this.existing,
    required this.genres,
  });

  final MovieModel? existing;
  final List<GenreModel> genres;

  @override
  ConsumerState<MovieEditorScreen> createState() => _MovieEditorScreenState();
}

class _MovieEditorScreenState extends ConsumerState<MovieEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _yearCtrl;
  late final TextEditingController _runtimeCtrl;
  late final TextEditingController _directorCtrl;
  late final TextEditingController _castCtrl;
  late final TextEditingController _posterCtrl;
  late final TextEditingController _synopsisCtrl;
  late final Set<int> _selectedGenres;
  bool _isSaving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final m = widget.existing;
    _titleCtrl = TextEditingController(text: m?.title ?? '');
    _yearCtrl = TextEditingController(text: (m?.releaseYear ?? 2026).toString());
    _runtimeCtrl =
        TextEditingController(text: (m?.runtimeMinutes ?? 120).toString());
    _directorCtrl = TextEditingController(text: m?.director ?? '');
    _castCtrl = TextEditingController(text: m?.castSummary ?? '');
    _posterCtrl = TextEditingController(text: m?.posterUrl ?? '');
    _synopsisCtrl = TextEditingController(text: m?.synopsis ?? '');
    _selectedGenres = <int>{
      ...?m?.genres.map((g) => g.id),
      if (m == null && widget.genres.isNotEmpty) widget.genres.first.id,
    };
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _yearCtrl.dispose();
    _runtimeCtrl.dispose();
    _directorCtrl.dispose();
    _castCtrl.dispose();
    _posterCtrl.dispose();
    _synopsisCtrl.dispose();
    super.dispose();
  }

  String _formatRuntime(String raw) {
    final mins = int.tryParse(raw.trim());
    if (mins == null || mins <= 0) return '—';
    final h = mins ~/ 60;
    final m = mins % 60;
    return h == 0 ? '${m}m' : '${h}h ${m}m';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedGenres.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one genre.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ref.read(adminViewModelProvider.notifier).saveMovie(
            movieId: widget.existing?.id,
            title: _titleCtrl.text,
            synopsis: _synopsisCtrl.text,
            releaseYear: int.parse(_yearCtrl.text.trim()),
            runtimeMinutes: int.parse(_runtimeCtrl.text.trim()),
            director: _directorCtrl.text,
            castSummary: _castCtrl.text,
            posterUrl: _posterCtrl.text,
            genreIds: _selectedGenres.toList(),
          );
      if (mounted) {
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditing
                  ? '"${_titleCtrl.text.trim()}" updated successfully'
                  : '"${_titleCtrl.text.trim()}" added to catalog',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedGenreNames = widget.genres
        .where((g) => _selectedGenres.contains(g.id))
        .map((g) => g.name)
        .toList();

    return Scaffold(
      appBar: CinemaAppBar(
        title: _isEditing ? 'Edit Movie' : 'Add New Movie',
        subtitle: _isEditing
            ? 'Updating catalog entry'
            : 'Publish a film to CineTrack',
        showBackButton: true,
        isCloseButton: true,
      ),
      body: Form(
        key: _formKey,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 32),
              children: [
                // Clean Flat Cinema Card Preview
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MoviePosterImage(
                          title: _titleCtrl.text.trim().isEmpty
                              ? 'Movie Poster'
                              : _titleCtrl.text.trim(),
                          imageUrl: _posterCtrl.text.trim().isEmpty
                              ? null
                              : _posterCtrl.text.trim(),
                          width: 86,
                          height: 129,
                          borderRadius: 10,
                        ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'LIVE PREVIEW',
                              style: TextStyle(
                                color: AppTheme.primarySeed.withValues(alpha: 0.9),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _titleCtrl.text.trim().isEmpty
                                  ? 'Untitled Movie'
                                  : _titleCtrl.text.trim(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${_yearCtrl.text.trim().isEmpty ? 'Year' : _yearCtrl.text.trim()} · ${_formatRuntime(_runtimeCtrl.text)}',
                              style: const TextStyle(
                                color: Color(0xFFB3BBD0),
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (_directorCtrl.text.trim().isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Dir. ${_directorCtrl.text.trim()}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF9EA7BD),
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            if (selectedGenreNames.isNotEmpty)
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: selectedGenreNames
                                    .take(4)
                                    .map(
                                      (name) => Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.10),
                                          borderRadius:
                                              BorderRadius.circular(99),
                                        ),
                                        child: Text(
                                          name,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                ),
                const SizedBox(height: 20),

                // Section 1: Basic Information
                _EditorSectionCard(
                  title: 'Basic Information',
                  icon: Icons.movie_creation_outlined,
                  children: [
                    _LabeledField(
                      label: 'Movie Title',
                      child: TextFormField(
                        controller: _titleCtrl,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          hintText: 'e.g. Inception',
                          prefixIcon: Icon(Icons.title_rounded, size: 20),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Please enter the movie title'
                            : null,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _LabeledField(
                            label: 'Release Year',
                            child: TextFormField(
                              controller: _yearCtrl,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                hintText: '2024',
                                prefixIcon: Icon(
                                  Icons.calendar_today_outlined,
                                  size: 18,
                                ),
                              ),
                              validator: (v) {
                                final y = int.tryParse(v?.trim() ?? '');
                                return (y == null || y < 1888 || y > 2100)
                                    ? 'Enter a valid year'
                                    : null;
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _LabeledField(
                            label: 'Runtime (minutes)',
                            helper: _formatRuntime(_runtimeCtrl.text),
                            child: TextFormField(
                              controller: _runtimeCtrl,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                hintText: '148',
                                prefixIcon: Icon(
                                  Icons.schedule_rounded,
                                  size: 19,
                                ),
                              ),
                              validator: (v) {
                                final r = int.tryParse(v?.trim() ?? '');
                                return (r == null || r < 1 || r > 999)
                                    ? '1–999 min'
                                    : null;
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Section 2: Cast & Crew
                _EditorSectionCard(
                  title: 'Cast & Crew',
                  icon: Icons.groups_outlined,
                  children: [
                    _LabeledField(
                      label: 'Director',
                      child: TextFormField(
                        controller: _directorCtrl,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          hintText: 'e.g. Christopher Nolan',
                          prefixIcon:
                              Icon(Icons.person_outline_rounded, size: 20),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Please enter the director'
                            : null,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _LabeledField(
                      label: 'Primary Cast',
                      helper: 'Separate names with commas',
                      child: TextFormField(
                        controller: _castCtrl,
                        maxLines: 2,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          hintText:
                              'e.g. Leonardo DiCaprio, Joseph Gordon-Levitt, Tom Hardy',
                          alignLabelWithHint: true,
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Please enter primary cast members'
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Section 3: Poster & Story
                _EditorSectionCard(
                  title: 'Poster & Synopsis',
                  icon: Icons.auto_stories_outlined,
                  children: [
                    _LabeledField(
                      label: 'Poster Image URL',
                      helper: 'Optional · updates preview above',
                      child: TextFormField(
                        controller: _posterCtrl,
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'https://example.com/poster.jpg',
                          prefixIcon:
                              const Icon(Icons.image_outlined, size: 20),
                          suffixIcon: _posterCtrl.text.isNotEmpty
                              ? IconButton(
                                  tooltip: 'Clear URL',
                                  icon: const Icon(Icons.close_rounded,
                                      size: 18),
                                  onPressed: () {
                                    _posterCtrl.clear();
                                    setState(() {});
                                  },
                                )
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _LabeledField(
                      label: 'Synopsis',
                      child: TextFormField(
                        controller: _synopsisCtrl,
                        maxLines: 5,
                        minLines: 4,
                        style: const TextStyle(height: 1.5),
                        decoration: const InputDecoration(
                          hintText:
                              'Write a compelling plot summary for viewers...',
                          alignLabelWithHint: true,
                        ),
                        validator: (v) => (v == null || v.trim().length < 10)
                            ? 'Please write at least 10 characters'
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Section 4: Genres
                _EditorSectionCard(
                  title: 'Genres',
                  icon: Icons.category_outlined,
                  trailing: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '${_selectedGenres.length} selected',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: widget.genres.map((g) {
                        final selected = _selectedGenres.contains(g.id);
                        return FilterChip(
                          label: Text(g.name),
                          selected: selected,
                          onSelected: (isSel) {
                            setState(() {
                              if (isSel) {
                                _selectedGenres.add(g.id);
                              } else if (_selectedGenres.length > 1) {
                                _selectedGenres.remove(g.id);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            border: Border(
              top: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
            ),
          ),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed:
                          _isSaving ? null : () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: _isSaving ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primarySeed,
                        foregroundColor: Colors.white,
                      ),
                      icon: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : Icon(
                              _isEditing
                                  ? Icons.check_rounded
                                  : Icons.add_rounded,
                            ),
                      label: Text(
                        _isSaving
                            ? 'Saving...'
                            : (_isEditing ? 'Save Changes' : 'Add Movie'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EditorSectionCard extends StatelessWidget {
  const _EditorSectionCard({
    required this.title,
    required this.icon,
    required this.children,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 19, color: const Color(0xFFFF8A8F)),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const Spacer(),
                ?trailing,
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.label,
    required this.child,
    this.helper,
  });

  final String label;
  final Widget child;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            if (helper != null)
              Text(
                helper!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 11.5,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}
