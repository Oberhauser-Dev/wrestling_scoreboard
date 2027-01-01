import 'package:material_ui/material_ui.dart';
import 'package:wrestling_scoreboard_client/localization/build_context.dart';
import 'package:go_router/go_router.dart';

/// Wraps the [navigationShell] with the bottom navigation bar.
class AppNavigation extends StatelessWidget {
  /// Contains a separate navigator for each tab, so that the tabs keep their state.
  final StatefulNavigationShell navigationShell;

  const AppNavigation({super.key, required this.navigationShell});

  void _onItemTapped(int index) {
    final isCurrentTab = index == navigationShell.currentIndex;
    if (isCurrentTab) {
      // Routes without a page (e.g. edit screens) are unknown to the router and would stay on top of the start page.
      final navigatorKey = navigationShell.route.branches[index].navigatorKey;
      navigatorKey.currentState?.popUntil((route) => route.settings is Page);
    }
    // Return to the start page, when tapping the current tab, otherwise restore the last state of the tab.
    navigationShell.goBranch(index, initialLocation: isCurrentTab);
  }

  @override
  Widget build(BuildContext context) {
    final localizations = context.l10n;
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        items: <BottomNavigationBarItem>[
          BottomNavigationBarItem(icon: const Icon(Icons.home), label: localizations.start),
          BottomNavigationBarItem(icon: const Icon(Icons.explore), label: localizations.explore),
          BottomNavigationBarItem(icon: const Icon(Icons.more_horiz), label: localizations.more),
        ],
        currentIndex: navigationShell.currentIndex,
        onTap: _onItemTapped,
      ),
    );
  }
}
