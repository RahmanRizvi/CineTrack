import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/movie_model.dart';
import '../network/connectivity_provider.dart';
import '../sync/sync_manager.dart';
import '../theme/app_theme.dart';

class MoviePosterImage extends StatelessWidget {
  const MoviePosterImage({
    super.key,
    required this.title,
    this.imageUrl,
    this.width,
    this.height,
    this.borderRadius = 14,
  });

  final String title;
  final String? imageUrl;
  final double? width;
  final double? height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final fallback = _PosterFallback(title: title);
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFF151926),
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        child: imageUrl != null && imageUrl!.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: imageUrl!,
                fit: BoxFit.cover,
                fadeInDuration: const Duration(milliseconds: 220),
                placeholder: (_, _) => const CinemaShimmerBox(),
                errorWidget: (_, _, _) => fallback,
              )
            : fallback,
      ),
    );
  }
}

class _PosterFallback extends StatelessWidget {
  const _PosterFallback({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/default_movie_poster.jpg',
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
    );
  }
}

class MoviePosterCard extends StatefulWidget {
  const MoviePosterCard({
    super.key,
    required this.movie,
    required this.onTap,
    this.width = 142,
    this.badgeText,
    this.rankNumber,
  });

  final MovieModel movie;
  final VoidCallback onTap;
  final double width;
  final String? badgeText;
  final int? rankNumber;

  @override
  State<MoviePosterCard> createState() => _MoviePosterCardState();
}

class _MoviePosterCardState extends State<MoviePosterCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final movie = widget.movie;

    final posterStack = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isHovered
              ? Colors.white.withValues(alpha: 0.65)
              : const Color(0xFF23232A),
          width: _isHovered ? 1.4 : 1.0,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedScale(
              scale: _isHovered ? 1.04 : 1.0,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: MoviePosterImage(
                title: movie.title,
                imageUrl: movie.posterUrl,
                borderRadius: 0,
              ),
            ),
            // Subtle bottom vignette + hover sheen strictly inside poster
            AnimatedOpacity(
              opacity: _isHovered ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 180),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: 0.06),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.45),
                    ],
                  ),
                ),
              ),
            ),
            // Top-Right Glass Rating Pill
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xCC080A10),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: AppTheme.goldAccent,
                      size: 13,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      movie.averageRating > 0
                          ? movie.averageRating.toStringAsFixed(1)
                          : 'NR',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Optional Top-Left Rank Badge (#1, #2...)
            if (widget.rankNumber != null)
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primarySeed,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    '#${widget.rankNumber}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            // Optional Bottom-Left Status / Priority Badge
            if (widget.badgeText != null)
              Positioned(
                bottom: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xD9E50914),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    widget.badgeText!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: SizedBox(
        width: widget.width,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final hasBoundedHeight = constraints.maxHeight.isFinite;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize:
                    hasBoundedHeight ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  if (hasBoundedHeight)
                    Expanded(child: posterStack)
                  else
                    AspectRatio(aspectRatio: 2 / 3, child: posterStack),
                  const SizedBox(height: 8),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 160),
                    style: (theme.textTheme.bodyMedium ?? const TextStyle())
                        .copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.1,
                      color: _isHovered
                          ? Colors.white
                          : theme.colorScheme.onSurface,
                    ),
                    child: Text(
                      movie.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${movie.releaseYear} · ${movie.formattedRuntime}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class CinemaAppBarAction extends StatelessWidget {
  const CinemaAppBarAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.badgeCount = 0,
    this.isActive = false,
    this.iconColor,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final int badgeCount;
  final bool isActive;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isActive
        ? (isDark ? Colors.white : const Color(0xFF09090B))
        : (isDark ? const Color(0xFF18181D) : const Color(0xFFF4F4F5));
    final border = isActive
        ? Colors.transparent
        : (isDark ? const Color(0xFF27272E) : const Color(0xFFE4E4E7));
    final fg = iconColor ??
        (isActive
            ? (isDark ? const Color(0xFF09090B) : Colors.white)
            : (isDark ? Colors.white : const Color(0xFF09090B)));

    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(99),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: bg,
              border: Border.all(color: border),
            ),
            alignment: Alignment.center,
            child: Badge(
              isLabelVisible: badgeCount > 0,
              label: Text('$badgeCount'),
              backgroundColor: AppTheme.primarySeed,
              child: Icon(icon, size: 19, color: fg),
            ),
          ),
        ),
      ),
    );
  }
}

class CinemaAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CinemaAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.leadingIcon,
    this.showAppLogo = false,
    this.showBackButton = false,
    this.isCloseButton = false,
    this.onLeadingPressed,
    this.actions = const [],
    this.bottom,
    this.brandTitle = false,
  });

  final String title;
  final String? subtitle;
  final IconData? leadingIcon;
  final bool showAppLogo;
  final bool showBackButton;
  final bool isCloseButton;
  final VoidCallback? onLeadingPressed;
  final List<Widget> actions;
  final PreferredSizeWidget? bottom;
  final bool brandTitle;

  @override
  Size get preferredSize => Size.fromHeight(
        64 + (bottom?.preferredSize.height ?? 0),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCanvas : theme.scaffoldBackgroundColor,
        border: Border(
          bottom: BorderSide(
            color: isDark ? AppTheme.darkBorder : const Color(0xFFE4E4E7),
          ),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 62,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    if (showBackButton) ...[
                      CinemaAppBarAction(
                        icon: isCloseButton
                            ? Icons.close_rounded
                            : Icons.arrow_back_rounded,
                        tooltip: isCloseButton ? 'Close' : 'Back',
                        onTap: onLeadingPressed ??
                            () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(width: 12),
                    ] else if (showAppLogo) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Colors.black,
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(
                              color: isDark
                                  ? const Color(0xFF27272E)
                                  : const Color(0xFFD4D4D8),
                            ),
                          ),
                          child: Image.asset(
                            'assets/images/app_logo.png',
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: brandTitle
                                ? TextStyle(
                                    color: isDark
                                        ? Colors.white
                                        : const Color(0xFF09090B),
                                    fontSize: 19,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 2.2,
                                  )
                                : theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 19,
                                    letterSpacing: -0.35,
                                  ),
                          ),
                          if (subtitle != null && subtitle!.isNotEmpty) ...[
                            const SizedBox(height: 1),
                            Text(
                              subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (actions.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      ...actions
                          .expand((w) => [const SizedBox(width: 8), w])
                          .skip(1),
                    ],
                  ],
                ),
              ),
            ),
            ?bottom,
          ],
        ),
      ),
    );
  }
}

class CinemaSectionHeader extends StatelessWidget {
  const CinemaSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 12, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.onSurfaceVariant,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionLabel!,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(Icons.chevron_right_rounded, size: 18),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class CinemaShimmerBox extends StatefulWidget {
  const CinemaShimmerBox({
    super.key,
    this.width,
    this.height,
    this.borderRadius = 12,
  });

  final double? width;
  final double? height;
  final double borderRadius;

  @override
  State<CinemaShimmerBox> createState() => _CinemaShimmerBoxState();
}

class _CinemaShimmerBoxState extends State<CinemaShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) {
        final color = Color.lerp(
          const Color(0xFF151926),
          const Color(0xFF23293E),
          _ctrl.value,
        );
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
        );
      },
    );
  }
}

class HomeFeedSkeleton extends StatelessWidget {
  const HomeFeedSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const CinemaShimmerBox(height: 320, borderRadius: 22),
        const SizedBox(height: 20),
        Row(
          children: List.generate(
            4,
            (_) => const Padding(
              padding: EdgeInsets.only(right: 8),
              child: CinemaShimmerBox(width: 78, height: 34, borderRadius: 99),
            ),
          ),
        ),
        const SizedBox(height: 24),
        const CinemaShimmerBox(width: 160, height: 20, borderRadius: 6),
        const SizedBox(height: 14),
        SizedBox(
          height: 230,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 4,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, _) => const CinemaShimmerBox(
              width: 140,
              height: 210,
              borderRadius: 14,
            ),
          ),
        ),
      ],
    );
  }
}

class PosterGridSkeleton extends StatelessWidget {
  const PosterGridSkeleton({super.key, this.crossAxisCount = 2});

  final int crossAxisCount;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        childAspectRatio: 0.57,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
      ),
      itemCount: 6,
      itemBuilder: (_, _) => const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: CinemaShimmerBox(borderRadius: 14)),
          SizedBox(height: 8),
          CinemaShimmerBox(width: 110, height: 14, borderRadius: 6),
          SizedBox(height: 5),
          CinemaShimmerBox(width: 72, height: 11, borderRadius: 6),
        ],
      ),
    );
  }
}

class ListItemsSkeleton extends StatelessWidget {
  const ListItemsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 5,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, _) => const CinemaShimmerBox(
        height: 118,
        borderRadius: 18,
      ),
    );
  }
}

class OfflineSyncBanner extends ConsumerWidget {
  const OfflineSyncBanner({super.key, this.onSyncPressed});

  final VoidCallback? onSyncPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOnline = ref.watch(isOnlineProvider);
    final syncState = ref.watch(syncManagerProvider);

    if (isOnline && syncState.pendingCount == 0 && !syncState.isSyncing) {
      return const SizedBox.shrink();
    }

    final Color bg;
    final IconData icon;
    final String text;

    if (!isOnline) {
      bg = const Color(0xFFB45309);
      icon = Icons.cloud_off_rounded;
      text = syncState.pendingCount > 0
          ? 'Offline Mode · ${syncState.pendingCount} change(s) queued'
          : 'Offline Mode · Browsing saved library';
    } else if (syncState.isSyncing) {
      bg = const Color(0xFF1D4ED8);
      icon = Icons.sync_rounded;
      text = 'Syncing your latest updates...';
    } else {
      bg = const Color(0xFFB45309);
      icon = Icons.cloud_upload_outlined;
      text = '${syncState.pendingCount} update(s) ready to sync';
    }

    return Material(
      color: bg,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 17),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (isOnline && !syncState.isSyncing && onSyncPressed != null)
              TextButton(
                onPressed: onSyncPressed,
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  minimumSize: const Size(0, 28),
                ),
                child: const Text('Sync Now'),
              ),
          ],
        ),
      ),
    );
  }
}

class PendingSyncBadge extends StatelessWidget {
  const PendingSyncBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.amber.shade600, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.cloud_upload_outlined,
            size: 12,
            color: Colors.amber.shade400,
          ),
          const SizedBox(width: 4),
          Text(
            'Pending Sync',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Colors.amber.shade400,
            ),
          ),
        ],
      ),
    );
  }
}

class StarRatingDisplay extends StatelessWidget {
  const StarRatingDisplay({
    super.key,
    required this.rating,
    this.size = 18,
    this.showNumeric = true,
  });

  final double rating;
  final double size;
  final bool showNumeric;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...List.generate(5, (i) {
          final starNum = i + 1;
          final IconData icon;
          final Color color;
          if (rating >= starNum) {
            icon = Icons.star_rounded;
            color = AppTheme.goldAccent;
          } else if (rating >= starNum - 0.5) {
            icon = Icons.star_half_rounded;
            color = AppTheme.goldAccent;
          } else {
            icon = Icons.star_outline_rounded;
            color = Colors.white.withValues(alpha: 0.28);
          }
          return Icon(icon, color: color, size: size);
        }),
        if (showNumeric && rating > 0) ...[
          const SizedBox(width: 5),
          Text(
            rating.toStringAsFixed(1),
            style: TextStyle(
              color: AppTheme.goldAccent,
              fontSize: size * 0.76,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ],
    );
  }
}

class StarRatingInput extends StatelessWidget {
  const StarRatingInput({
    super.key,
    required this.rating,
    required this.onChanged,
    this.errorText,
  });

  final double rating;
  final ValueChanged<double> onChanged;
  final String? errorText;

  static const double _starSize = 44;
  static const double _starSpacing = 6;
  static const double _totalStarsWidth = (_starSize * 5) + (_starSpacing * 4);

  static String _labelForRating(double value) {
    if (value <= 0) return 'Tap or slide stars to rate';
    if (value <= 0.5) return 'Unwatchable';
    if (value <= 1.0) return 'Poor';
    if (value <= 1.5) return 'Weak';
    if (value <= 2.0) return 'Fair';
    if (value <= 2.5) return 'Average';
    if (value <= 3.0) return 'Good';
    if (value <= 3.5) return 'Very Good';
    if (value <= 4.0) return 'Great';
    if (value <= 4.5) return 'Brilliant';
    return 'Masterpiece';
  }

  void _updateFromLocalX(double dx) {
    final clamped = dx.clamp(0.0, _totalStarsWidth);
    final rawStars = (clamped / _totalStarsWidth) * 5.0;
    // Snap upward to nearest 0.5 in range [0.5, 5.0]
    final snapped = ((rawStars * 2).ceil() / 2.0).clamp(0.5, 5.0);
    if (snapped != rating) {
      onChanged(snapped);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasRating = rating >= 0.5;
    final hasError = errorText != null && errorText!.isNotEmpty;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1F2E),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: hasError
              ? const Color(0xFFE87C03)
              : (hasRating
                  ? AppTheme.goldAccent.withValues(alpha: 0.45)
                  : Colors.white.withValues(alpha: 0.10)),
          width: hasError || hasRating ? 1.4 : 1.0,
        ),
        boxShadow: hasRating
            ? [
                BoxShadow(
                  color: AppTheme.goldAccent.withValues(alpha: 0.10),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'YOUR RATING *',
                style: TextStyle(
                  color: Color(0xFF9EA7BD),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: hasRating
                      ? AppTheme.goldAccent.withValues(alpha: 0.16)
                      : Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  hasRating
                      ? '${rating.toStringAsFixed(1)} / 5.0 · ${_labelForRating(rating)}'
                      : 'Required',
                  style: TextStyle(
                    color: hasRating
                        ? AppTheme.goldAccent
                        : const Color(0xFF9EA7BD),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Interactive Half-Star Drag & Tap Bar
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => _updateFromLocalX(d.localPosition.dx),
              onHorizontalDragStart: (d) =>
                  _updateFromLocalX(d.localPosition.dx),
              onHorizontalDragUpdate: (d) =>
                  _updateFromLocalX(d.localPosition.dx),
              child: SizedBox(
                width: _totalStarsWidth,
                height: _starSize + 6,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(5, (i) {
                    final starNum = i + 1;
                    final IconData icon;
                    final Color color;
                    final bool lit;

                    if (rating >= starNum) {
                      icon = Icons.star_rounded;
                      color = AppTheme.goldAccent;
                      lit = true;
                    } else if (rating >= starNum - 0.5) {
                      icon = Icons.star_half_rounded;
                      color = AppTheme.goldAccent;
                      lit = true;
                    } else {
                      icon = Icons.star_outline_rounded;
                      color = Colors.white.withValues(alpha: 0.26);
                      lit = false;
                    }

                    return AnimatedScale(
                      scale: lit ? 1.06 : 1.0,
                      duration: const Duration(milliseconds: 140),
                      child: SizedBox(
                        width: _starSize,
                        height: _starSize,
                        child: Icon(
                          icon,
                          color: color,
                          size: _starSize,
                          shadows: lit
                              ? [
                                  Shadow(
                                    color: AppTheme.goldAccent
                                        .withValues(alpha: 0.45),
                                    blurRadius: 12,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Fine Half-Star Controls & Helper Text
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _HalfStepChip(
                label: '−0.5',
                enabled: rating >= 1.0,
                onTap: () => onChanged((rating - 0.5).clamp(0.5, 5.0)),
              ),
              const SizedBox(width: 12),
              Text(
                'Tap left/right of star or slide',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.45),
                  fontSize: 11.5,
                ),
              ),
              const SizedBox(width: 12),
              _HalfStepChip(
                label: '+0.5',
                enabled: rating < 5.0,
                onTap: () =>
                    onChanged(rating < 0.5 ? 0.5 : (rating + 0.5).clamp(0.5, 5.0)),
              ),
            ],
          ),

          if (hasError) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: Color(0xFFE87C03),
                  size: 16,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    errorText!,
                    style: const TextStyle(
                      color: Color(0xFFE87C03),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _HalfStepChip extends StatelessWidget {
  const _HalfStepChip({
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: enabled
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.white.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: enabled
                ? Colors.white.withValues(alpha: 0.14)
                : Colors.white.withValues(alpha: 0.05),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: enabled
                ? Colors.white
                : Colors.white.withValues(alpha: 0.25),
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF18181D),
                  border: Border.all(
                    color: const Color(0xFF27272E),
                  ),
                ),
                child: Icon(
                  icon,
                  size: 32,
                  color: Colors.white.withValues(alpha: 0.75),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ErrorRetryView extends StatelessWidget {
  const ErrorRetryView({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return EmptyStateView(
      icon: Icons.error_outline_rounded,
      title: 'Something went wrong',
      subtitle: message,
      actionLabel: 'Try Again',
      onAction: onRetry,
    );
  }
}
