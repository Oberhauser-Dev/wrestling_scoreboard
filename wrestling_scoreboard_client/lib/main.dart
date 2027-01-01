import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';
import 'package:logging/logging.dart';
import 'package:wrestling_scoreboard_client/app.dart';
import 'package:wrestling_scoreboard_client/mocks/main.dart';
import 'package:wrestling_scoreboard_client/platform/desktop.dart';
import 'package:wrestling_scoreboard_client/services/network/remote/rest.dart';
import 'package:wrestling_scoreboard_client/utils/environment.dart';
import 'package:wrestling_scoreboard_client/utils/package_info.dart';
import 'package:wrestling_scoreboard_client/view/utils.dart';
import 'package:wrestling_scoreboard_common/common.dart';

final defaultProviderScope = ProviderScope(
  retry: (int retryCount, Object error) {
    // ignores [ProviderException]s (which happens when a provider rethrows the error of another provider)
    // ignores [Error]s (which are generally programming errors)
    if (error is ProviderException || error is Error) return null;
    // ignores [RestException]s with status code 400 (which means the user has a wrong configuration)
    // or 404 (which means the entity does not exist)
    if (error is RestException && const {400, 404}.contains(error.response.statusCode)) return null;
    return getRetryDuration(retryCount);
  },
  child: WrestlingScoreboardApp(),
);

void main() async {
  Logger.root.level = Level.INFO;
  Logger.root.onRecord.listen((record) {
    debugPrint(record.formatted);
  });
  if (!kDebugMode) {
    FlutterError.onError = (FlutterErrorDetails details) {
      if (!details.silent) {
        Logger.root.shout('Framework caught an error', details.exception, details.stack);
      }
    };
    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      Logger.root.shout('Uncaught asynchronous error', error, stack);
      return true;
    };
  }

  // Use [HashUrlStrategy] by default to support Single Page Application without configuring the server.
  if (Env.usePathUrlStrategy.fromBool()) {
    usePathUrlStrategy();
  }

  // Add this option to provide a way to stack pages indefinitely with `context.push`.
  // The back button on the browser then behaves the same as the back button in the app.
  // This comes with the price that URLs may not reflect the current stack on deep links (pasted links).
  // The correct way would be to add all possible sub-routes of a base route.
  GoRouter.optionURLReflectsImperativeAPIs = true;

  if (isDesktop) enableDesktopWindowing();
  WidgetsFlutterBinding.ensureInitialized();
  await initializePackageInfo();

  for (var fileName in ['Roboto-LICENSE.txt']) {
    LicenseRegistry.addLicense(() async* {
      final license = await rootBundle.loadString('assets/fonts/google/$fileName');
      yield LicenseEntryWithLineBreaks(['google_fonts'], license);
    });
  }

  final app = Env.appEnvironment.fromString() == 'mock' ? mockProviderScope : defaultProviderScope;
  if (isDesktop) {
    runDesktopApp(app, title: 'Wrestling Scoreboard', size: const Size(1280, 720));
  } else {
    runApp(app);
  }
}
