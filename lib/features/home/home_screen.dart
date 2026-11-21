import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/repositories/track_repository.dart';
import '../../models/track.dart';
import '../../providers/auth_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/player_provider.dart';
import '../../widgets/equalizer_bars.dart';
import '../../widgets/premium_ui.dart';
import '../../widgets/soundify_logo.dart';
import '../../widgets/state_views.dart';
import '../../widgets/track_artwork.dart';
import '../../widgets/track_tile.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, required this.onOpenProfile});

  final VoidCallback onOpenProfile;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    Future.microtask(() {
      ref.read(featuredTracksProvider.notifier).load();
      ref.read(tracksProvider.notifier).load();
      ref.read(favoritesProvider.notifier).load();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 280) {
      ref.read(tracksProvider.notifier).loadMore();
    }
  }

  Future<void> _refresh() async {
    await Future.wait([
      ref.read(featuredTracksProvider.notifier).load(force: true),
      ref.read(tracksProvider.notifier).load(force: true),
      ref.read(favoritesProvider.notifier).load(force: true),
    ]);
  }

  List<String> _extractArtists(List<Track> featured, List<Track> all) {
    final seen = <String>{};
    final result = <String>[];
    for (final track in [...featured, ...all]) {
      final artist = track.artist.trim();
      if (artist.isNotEmpty && seen.add(artist)) {
        result.add(artist);
        if (result.length >= 10) break;
      }
    }
    return result;
  }

  String _timeGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return 'صبح بخیر';
    if (hour >= 12 && hour < 18) return 'عصر بخیر';
    return 'شب بخیر';
  }

  IconData _timeIcon() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return Icons.wb_sunny_rounded;
    if (hour >= 12 && hour < 18) return Icons.wb_twilight_rounded;
    return Icons.nights_stay_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final featured = ref.watch(featuredTracksProvider);
    final catalog = ref.watch(tracksProvider);
    final security = ref.watch(deviceSecurityProvider);
    final hasMiniPlayer = ref.watch(playerProvider.select((s) => s.hasTrack));
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final artists = _extractArtists(featured.tracks, catalog.tracks);
    final bottomClearance = (hasMiniPlayer ? 178.0 : 104.0) + MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      body: AmbientBackground(
        accentColor: scheme.primary,
        secondaryColor: scheme.secondary,
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: _refresh,
            color: scheme.primary,
            child: CustomScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                    child: Row(
                      children: [
                        const SoundifyLogo(size: 42, showGlow: true),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    _timeIcon(),
                                    size: 13,
                                    color: scheme.primary,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      _timeGreeting(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: scheme.onSurface.withValues(alpha: 0.68),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(20),
                                      color: scheme.primary.withValues(alpha: isDark ? 0.16 : 0.12),
                                      border: Border.all(
                                        color: scheme.primary.withValues(alpha: 0.35),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 5,
                                          height: 5,
                                          decoration: BoxDecoration(
                                            color: scheme.primary,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          'ساندیفای',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: scheme.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                user != null ? user.displayLabel : 'خوش آمدید',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  height: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        PressScale(
                          scale: 0.92,
                          onTap: widget.onOpenProfile,
                          child: Container(
                            padding: const EdgeInsets.all(2.4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  AppColors.primaryDark,
                                  Color(0xFF06D6F2),
                                  AppColors.secondaryDark,
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: scheme.primary.withValues(alpha: isDark ? 0.38 : 0.25),
                                  blurRadius: 14,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isDark ? AppColors.darkBg : AppColors.lightSurface,
                              ),
                              padding: const EdgeInsets.all(2),
                              child: ClipOval(
                                child: (user?.avatarUrl != null && user!.avatarUrl!.trim().isNotEmpty)
                                    ? CachedNetworkImage(
                                        imageUrl: user.avatarUrl!,
                                        fit: BoxFit.cover,
                                        placeholder: (_, _) => _AvatarInitial(initial: user.initial),
                                        errorWidget: (_, _, _) => _AvatarInitial(initial: user.initial),
                                      )
                                    : _AvatarInitial(initial: user?.initial ?? 'S'),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                security.maybeWhen(
                  data: (report) {
                    if (report.isSecure) return const SliverToBoxAdapter(child: SizedBox.shrink());
                    return SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
                        child: PressScale(
                          onTap: widget.onOpenProfile,
                          child: GlassCard(
                            borderRadius: 16,
                            blur: 14,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                            color: AppColors.warning.withValues(alpha: isDark ? 0.14 : 0.12),
                            borderColor: AppColors.warning.withValues(alpha: 0.48),
                            child: Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: AppColors.warning.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.gpp_maybe_rounded,
                                    color: AppColors.warning,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'هشدار امنیتی: ${report.summaryLabel}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_left_rounded,
                                  size: 20,
                                  color: AppColors.warning.withValues(alpha: 0.9),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                  orElse: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: SectionHeader(
                      title: 'آهنگ‌های برگزیده',
                      subtitle: 'منتخب امروز برای گوش دادن',
                      trailing: featured.tracks.isNotEmpty
                          ? PressScale(
                              scale: 0.94,
                              onTap: () {
                                ref.read(playerProvider.notifier).playTracks(featured.tracks, initialIndex: 0);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  color: scheme.primary.withValues(alpha: isDark ? 0.16 : 0.12),
                                  border: Border.all(
                                    color: scheme.primary.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.play_arrow_rounded, size: 17, color: scheme.primary),
                                    const SizedBox(width: 4),
                                    Text(
                                      'پخش همه',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: scheme.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: _buildFeaturedSection(featured),
                ),
                if (artists.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: SizedBox(
                        height: 40,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: _ArtistPillChip(
                                label: 'همه هنرمندان',
                                selected: catalog.selectedArtist == null,
                                onTap: () => ref.read(tracksProvider.notifier).setArtist(null),
                              ),
                            ),
                            ...artists.map(
                              (artist) => Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: _ArtistPillChip(
                                  label: artist,
                                  selected: catalog.selectedArtist == artist,
                                  onTap: () {
                                    final next = catalog.selectedArtist == artist ? null : artist;
                                    ref.read(tracksProvider.notifier).setArtist(next);
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 22, 16, 12),
                    child: SectionHeader(
                      title: catalog.selectedArtist != null
                          ? 'آثار ${catalog.selectedArtist}'
                          : 'کاتالوگ آهنگ‌ها',
                      subtitle: catalog.totalCount > 0
                          ? '${formatCount(catalog.totalCount)} قطعه موجود'
                          : null,
                      trailing: PopupMenuButton<TrackOrdering>(
                        initialValue: catalog.ordering,
                        onSelected: (value) => ref.read(tracksProvider.notifier).setOrdering(value),
                        itemBuilder: (context) => TrackOrdering.values
                            .map(
                              (ord) => PopupMenuItem(
                                value: ord,
                                child: Row(
                                  children: [
                                    Icon(
                                      ord == catalog.ordering
                                          ? Icons.check_circle_rounded
                                          : Icons.circle_outlined,
                                      size: 16,
                                      color: ord == catalog.ordering
                                          ? scheme.primary
                                          : scheme.onSurface.withValues(alpha: 0.4),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(ord.label),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.07)
                                    : Colors.white.withValues(alpha: 0.85),
                                border: Border.all(
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.14)
                                      : AppColors.lightBorder,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.sort_rounded, size: 16, color: scheme.primary),
                                  const SizedBox(width: 5),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 102),
                                    child: Text(
                                      catalog.ordering.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 16,
                                    color: scheme.onSurface.withValues(alpha: 0.65),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                ..._buildCatalogSlivers(catalog),
                SliverToBoxAdapter(child: SizedBox(height: bottomClearance)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeaturedSection(FeaturedState state) {
    if (state.isLoading && state.tracks.isEmpty) {
      return const FeaturedCardsSkeleton();
    }
    if (state.error != null && state.tracks.isEmpty) {
      return ErrorStateView(
        message: state.error!,
        compact: true,
        onRetry: () => ref.read(featuredTracksProvider.notifier).load(force: true),
      );
    }
    if (state.tracks.isEmpty) {
      return const EmptyStateView(
        icon: Icons.album_outlined,
        title: 'آهنگ برگزیده‌ای یافت نشد',
        subtitle: 'لیست برگزیده‌ها در حال حاضر خالی است.',
      );
    }
    return SizedBox(
      height: 224,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        itemCount: state.tracks.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final track = state.tracks[index];
          return _FeaturedCard(
            track: track,
            onTap: () => ref.read(playerProvider.notifier).playTracks(state.tracks, initialIndex: index),
          );
        },
      ),
    );
  }

  List<Widget> _buildCatalogSlivers(TracksState state) {
    if (state.isLoading && state.tracks.isEmpty) {
      return const [
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(child: TrackListSkeleton(itemCount: 7)),
        ),
      ];
    }
    if (state.error != null && state.tracks.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: ErrorStateView(
            message: state.error!,
            onRetry: () => ref.read(tracksProvider.notifier).load(force: true),
          ),
        ),
      ];
    }
    if (state.tracks.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: EmptyStateView(
            icon: Icons.music_off_rounded,
            title: 'آهنگی یافت نشد',
            subtitle: state.selectedArtist != null
                ? 'قطعه‌ای برای این هنرمند ثبت نشده است.'
                : 'کاتالوگ آهنگ‌ها خالی است.',
            actionLabel: state.selectedArtist != null ? 'نمایش همه آهنگ‌ها' : null,
            onAction: state.selectedArtist != null
                ? () => ref.read(tracksProvider.notifier).setArtist(null)
                : null,
          ),
        ),
      ];
    }

    final scheme = Theme.of(context).colorScheme;

    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        sliver: SliverList.separated(
          itemCount: state.tracks.length,
          separatorBuilder: (_, _) => const SizedBox(height: 6),
          itemBuilder: (context, index) {
            final track = state.tracks[index];
            return TrackTile(
              track: track,
              queueContext: state.tracks,
            );
          },
        ),
      ),
      if (state.isLoadingMore)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 22),
            child: Center(
              child: CircularProgressIndicator(strokeWidth: 2.4, color: scheme.primary),
            ),
          ),
        )
      else if (state.hasMore)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
            child: PressScale(
              onTap: () => ref.read(tracksProvider.notifier).loadMore(),
              child: GlassCard(
                borderRadius: 16,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.expand_more_rounded, size: 20, color: scheme.primary),
                    const SizedBox(width: 6),
                    Text(
                      'بارگذاری آهنگ‌های بیشتر',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
    ];
  }
}

class _AvatarInitial extends StatelessWidget {
  const _AvatarInitial({required this.initial});

  final String initial;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      color: scheme.primary.withValues(alpha: 0.16),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: scheme.primary,
        ),
      ),
    );
  }
}

class _ArtistPillChip extends StatelessWidget {
  const _ArtistPillChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PressScale(
      scale: 0.94,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: selected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? [scheme.primary, const Color(0xFF06D6F2)]
                      : [scheme.primary, scheme.secondary],
                )
              : null,
          color: selected
              ? null
              : (isDark
                  ? Colors.white.withValues(alpha: 0.06)
                  : Colors.white.withValues(alpha: 0.82)),
          border: Border.all(
            color: selected
                ? Colors.transparent
                : (isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : AppColors.lightBorder),
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: isDark ? 0.35 : 0.24),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.onPrimary : scheme.onSurface.withValues(alpha: 0.85),
          ),
        ),
      ),
    );
  }
}

class _FeaturedCard extends ConsumerWidget {
  const _FeaturedCard({required this.track, required this.onTap});

  final Track track;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCurrent = ref.watch(playerProvider.select((s) => s.currentTrack?.id == track.id));
    final isPlaying = ref.watch(playerProvider.select((s) => s.isPlaying));

    return PressScale(
      scale: 0.96,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        width: 172,
        height: 220,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isCurrent
                ? scheme.primary.withValues(alpha: 0.9)
                : (isDark
                    ? Colors.white.withValues(alpha: 0.14)
                    : AppColors.lightBorder.withValues(alpha: 0.9)),
            width: isCurrent ? 1.8 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isCurrent
                  ? scheme.primary.withValues(alpha: isDark ? 0.34 : 0.24)
                  : Colors.black.withValues(alpha: isDark ? 0.42 : 0.14),
              blurRadius: isCurrent ? 20 : 16,
              spreadRadius: -2,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(21),
          child: Stack(
            fit: StackFit.expand,
            children: [
              FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: TrackArtwork(
                  url: track.coverUrl,
                  size: 220,
                  borderRadius: 0,
                  iconSize: 64,
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.34, 0.66, 1.0],
                    colors: [
                      Colors.black.withValues(alpha: 0.22),
                      Colors.transparent,
                      const Color(0xCC060912),
                      const Color(0xF6060912),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 10,
                left: 10,
                right: 10,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.48),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.16),
                            ),
                          ),
                          child: Text(
                            formatSeconds(track.duration),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (isCurrent)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.56),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.primaryDark.withValues(alpha: 0.6),
                              ),
                            ),
                            child: EqualizerBars(
                              isPlaying: isPlaying,
                              barCount: 3,
                              height: 11,
                              barWidth: 2.3,
                              spacing: 2,
                              color: AppColors.primaryDark,
                              secondaryColor: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(9, 8, 10, 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A1020).withValues(alpha: 0.62),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  track.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: isCurrent ? AppColors.primaryDark : Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  track.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.white.withValues(alpha: 0.72),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          PressScale(
                            scale: 0.88,
                            onTap: () {
                              if (isCurrent) {
                                ref.read(playerProvider.notifier).togglePlayPause();
                              } else {
                                onTap();
                              }
                            },
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    AppColors.primaryDark,
                                    Color(0xFF06D6F2),
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primaryDark.withValues(alpha: 0.55),
                                    blurRadius: 12,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Icon(
                                isCurrent && isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: const Color(0xFF042217),
                                size: 22,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
