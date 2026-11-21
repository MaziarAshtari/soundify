import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/player_provider.dart';
import '../../widgets/premium_ui.dart';
import '../../widgets/state_views.dart';
import '../../widgets/track_tile.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isFocused = false;

  static const List<_DiscoveryItem> _discoveryItems = [
    _DiscoveryItem(
      query: 'Coldplay',
      subtitle: 'آلترناتیو راک',
      icon: Icons.auto_awesome_rounded,
      colors: [Color(0xFF0EA5E9), Color(0xFF4F46E5)],
    ),
    _DiscoveryItem(
      query: 'Amir Tataloo',
      subtitle: 'پاپ و آراندبی',
      icon: Icons.graphic_eq_rounded,
      colors: [Color(0xFFEC4899), Color(0xFF7C3AED)],
    ),
    _DiscoveryItem(
      query: 'The Weeknd',
      subtitle: 'سینث‌ویو شبانه',
      icon: Icons.nightlight_round,
      colors: [Color(0xFFF43F5E), Color(0xFF9F1239)],
    ),
    _DiscoveryItem(
      query: 'Adele',
      subtitle: 'سول و احساسی',
      icon: Icons.mic_external_on_rounded,
      colors: [Color(0xFFF59E0B), Color(0xFFEA580C)],
    ),
    _DiscoveryItem(
      query: 'Eminem',
      subtitle: 'هیپ‌هاپ کلاسیک',
      icon: Icons.bolt_rounded,
      colors: [Color(0xFF10B981), Color(0xFF047857)],
    ),
    _DiscoveryItem(
      query: 'Billie Eilish',
      subtitle: 'الکتروپاپ مدرن',
      icon: Icons.headphones_rounded,
      colors: [Color(0xFF06B6D4), Color(0xFF0F766E)],
    ),
    _DiscoveryItem(
      query: 'Imagine Dragons',
      subtitle: 'راک پرانرژی',
      icon: Icons.local_fire_department_rounded,
      colors: [Color(0xFF8B5CF6), Color(0xFF3730A3)],
    ),
    _DiscoveryItem(
      query: 'Shadmehr',
      subtitle: 'پاپ ماندگار فارسی',
      icon: Icons.music_note_rounded,
      colors: [Color(0xFF14B8A6), Color(0xFF2563EB)],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
  }

  void _handleFocusChange() {
    if (mounted) {
      setState(() => _isFocused = _focusNode.hasFocus);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _applyQuery(String text) {
    _focusNode.unfocus();
    _controller.text = text;
    _controller.selection = TextSelection.fromPosition(TextPosition(offset: text.length));
    ref.read(searchProvider.notifier).searchNow(text);
    setState(() {});
  }

  void _clearSearch() {
    _controller.clear();
    ref.read(searchProvider.notifier).clear();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(searchProvider);
    final hasMiniPlayer = ref.watch(playerProvider.select((s) => s.hasTrack));
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomClearance = (hasMiniPlayer ? 178.0 : 104.0) + MediaQuery.paddingOf(context).bottom;
    final hasText = state.query.isNotEmpty || _controller.text.isNotEmpty;

    return Scaffold(
      body: AmbientBackground(
        accentColor: scheme.secondary,
        secondaryColor: scheme.primary,
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'جستجوی موسیقی',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'آهنگ، هنرمند یا آلبوم محبوبتان را آنی پیدا کنید',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurface.withValues(alpha: 0.62),
                      ),
                    ),
                    const SizedBox(height: 14),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          if (_isFocused)
                            BoxShadow(
                              color: scheme.primary.withValues(alpha: isDark ? 0.28 : 0.18),
                              blurRadius: 18,
                              spreadRadius: -2,
                              offset: const Offset(0, 6),
                            )
                          else
                            BoxShadow(
                              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.06),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 240),
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              color: isDark
                                  ? const Color(0xFF121A2E).withValues(alpha: 0.78)
                                  : Colors.white.withValues(alpha: 0.9),
                              border: Border.all(
                                color: _isFocused
                                    ? scheme.primary.withValues(alpha: 0.85)
                                    : (isDark
                                        ? Colors.white.withValues(alpha: 0.14)
                                        : AppColors.lightBorder),
                                width: _isFocused ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                  child: Icon(
                                    Icons.search_rounded,
                                    size: 22,
                                    color: _isFocused || hasText
                                        ? scheme.primary
                                        : scheme.onSurface.withValues(alpha: 0.55),
                                  ),
                                ),
                                Expanded(
                                  child: TextField(
                                    controller: _controller,
                                    focusNode: _focusNode,
                                    textInputAction: TextInputAction.search,
                                    onChanged: (value) {
                                      ref.read(searchProvider.notifier).onQueryChanged(value);
                                      setState(() {});
                                    },
                                    onSubmitted: (value) {
                                      ref.read(searchProvider.notifier).searchNow(value);
                                    },
                                    decoration: InputDecoration(
                                      hintText: 'نام آهنگ، خواننده یا آلبوم...',
                                      filled: false,
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      errorBorder: InputBorder.none,
                                      focusedErrorBorder: InputBorder.none,
                                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                                      hintStyle: TextStyle(
                                        fontSize: 13.5,
                                        color: scheme.onSurface.withValues(alpha: 0.48),
                                      ),
                                    ),
                                  ),
                                ),
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 180),
                                  child: hasText
                                      ? Padding(
                                          key: const ValueKey('clear'),
                                          padding: const EdgeInsets.symmetric(horizontal: 6),
                                          child: PressScale(
                                            scale: 0.88,
                                            onTap: _clearSearch,
                                            child: Container(
                                              width: 30,
                                              height: 30,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: scheme.onSurface.withValues(alpha: 0.1),
                                              ),
                                              child: Icon(
                                                Icons.close_rounded,
                                                size: 17,
                                                color: scheme.onSurface.withValues(alpha: 0.78),
                                              ),
                                            ),
                                          ),
                                        )
                                      : const SizedBox(
                                          key: ValueKey('empty'),
                                          width: 10,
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
              Expanded(
                child: _buildBody(state, scheme, isDark, bottomClearance),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    SearchState state,
    ColorScheme scheme,
    bool isDark,
    double bottomClearance,
  ) {
    if (state.query.isEmpty) {
      return ListView(
        padding: EdgeInsets.fromLTRB(16, 4, 16, bottomClearance),
        children: [
          if (state.recentQueries.isNotEmpty) ...[
            const SectionHeader(title: 'جستجوهای اخیر'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: state.recentQueries
                  .map(
                    (q) => _RecentQueryPill(
                      query: q,
                      onTap: () => _applyQuery(q),
                      onDelete: () => ref.read(searchProvider.notifier).removeRecent(q),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 22),
          ],
          const SectionHeader(
            title: 'کاوش و پیشنهادها',
            subtitle: 'برای جستجوی سریع روی هر کارت بزنید',
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _discoveryItems.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.52,
            ),
            itemBuilder: (context, index) {
              final item = _discoveryItems[index];
              return _DiscoveryCard(
                item: item,
                onTap: () => _applyQuery(item.query),
              );
            },
          ),
          const SizedBox(height: 20),
          GlassCard(
            borderRadius: 18,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: LinearGradient(
                      colors: [
                        scheme.primary.withValues(alpha: 0.24),
                        scheme.secondary.withValues(alpha: 0.24),
                      ],
                    ),
                  ),
                  child: Icon(Icons.travel_explore_rounded, color: scheme.primary, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'جستجوی آنلاین زنده',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'با تایپ نام آهنگ یا هنرمند، نتایج به‌صورت خودکار و لحظه‌ای از سرور دریافت می‌شوند.',
                        style: TextStyle(
                          fontSize: 11.8,
                          height: 1.5,
                          color: scheme.onSurface.withValues(alpha: 0.65),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (state.isLoading) {
      return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, bottomClearance),
        child: const TrackListSkeleton(itemCount: 6),
      );
    }

    if (state.error != null) {
      return SingleChildScrollView(
        padding: EdgeInsets.only(bottom: bottomClearance),
        child: ErrorStateView(
          message: state.error!,
          onRetry: () => ref.read(searchProvider.notifier).retry(),
        ),
      );
    }

    if (state.hasSearched && state.results.isEmpty) {
      return SingleChildScrollView(
        padding: EdgeInsets.only(bottom: bottomClearance),
        child: EmptyStateView(
          icon: Icons.search_off_rounded,
          title: 'نتیجه‌ای یافت نشد',
          subtitle: 'برای عبارت «${state.query}» هیچ آهنگی پیدا نشد. کلیدواژه دیگری را امتحان کنید.',
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
          child: Row(
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: scheme.primary.withValues(alpha: isDark ? 0.16 : 0.11),
                    border: Border.all(
                      color: scheme.primary.withValues(alpha: 0.34),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          '${formatCount(state.results.length)} نتیجه برای «${state.query}»',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: EdgeInsets.fromLTRB(12, 0, 12, bottomClearance),
            itemCount: state.results.length,
            separatorBuilder: (_, _) => const SizedBox(height: 6),
            itemBuilder: (context, index) {
              final track = state.results[index];
              return TrackTile(
                track: track,
                queueContext: state.results,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _DiscoveryItem {
  const _DiscoveryItem({
    required this.query,
    required this.subtitle,
    required this.icon,
    required this.colors,
  });

  final String query;
  final String subtitle;
  final IconData icon;
  final List<Color> colors;
}

class _DiscoveryCard extends StatelessWidget {
  const _DiscoveryCard({
    required this.item,
    required this.onTap,
  });

  final _DiscoveryItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PressScale(
      scale: 0.95,
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: item.colors,
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: isDark ? 0.18 : 0.35),
          ),
          boxShadow: [
            BoxShadow(
              color: item.colors.first.withValues(alpha: isDark ? 0.32 : 0.24),
              blurRadius: 14,
              spreadRadius: -3,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(19),
          child: Stack(
            children: [
              Positioned(
                left: -10,
                bottom: -14,
                child: Transform.rotate(
                  angle: -0.24,
                  child: Icon(
                    item.icon,
                    size: 74,
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                ),
              ),
              Positioned(
                top: -22,
                right: -18,
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: Colors.black.withValues(alpha: 0.22),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.16),
                        ),
                      ),
                      child: Text(
                        item.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          item.query,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 0.1,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentQueryPill extends StatelessWidget {
  const _RecentQueryPill({
    required this.query,
    required this.onTap,
    required this.onDelete,
  });

  final String query;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PressScale(
      scale: 0.95,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 7, 11, 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: isDark
              ? Colors.white.withValues(alpha: 0.07)
              : Colors.white.withValues(alpha: 0.85),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.13)
                : AppColors.lightBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.history_rounded,
              size: 16,
              color: scheme.primary,
            ),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 180),
              child: Text(
                query,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: onDelete,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Icon(
                  Icons.close_rounded,
                  size: 15,
                  color: scheme.onSurface.withValues(alpha: 0.55),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
