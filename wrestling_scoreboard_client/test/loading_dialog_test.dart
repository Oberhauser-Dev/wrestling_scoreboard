import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wrestling_scoreboard_client/l10n/app_localizations.dart';
import 'package:wrestling_scoreboard_client/view/widgets/dialogs.dart';

void main() {
  for (final isCancelled in [false, true]) {
    testWidgets('Loading keeps the page below open, if it is ${isCancelled ? 'cancelled' : 'completed'}', (
      tester,
    ) async {
      final completer = Completer<void>();
      late Future<bool> result;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Text('home'),
        ),
      );
      unawaited(
        tester
            .state<NavigatorState>(find.byType(Navigator))
            .push(
              MaterialPageRoute<void>(
                builder: (context) => TextButton(
                  onPressed: () => result = showLoadingDialog(
                    context: context,
                    showSuccess: false,
                    runAsync: () => completer.future,
                  ),
                  child: const Text('page'),
                ),
              ),
            ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('page'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      if (isCancelled) {
        await tester.tap(find.descendant(of: find.byType(CancelDialog), matching: find.byType(TextButton)));
        await tester.pumpAndSettle();
      }
      completer.complete();
      await tester.pumpAndSettle();
      expect(await result, !isCancelled);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('page'), findsOneWidget);
    });
  }
}
