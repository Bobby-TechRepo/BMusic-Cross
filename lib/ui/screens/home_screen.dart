import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../l10n/l10n.dart';
import '../app_shell.dart';
import '../app_shell_controller.dart';
import '../components/design_kit.dart';
import '../components/mini_player.dart';
import '../components/sheets.dart';
import '../pages/home_tab.dart';
import '../pages/library_pages.dart';
import '../pages/playlists_page.dart';
import '../pages/songs_page.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';

/// The library's front page: greeting, search, and the five tabs.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final AppShellController _shell = AppShell.of(context);
  late final _pages = PageController(initialPage: _shell.libraryTab);

  @override
  void initState() {
    super.initState();
    _shell.addListener(_followShell);
  }

  /// The rail of the wide layout chose another tab.
  void _followShell() {
    if (!_pages.hasClients || _pages.position.isScrollingNotifier.value) return;
    if (_pages.page?.round() != _shell.libraryTab) _pages.jumpToPage(_shell.libraryTab);
  }

  @override
  void dispose() {
    _shell.removeListener(_followShell);
    _pages.dispose();
    super.dispose();
  }

  Future<void> _createPlaylist() async {
    final userData = AppScope.of(context).userData;
    final name = await showPlaylistForm(context);
    if (name != null) await userData.createPlaylist(name);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return ListenableBuilder(
      listenable: _shell,
      builder: (context, _) {
        final wide = _shell.wide;
        final phone = !wide && MediaQuery.sizeOf(context).width < compactWidth;
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Row(
              children: [
                // Between phone and desktop width there is room for a rail of its own.
                if (!wide && !phone)
                  LibraryRail(selected: _shell.libraryTab, onSelect: _pages.jumpToPage),
                Expanded(
                  child: Column(
                    children: [
                      HomeHeader(showActions: !wide),
                      if (phone)
                        HomeTabChips(
                          selected: _shell.libraryTab,
                          onSelect: (index) => _pages.animateToPage(
                            index,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOutCubic,
                          ),
                        ),
                      Expanded(
                        child: PageView(
                          controller: _pages,
                          physics: phone ? null : const NeverScrollableScrollPhysics(),
                          onPageChanged: (index) {
                            _shell.tabShown(index);
                            AppScope.of(context).settings.lastTab = index;
                          },
                          children: const [
                            PlaylistsPage(),
                            SongsPage(),
                            AlbumsPage(),
                            ArtistsPage(),
                            FoldersPage(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          floatingActionButton: _shell.libraryTab == HomeTab.playlists.index
              ? FloatingActionButton(
                  onPressed: _createPlaylist,
                  tooltip: l10n.createPlaylist,
                  heroTag: null,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  child: const AppIcon(AppIcons.msPlaylistAdd),
                )
              : null,
          bottomNavigationBar: wide ? null : const MiniPlayer(),
        );
      },
    );
  }
}

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.showActions});

  /// False in the wide layout, where Settings is on the player's side.
  final bool showActions;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final shell = AppShell.of(context);
    final c = context.colors;
    final hour = DateTime.now().hour;
    final greeting = switch (hour) {
      >= 5 && <= 11 => l10n.greetingMorning,
      >= 12 && <= 17 => l10n.greetingAfternoon,
      _ => l10n.greetingEvening,
    };
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      greeting,
                      style: context.text.labelLarge?.copyWith(color: c.onSurfaceVariant),
                    ),
                    Semantics(
                      header: true,
                      child: Text(
                        l10n.appName,
                        style: context.text.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
              if (showActions)
                for (final (icon, label, route) in [
                  (AppIcons.msBarChart, l10n.statsTitle, const StatsRoute()),
                  (AppIcons.msSettings, l10n.settings, const SettingsRoute()),
                ])
                  IconButton(
                    onPressed: () => shell.open(route),
                    tooltip: label,
                    style: IconButton.styleFrom(
                      fixedSize: const Size.square(48),
                      backgroundColor: c.surfaceContainerHigh,
                      foregroundColor: c.onSurface,
                    ),
                    icon: AppIcon(icon),
                  ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Material(
            color: c.surfaceContainerHigh,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => shell.open(const SearchRoute()),
              child: Container(
                constraints: const BoxConstraints(minHeight: 52),
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  spacing: 14,
                  children: [
                    AppIcon(AppIcons.msSearch, size: 22, color: c.onSurfaceVariant),
                    Expanded(
                      child: Text(
                        l10n.searchLibraryHint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.bodyLarge?.copyWith(color: c.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Pill-shaped tabs that scroll sideways, so every label fits in full.
class HomeTabChips extends StatefulWidget {
  const HomeTabChips({super.key, required this.selected, required this.onSelect});

  final int selected;
  final ValueChanged<int> onSelect;

  @override
  State<HomeTabChips> createState() => _HomeTabChipsState();
}

class _HomeTabChipsState extends State<HomeTabChips> {
  final _keys = [for (final _ in HomeTab.values) GlobalKey()];

  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void didUpdateWidget(HomeTabChips oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) _reveal();
  }

  /// Swiping to a tab whose pill is off screen scrolls the row to show it.
  void _reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final chip = _keys[widget.selected].currentContext;
    if (chip == null || !chip.mounted) return;
    Scrollable.ensureVisible(chip, alignment: 0.5, duration: const Duration(milliseconds: 200));
  });

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(
          spacing: 8,
          children: [
            for (final (index, tab) in HomeTab.values.indexed)
              _chip(context, l10n, c, tab, index, index == widget.selected),
          ],
        ),
      ),
    );
  }

  Widget _chip(BuildContext context, L10n l10n, ColorScheme c, HomeTab tab, int index, bool on) {
    final content = on ? c.onPrimary : c.onSurfaceVariant;
    return Semantics(
      key: _keys[index],
      button: true,
      selected: on,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: ShapeDecoration(
          color: on ? c.primary : c.surfaceContainerHigh,
          shape: const StadiumBorder(),
        ),
        child: Material(
          color: Colors.transparent,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => widget.onSelect(index),
            child: Container(
              constraints: const BoxConstraints(minHeight: 40),
              padding: const EdgeInsets.only(left: 14, right: 16),
              child: Row(
                spacing: 8,
                children: [
                  AppIcon(on ? tab.selectedIcon : tab.icon, size: 18, color: content),
                  Text(
                    tab.label(l10n),
                    style: context.text.labelLarge?.copyWith(
                      color: content,
                      fontWeight: on ? FontWeight.w600 : FontWeight.w500,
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

/// The library tabs as a side rail.
class LibraryRail extends StatelessWidget {
  const LibraryRail({super.key, required this.selected, required this.onSelect, this.onSearch});

  final int selected;
  final ValueChanged<int> onSelect;

  /// Adds a search button on top.
  final VoidCallback? onSearch;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return NavigationRail(
      backgroundColor: context.colors.surfaceContainer,
      groupAlignment: 0,
      scrollable: true,
      labelType: NavigationRailLabelType.all,
      selectedIndex: selected,
      onDestinationSelected: onSelect,
      leading: onSearch == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: 8),
              child: FloatingActionButton(
                onPressed: onSearch,
                tooltip: l10n.search,
                heroTag: null,
                elevation: 0,
                hoverElevation: 1,
                child: const AppIcon(AppIcons.msSearch),
              ),
            ),
      destinations: [
        for (final tab in HomeTab.values)
          NavigationRailDestination(
            icon: AppIcon(tab.icon),
            selectedIcon: AppIcon(tab.selectedIcon),
            label: Text(tab.label(l10n)),
          ),
      ],
    );
  }
}
