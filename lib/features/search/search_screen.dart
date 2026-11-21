import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../../providers/catalog_provider.dart';
import '../../widgets/state_views.dart';
import '../../widgets/track_tile.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _controller = TextEditingController();

  static const List<String> _suggestions = [
    'Coldplay',
    'Amir Tataloo',
    'The Weeknd',
    'Adele',
    'Eminem',
    'Billie Eilish',
    'Imagine Dragons',
    'Shadmehr',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _applyQuery(String text) {
    _controller.text = text;
    _controller.selection = TextSelection.fromPosition(TextPosition(offset: text.length));
    ref.read(searchProvider.notifier).searchNow(text);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(searchProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'جستجوی موسیقی',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.search,
                    onChanged: (value) => ref.read(searchProvider.notifier).onQueryChanged(value),
                    onSubmitted: (value) => ref.read(searchProvider.notifier).searchNow(value),
                    decoration: InputDecoration(
                      hintText: 'نام آهنگ، خواننده یا آلبوم را بنویسید...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: state.query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _controller.clear();
                                ref.read(searchProvider.notifier).clear();
                              },
                            )
                          : null,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _buildBody(state, scheme),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(SearchState state, ColorScheme scheme) {
    if (state.query.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
        children: [
          if (state.recentQueries.isNotEmpty) ...[
            const Text(
              'جستجوهای اخیر',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: state.recentQueries
                  .map(
                    (q) => InputChip(
                      label: Text(q),
                      avatar: const Icon(Icons.history_rounded, size: 17),
                      onPressed: () => _applyQuery(q),
                      onDeleted: () => ref.read(searchProvider.notifier).removeRecent(q),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 22),
          ],
          const Text(
            'پیشنهادهای جستجو',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _suggestions
                .map(
                  (item) => ActionChip(
                    avatar: Icon(Icons.trending_up_rounded, size: 17, color: scheme.primary),
                    label: Text(item),
                    onPressed: () => _applyQuery(item),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 36),
          const EmptyStateView(
            icon: Icons.travel_explore_rounded,
            title: 'جستجوی آنلاین زنده',
            subtitle: 'با تایپ نام آهنگ یا هنرمند، نتایج به صورت خودکار و لحظه‌ای از سرور دریافت می‌شوند.',
          ),
        ],
      );
    }

    if (state.isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: TrackListSkeleton(itemCount: 6),
      );
    }

    if (state.error != null) {
      return ErrorStateView(
        message: state.error!,
        onRetry: () => ref.read(searchProvider.notifier).retry(),
      );
    }

    if (state.hasSearched && state.results.isEmpty) {
      return EmptyStateView(
        icon: Icons.search_off_rounded,
        title: 'نتیجه‌ای یافت نشد',
        subtitle: 'برای عبارت «${state.query}» هیچ آهنگی پیدا نشد. کلیدواژه دیگری را امتحان کنید.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Text(
            '${formatCount(state.results.length)} نتیجه برای «${state.query}»',
            style: TextStyle(fontSize: 12.5, color: scheme.onSurface.withValues(alpha: 0.65)),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 110),
            itemCount: state.results.length,
            separatorBuilder: (_, _) => const SizedBox(height: 2),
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
