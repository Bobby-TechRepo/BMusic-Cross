import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../data/models/media_source.dart';
import '../../l10n/l10n.dart';
import '../app_shell.dart';
import '../app_shell_controller.dart';
import '../components/design_kit.dart';
import '../components/detail_kit.dart';
import '../components/equalizer_view.dart';
import '../components/lyrics_view.dart';
import '../components/player_controls.dart';
import '../components/queue_view.dart';
import '../pages/home_tab.dart';
import '../pages/library_pages.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';

/// The player. On phones it is a page of its own, with the queue, lyrics and equalizer a swipe
/// away; in the wide layout ([persistent]) it is always on screen and those slide over it.
class PlayingScreen extends StatelessWidget {
  const PlayingScreen({super.key, required this.persistent});

  final bool persistent;

  @override
  Widget build(BuildContext context) {
    final player = AppScope.of(context).player;
    return AnnotatedRegion(
      value: persistent ? const SystemUiOverlayStyle() : SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: ListenableBuilder(
                listenable: player,
                builder: (_, _) => BlurredBackdrop(
                  song: player.current,
                  fallback: 'assets/images/lady.jpg',
                  blur: 16,
                  overlay: const ColoredBox(color: Color(0x66000000)),
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (_, constraints) => persistent || constraints.maxWidth >= compactWidth
                    ? _WidePlayer(persistent: persistent, width: constraints.maxWidth)
                    : const _PhonePlayer(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhonePlayer extends StatefulWidget {
  const _PhonePlayer();

  @override
  State<_PhonePlayer> createState() => _PhonePlayerState();
}

class _PhonePlayerState extends State<_PhonePlayer> {
  final _pages = PageController(initialPage: 1);
  int _page = 1;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final tabs = [
      (l10n.queue, AppIcons.fluentMusicNote2Play20Regular),
      (l10n.playingTab, AppIcons.lucideMicVocal),
      (l10n.lyrics, AppIcons.icLyrics),
      (l10n.equalizer, AppIcons.siEqualizerFill),
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 10, right: 8),
          child: SizedBox(
            height: 56 + MediaQuery.textScalerOf(context).scale(8),
            child: Row(
              children: [
                AppIconButton(
                  icon: AppIcons.materialSymbolsArrowBackIosNewRounded,
                  label: l10n.back,
                  color: Colors.white,
                  onPressed: () => Navigator.maybePop(context),
                ),
                for (final (index, (label, icon)) in tabs.indexed) ...[
                  if (index > 0)
                    VerticalDivider(
                      width: 1,
                      thickness: 0.5,
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                  Expanded(child: _tab(context, label, icon, index)),
                ],
              ],
            ),
          ),
        ),
        Expanded(
          child: PageView(
            controller: _pages,
            onPageChanged: (page) => setState(() => _page = page),
            children: const [
              QueueView(),
              PlayerControls(),
              _KeepAlive(LyricsView()),
              EqualizerView(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tab(BuildContext context, String label, String icon, int index) {
    final active = index == _page;
    final color = Colors.white.withValues(alpha: active ? 1 : 0.6);
    return Semantics(
      selected: active,
      button: true,
      child: InkWell(
        onTap: () => _pages.animateToPage(
          index,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOutCubic,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 4,
          children: [
            AppIcon(icon, size: 26, color: color),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.bodyMedium?.copyWith(
                color: color,
                fontWeight: active ? FontWeight.bold : FontWeight.w300,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WidePlayer extends StatefulWidget {
  const _WidePlayer({required this.persistent, required this.width});

  final bool persistent;
  final double width;

  @override
  State<_WidePlayer> createState() => _WidePlayerState();
}

class _WidePlayerState extends State<_WidePlayer> {
  bool _panelOpen = false;

  /// What the panel has shown so far; nothing is built before it is first needed.
  bool _panelUsed = false;

  void _togglePanel() => setState(() {
    _panelOpen = !_panelOpen;
    _panelUsed = true;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final shell = AppShell.of(context);
    final player = AppScope.of(context).player;
    final panelWidth = (widget.width * 0.58).clamp(340.0, 560.0).clamp(0.0, widget.width - 24);
    return PopScope(
      canPop: !_panelOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _panelOpen = false);
      },
      child: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  spacing: 8,
                  children: [
                    if (!widget.persistent)
                      AppIconButton(
                        icon: AppIcons.materialSymbolsArrowBackIosNewRounded,
                        label: l10n.back,
                        color: Colors.white,
                        onPressed: () => Navigator.maybePop(context),
                      ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(left: widget.persistent ? 8 : 0),
                        child: Text(
                          l10n.nowPlaying,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.headlineSmall?.copyWith(color: Colors.white),
                        ),
                      ),
                    ),
                    _HeaderButton(
                      icon: AppIcons.msQueueMusic,
                      label: l10n.cdQueuePanel,
                      active: _panelOpen,
                      onPressed: _togglePanel,
                    ),
                    if (widget.persistent) ...[
                      _HeaderButton(
                        icon: AppIcons.msBarChart,
                        label: l10n.statsTitle,
                        onPressed: () => shell.open(const StatsRoute()),
                      ),
                      _HeaderButton(
                        icon: AppIcons.msSettings,
                        label: l10n.settings,
                        onPressed: () => shell.open(const SettingsRoute()),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: ListenableBuilder(
                  listenable: player,
                  builder: (_, _) => widget.persistent && player.current == null
                      ? const _Welcome()
                      : Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 620),
                            child: const PlayerControls(),
                          ),
                        ),
                ),
              ),
            ],
          ),
          Positioned(
            top: 76,
            right: 12,
            bottom: 12,
            width: panelWidth,
            child: AnimatedSlide(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              offset: Offset(_panelOpen ? 0 : 1.1, 0),
              child: ExcludeFocus(
                excluding: !_panelOpen,
                child: Visibility(
                  visible: _panelOpen,
                  maintainState: true,
                  maintainAnimation: true,
                  child: Material(
                    color: const Color(0xF0141519),
                    elevation: 16,
                    borderRadius: BorderRadius.circular(28),
                    clipBehavior: Clip.antiAlias,
                    child: _panelUsed ? const _Panel() : null,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Queue, lyrics and equalizer, in the wide layout's panel.
class _Panel extends StatelessWidget {
  const _Panel();

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          const SizedBox(height: 8),
          TabBar(
            dividerColor: Colors.transparent,
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white.withValues(alpha: 0.65),
            labelPadding: const EdgeInsets.symmetric(horizontal: 8),
            tabs: [
              Tab(text: l10n.queue),
              Tab(text: l10n.lyrics),
              Tab(text: l10n.equalizer),
            ],
          ),
          const SizedBox(height: 8),
          const Expanded(
            child: TabBarView(
              physics: NeverScrollableScrollPhysics(),
              children: [QueueView(), _KeepAlive(LyricsView()), EqualizerView()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Keeps a page as it was while another one is shown.
class _KeepAlive extends StatefulWidget {
  const _KeepAlive(this.child);

  final Widget child;

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.active = false,
  });

  final String icon;
  final String label;
  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onPressed,
    tooltip: label,
    style: IconButton.styleFrom(
      fixedSize: const Size.square(48),
      backgroundColor: active ? Colors.white : Colors.white.withValues(alpha: 0.14),
    ),
    icon: AppIcon(icon, color: active ? Colors.black : Colors.white),
  );
}

/// Shown in the wide layout while nothing is queued.
class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final services = AppScope.of(context);
    final shell = AppShell.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            spacing: 12,
            children: [
              IconTile(
                AppIcons.msMusicNote,
                size: 200,
                radius: 32,
                iconSize: 88,
                background: Colors.white.withValues(alpha: 0.10),
                foreground: Colors.white.withValues(alpha: 0.8),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.playerWelcomeTitle,
                textAlign: TextAlign.center,
                style: context.text.headlineSmall?.copyWith(color: Colors.white),
              ),
              Text(
                l10n.playerWelcomeBody,
                textAlign: TextAlign.center,
                style: context.text.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.72),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: [
                    ListenableBuilder(
                      listenable: services.library,
                      builder: (_, _) => services.library.songs.isEmpty
                          ? const SizedBox.shrink()
                          : FilledButton.icon(
                              onPressed: () => services.player.shuffleSongs(
                                services.library.songs,
                                source: MediaSource.songs,
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: Colors.black,
                              ),
                              icon: const AppIcon(
                                AppIcons.msShuffle,
                                size: 18,
                                color: Colors.black,
                              ),
                              label: Text(l10n.shuffleAll),
                            ),
                    ),
                    OutlinedButton(
                      onPressed: () => shell.showLibraryTab(HomeTab.songs.index),
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                      child: Text(l10n.playerWelcomeBrowse),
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
