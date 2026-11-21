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

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final featured = ref.watch(featuredTracksProvider);
    final catalog = ref.watch(tracksProvider);
    final security = ref.watch(deviceSecurityProvider);
    final scheme = Theme.of(context).colorScheme;
    final artists = _extractArtists(featured.tracks, catalog.tracks);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Row(
                    children: [
                      const SoundifyLogo(size: 40, showGlow: false),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user != null ? 'سلام، ${user.displayLabel}' : 'ساندیفای',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                            ),
                            Text(
                              'امروز چه آهنگی گوش می‌دهید؟',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: scheme.onSurface.withValues(alpha: 0.62),
                              ),
                            ),
                          ],
                        ),
                      ),
                      InkWell(
                        onTap: widget.onOpenProfile,
                        borderRadius: BorderRadius.circular(24),
                        child: CircleAvatar(
                          radius: 20,
                          backgroundColor: scheme.primary.withValues(alpha: 0.16),
                          child: Text(
                            user?.initial ?? 'S',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: scheme.primary,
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
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: InkWell(
                        onTap: widget.onOpenProfile,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.warning.withValues(alpha: 0.45)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.gpp_maybe_rounded, color: AppColors.warning, size: 22),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'هشدار امنیتی: ${report.summaryLabel}',
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                                ),
                              ),
                              const Icon(Icons.chevron_left_rounded, size: 20),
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
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'آهنگ‌های برگزیده',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (featured.tracks.isNotEmpty)
                        TextButton.icon(
                          onPressed: () {
                            ref.read(playerProvider.notifier).playTracks(featured.tracks, initialIndex: 0);
                          },
                          icon: const Icon(Icons.play_arrow_rounded, size: 18),
                          label: const Text('پخش همه'),
                        ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: _buildFeaturedSection(featured),
              ),
              if (artists.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 18),
                    child: SizedBox(
                      height: 40,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: ChoiceChip(
                              label: const Text('همه هنرمندان'),
                              selected: catalog.selectedArtist == null,
                              onSelected: (_) => ref.read(tracksProvider.notifier).setArtist(null),
                            ),
                          ),
                          ...artists.map(
                            (artist) => Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: ChoiceChip(
                                label: Text(artist),
                                selected: catalog.selectedArtist == artist,
                                onSelected: (selected) {
                                  ref.read(tracksProvider.notifier).setArtist(selected ? artist : null);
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
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              catalog.selectedArtist != null
                                  ? 'آثار ${catalog.selectedArtist}'
                                  : 'کاتالوگ آهنگ‌ها',
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                            ),
                            if (catalog.totalCount > 0)
                              Text(
                                '${formatCount(catalog.totalCount)} قطعه موجود',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: scheme.onSurface.withValues(alpha: 0.6),
                                ),
                              ),
                          ],
                        ),
                      ),
                      PopupMenuButton<TrackOrdering>(
                        initialValue: catalog.ordering,
                        onSelected: (value) => ref.read(tracksProvider.notifier).setOrdering(value),
                        itemBuilder: (context) => TrackOrdering.values
                            .map(
                              (ord) => PopupMenuItem(
                                value: ord,
                                child: Text(ord.label),
                              ),
                            )
                            .toList(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: scheme.primary.withValues(alpha: 0.12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.sort_rounded, size: 17, color: scheme.primary),
                              const SizedBox(width: 6),
                              Text(
                                catalog.ordering.label,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: scheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              ..._buildCatalogSlivers(catalog),
              const SliverToBoxAdapter(child: SizedBox(height: 110)),
            ],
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
      return const SizedBox(
        height: 120,
        child: EmptyStateView(
          icon: Icons.album_outlined,
          title: 'آهنگ برگزیده‌ای یافت نشد',
          subtitle: 'لیست برگزیده‌ها در حال حاضر خالی است.',
        ),
      );
    }
    return SizedBox(
      height: 222,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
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
                ? 'قطعی برای این هنرمند ثبت نشده است.'
                : 'کاتالوگ آهنگ‌ها خالی است.',
            actionLabel: state.selectedArtist != null ? 'نمایش همه آهنگ‌ها' : null,
            onAction: state.selectedArtist != null
                ? () => ref.read(tracksProvider.notifier).setArtist(null)
                : null,
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        sliver: SliverList.separated(
          itemCount: state.tracks.length,
          separatorBuilder: (_, _) => const SizedBox(height: 2),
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
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
          ),
        )
      else if (state.hasMore)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            child: OutlinedButton(
              onPressed: () => ref.read(tracksProvider.notifier).loadMore(),
              child: const Text('بارگذاری آهنگ‌های بیشتر'),
            ),
          ),
        ),
    ];
  }
}

class _FeaturedCard extends ConsumerWidget {
  const _FeaturedCard({required this.track, required this.onTap});

  final Track track;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final isCurrent = ref.watch(playerProvider.select((s) => s.currentTrack?.id == track.id));
    final isPlaying = ref.watch(playerProvider.select((s) => s.isPlaying));

    return SizedBox(
      width: 156,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                TrackArtwork(url: track.coverUrl, size: 156, borderRadius: 18),
                Positioned(
                  left: 10,
                  bottom: 10,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Icon(
                      isCurrent && isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: scheme.onPrimary,
                      size: 24,
                    ),
                  ),
                ),
                Positioned(
                  right: 10,
                  top: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.62),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      formatSeconds(track.duration),
                      style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            Text(
              track.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: isCurrent ? scheme.primary : scheme.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              track.artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurface.withValues(alpha: 0.65),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
