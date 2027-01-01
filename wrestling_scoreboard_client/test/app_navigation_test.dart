import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wrestling_scoreboard_client/mocks/main.dart';
import 'package:wrestling_scoreboard_client/utils/package_info.dart';
import 'package:wrestling_scoreboard_client/view/screens/display/bout/scratch_bout_display.dart';
import 'package:wrestling_scoreboard_client/view/screens/display/event/match_display.dart';
import 'package:wrestling_scoreboard_client/view/screens/home/explore.dart';
import 'package:wrestling_scoreboard_client/view/screens/home/home.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/club_overview.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/scratch_bout_overview.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/team_match/team_match_overview.dart';

void main() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  PackageInfo.setMockInitialValues(
    appName: 'Wrestling Scoreboard Client',
    packageName: 'wrestling_scoreboard_client',
    version: '0.3.13',
    buildNumber: '0',
    buildSignature: '',
  );
  await initializePackageInfo();

  // The default test font is much wider than the actual one, and therefore overflows the displays.
  final fontLoader = FontLoader('Roboto');
  for (final style in ['Regular', 'Medium', 'Bold']) {
    final bytes = File('assets/fonts/google/Roboto-$style.ttf').readAsBytesSync();
    fontLoader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await fontLoader.load();

  final navigationBar = find.byType(BottomNavigationBar);

  Future<GoRouter> pumpApp(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(mockProviderScope);
    await tester.pumpAndSettle();
    return GoRouter.of(tester.element(navigationBar));
  }

  /// Screens may animate endlessly, so do not wait for them to settle.
  Future<void> pumpRoute(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  int selectedTab(WidgetTester tester) => tester.widget<BottomNavigationBar>(navigationBar).currentIndex;

  testWidgets('Opening an overview closes the displays', (tester) async {
    final router = await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.explore));
    await pumpRoute(tester);
    router.push('/${TeamMatchOverview.route}/1/${MatchDisplay.route}');
    await pumpRoute(tester);
    router.push('/${TeamMatchOverview.route}/2/${MatchDisplay.route}');
    await pumpRoute(tester);
    expect(find.byType(MatchDisplay), findsOneWidget);
    expect(navigationBar, findsNothing);

    router.push('/${ClubOverview.route}/1');
    await pumpRoute(tester);
    expect(find.byType(ClubOverview), findsOneWidget);
    expect(find.byType(MatchDisplay, skipOffstage: false), findsNothing);
    expect(selectedTab(tester), 1);

    await tester.tap(find.byType(BackButton));
    await pumpRoute(tester);
    expect(find.byType(Explore), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
  });

  testWidgets('Opening the overview, which the display was opened from, does not duplicate it', (tester) async {
    final router = await pumpApp(tester);
    router.push('/${ScratchBoutOverview.route}');
    await pumpRoute(tester);
    router.push('/${ScratchBoutOverview.route}/${ScratchBoutDisplay.route}');
    await pumpRoute(tester);

    router.push('/${ScratchBoutOverview.route}');
    await pumpRoute(tester);
    expect(find.byType(ScratchBoutDisplay, skipOffstage: false), findsNothing);
    expect(find.byType(ScratchBoutOverview, skipOffstage: false), findsOneWidget);
  });

  testWidgets('Scratch bout display shares its providers with the overview', (tester) async {
    final router = await pumpApp(tester);
    router.push('/${ScratchBoutOverview.route}');
    await pumpRoute(tester);
    expect(find.byType(ScratchBoutOverview), findsOneWidget);
    expect(navigationBar, findsOneWidget);
    final overviewContainer = ProviderScope.containerOf(tester.element(find.byType(ScratchBoutOverview)));

    router.push('/${ScratchBoutOverview.route}/${ScratchBoutDisplay.route}');
    await pumpRoute(tester);
    expect(find.byType(ScratchBoutDisplay), findsOneWidget);
    expect(navigationBar, findsNothing);
    // Both need to share their providers to receive the updates of each other.
    expect(ProviderScope.containerOf(tester.element(find.byType(ScratchBoutDisplay))), same(overviewContainer));

    router.pop();
    await pumpRoute(tester);
    expect(navigationBar, findsOneWidget);
  });

  testWidgets('Tabs keep their last opened page', (tester) async {
    final router = await pumpApp(tester);
    router.push('/${ClubOverview.route}/1');
    await pumpRoute(tester);
    const editPage = Key('edit');
    Navigator.of(
      tester.element(find.byType(ClubOverview)),
    ).push(MaterialPageRoute(builder: (context) => const Scaffold(key: editPage)));
    await pumpRoute(tester);

    await tester.tap(find.byIcon(Icons.explore));
    await pumpRoute(tester);
    expect(find.byType(Explore), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
    expect(find.byKey(editPage), findsNothing);

    await tester.tap(find.byIcon(Icons.home));
    await pumpRoute(tester);
    expect(find.byKey(editPage), findsOneWidget);

    // Tapping the current tab returns to its start page, and also closes pages unknown to the router.
    await tester.tap(find.byIcon(Icons.home));
    await pumpRoute(tester);
    expect(find.byKey(editPage, skipOffstage: false), findsNothing);
    expect(find.byType(Home), findsOneWidget);
    expect(find.byType(ClubOverview, skipOffstage: false), findsNothing);
  });
}
