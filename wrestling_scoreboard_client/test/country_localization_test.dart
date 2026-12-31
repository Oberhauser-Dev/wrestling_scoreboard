import 'package:country/country.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wrestling_scoreboard_client/l10n/app_localizations.dart';
import 'package:wrestling_scoreboard_client/localization/country.dart';

void main() {
  Future<BuildContext> pumpWithLocale(WidgetTester tester, String languageCode) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(languageCode),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    return context;
  }

  testWidgets('Shows countries in the current language', (WidgetTester tester) async {
    expect(Countries.deu.localize(await pumpWithLocale(tester, 'de')), 'Deutschland');
    expect(Countries.deu.localize(await pumpWithLocale(tester, 'en')), 'Germany');
  });

  testWidgets('Shows the native name only if it differs', (WidgetTester tester) async {
    final context = await pumpWithLocale(tester, 'de');
    expect(Countries.tur.localizeWithNativeName(context), 'Türkei | Türkiye');
    expect(Countries.chn.localizeWithNativeName(context), 'China | 中国');
    expect(Countries.aut.localizeWithNativeName(context), 'Österreich');
    // Has no official language.
    expect(Countries.ata.localizeWithNativeName(context), 'Antarktis');
  });

  testWidgets('Finds countries by localized and English names, nationality and codes', (WidgetTester tester) async {
    final context = await pumpWithLocale(tester, 'de');
    for (final filter in ['Deutsch', 'deutschland ', 'Germany', 'German', 'DEU', 'GER']) {
      expect(Countries.deu.matches(context, filter), isTrue, reason: filter);
    }
    expect(Countries.tur.matches(context, 'türkiye'), isTrue);
    expect(Countries.che.matches(context, 'Suisse'), isTrue);
    expect(Countries.deu.matches(context, 'Österreich'), isFalse);
    expect(Countries.aut.matches(context, 'österr'), isTrue);
  });

  testWidgets('Sorts umlauts along with their base letter', (WidgetTester tester) async {
    final context = await pumpWithLocale(tester, 'de');
    final sorted = [Countries.pol, Countries.aut, Countries.nor]..sort((a, b) => a.compareLocalizedTo(context, b));
    expect(sorted, [Countries.nor, Countries.aut, Countries.pol]);
  });
}
