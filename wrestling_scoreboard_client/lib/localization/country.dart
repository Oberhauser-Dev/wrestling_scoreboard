import 'package:country/country.dart';
import 'package:flutter/widgets.dart';

extension CountryLocalization on Country {
  /// The name of the country in the current language. Falls back to English.
  String localize(BuildContext context) =>
      isoShortNameByLocale[Localizations.localeOf(context).languageCode] ?? isoShortName;

  /// The names of the country in its official languages, as far as they are known.
  /// Some languages are only available by region, e.g. `zh_CN`.
  Iterable<String> get nativeNames => languagesOfficial
      .map((language) => isoShortNameByLocale['${language}_$alpha2'] ?? isoShortNameByLocale[language])
      .nonNulls;

  /// The localized name along with the one in the first official language, if it differs, e.g. `Türkei | Türkiye`.
  String localizeWithNativeName(BuildContext context) => {localize(context), ?nativeNames.firstOrNull}.join(' | ');

  /// Whether the [filter] matches a localized, native or English name, the nationality, an alias or a code of the country.
  bool matches(BuildContext context, String filter) {
    filter = filter.trim().toLowerCase();
    return [
      localize(context),
      ...nativeNames,
      isoShortName,
      ?nationality,
      ...unofficialNames,
      alpha3,
      ?ioc,
    ].any((name) => name.toLowerCase().contains(filter));
  }

  /// Compares the localized names, while sorting German umlauts along with their base letter.
  int compareLocalizedTo(BuildContext context, Country other) =>
      _sortKey(localize(context)).compareTo(_sortKey(other.localize(context)));

  static String _sortKey(String name) =>
      name.toLowerCase().replaceAll('ä', 'a').replaceAll('ö', 'o').replaceAll('ü', 'u');
}
