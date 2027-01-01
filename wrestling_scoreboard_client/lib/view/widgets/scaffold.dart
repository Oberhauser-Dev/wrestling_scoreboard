import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wrestling_scoreboard_client/localization/build_context.dart';
import 'package:wrestling_scoreboard_client/platform/interface.dart';
import 'package:wrestling_scoreboard_client/provider/app_state_provider.dart';
import 'package:wrestling_scoreboard_client/provider/local_preferences_provider.dart';
import 'package:wrestling_scoreboard_client/utils/io.dart';
import 'package:wrestling_scoreboard_client/view/utils.dart';
import 'package:wrestling_scoreboard_client/view/widgets/loading_builder.dart';
import 'package:wrestling_scoreboard_client/view/widgets/responsive_container.dart';

class PreferredSizeImpl extends StatelessWidget implements PreferredSizeWidget {
  final Widget child;
  @override
  final Size preferredSize;

  const PreferredSizeImpl({super.key, required this.child, required this.preferredSize});

  @override
  Widget build(BuildContext context) {
    return child;
  }
}

class WindowStateScaffold extends ConsumerWidget {
  const WindowStateScaffold({
    super.key,
    this.appBarTitle,
    this.appBarBottom,
    required this.body,
    this.actions,
    this.hideAppBarOnFullscreen = false,
  });

  final Widget? appBarTitle;
  final PreferredSizeWidget? appBarBottom;
  final bool hideAppBarOnFullscreen;
  final Widget body;
  final List<ResponsiveScaffoldActionItemBuilder>? actions;

  /// Whether there is a page below the one of the [context], also considering the parent navigators.
  ///
  /// In contrast to `context.canPop()`, this doesn't depend on the currently visible page. So it is also correct for
  /// pages, which are rebuilt in the background, e.g. in an inactive tab.
  // FIXME: For a scratch bout the route is nested in a ShellRoute, which does hide the back button.
  // https://github.com/flutter/flutter/issues/144687
  static bool _hasPreviousPage(BuildContext context) {
    var route = ModalRoute.of(context);
    while (route != null) {
      if (!route.isFirst) return true;
      final navigator = route.navigator;
      route = navigator == null ? null : ModalRoute.of(navigator.context);
    }
    return false;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localizations = context.l10n;
    final alwaysShowAppBar = !hideAppBarOnFullscreen || isMobile;
    return LoadingBuilder<String?>(
      future: ref.watch(webClientUrlProvider),
      builder: (BuildContext context, String? webClientUrl) {
        return LoadingBuilder<WindowState>(
          future: ref.watch(windowStateProvider),
          builder: (BuildContext context, WindowState data) {
            final hideAppBar = data == WindowState.fullscreen;
            final appBar = AppBar(
              leading: _hasPreviousPage(context) ? BackButton(onPressed: () => Navigator.of(context).pop()) : null,
              title: appBarTitle,
              bottom: appBarBottom,
              actions: [
                ResponsiveScaffoldActions(
                  actionContents: [
                    ...?actions,
                    if (webClientUrl != null && !kIsWeb)
                      DefaultResponsiveScaffoldActionItem(
                        icon: const Icon(Icons.share),
                        onTap: () async {
                          final shareUrl = Uri.parse(webClientUrl + GoRouterState.of(context).matchedLocation);
                          await shareFileUri(shareUrl);
                        },
                        label: localizations.share,
                      ),
                    if (isOnDesktop)
                      DefaultResponsiveScaffoldActionItem(
                        icon: data.isFullscreen() ? const Icon(Icons.fullscreen_exit) : const Icon(Icons.fullscreen),
                        onTap: () => ref.read(windowStateProvider.notifier).requestToggleFullScreen(),
                        label: localizations.toggleFullscreen,
                      ),
                  ],
                ),
              ],
            );
            if (alwaysShowAppBar) {
              return Scaffold(appBar: appBar, body: body);
            }
            return Stack(
              alignment: AlignmentDirectional.topStart,
              children: [
                Scaffold(
                  appBar: hideAppBar
                      ? null
                      : PreferredSizeImpl(
                          preferredSize: const Size.fromHeight(kToolbarHeight),
                          child: MouseRegion(
                            onEnter: (event) async {
                              if (data == WindowState.fullscreenAppbar) {
                                // Also call onEnter, to ensure AppBar is not disappearing when exiting and entering it again.
                                await ref.read(windowStateProvider.notifier).setFullscreenState(showAppbar: true);
                              }
                            },
                            onExit: (event) async {
                              if (data == WindowState.fullscreenAppbar) {
                                await ref.read(windowStateProvider.notifier).setFullscreenState(showAppbar: false);
                              }
                            },
                            child: appBar,
                          ),
                        ),
                  body: body,
                ),
                if (hideAppBar)
                  // Add a one pixel trigger at the top of the screen.
                  // Must be on the bottom of the stack, to register mouse inputs
                  MouseRegion(
                    cursor: SystemMouseCursors.allScroll,
                    child: Container(height: 1),
                    onEnter: (event) async {
                      await ref.read(windowStateProvider.notifier).setFullscreenState(showAppbar: true);
                    },
                    // On Exit is called via the AppBar, to ensure AppBar is not disappearing, if still pointing to it.
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
