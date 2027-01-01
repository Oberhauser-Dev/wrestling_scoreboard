// Copyright (c) 2021, the Dart project authors. Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'dart:io';

import 'package:logging/logging.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart' as shelf_router;
import 'package:shelf_static/shelf_static.dart' as shelf_static;
import 'package:timezone/data/latest.dart' as tz;
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/websocket_handler.dart';
import 'package:wrestling_scoreboard_server/controllers/image_controller.dart';
import 'package:wrestling_scoreboard_server/middleware/cors.dart';
import 'package:wrestling_scoreboard_server/middleware/logging.dart';
import 'package:wrestling_scoreboard_server/routes/api_route.dart';
import 'package:wrestling_scoreboard_server/services/base_dir.dart';
import 'package:wrestling_scoreboard_server/services/environment.dart';
import 'package:wrestling_scoreboard_server/services/postgres_db.dart';
import 'package:wrestling_scoreboard_server/services/pubspec.dart';

bool _isLoggingInitialized = false;

void initLogging() {
  if (_isLoggingInitialized) return;
  _isLoggingInitialized = true;
  Logger.root.level = env.logLevel ?? Level.INFO;
  Logger.root.onRecord.listen((record) => print(record.formatted));
}

Future<HttpServer> init() async {
  initLogging();

  tz.initializeTimeZones();

  // If the "PORT" environment variable is set, listen to it. Otherwise, 8080.
  // https://cloud.google.com/run/docs/reference/container-contract#port
  final port = env.port ?? 8080;

  // Must open the database before initializing any routes.
  final db = PostgresDb();
  await db.open();
  await db.migrate();

  await ImageController().deleteUnused();

  final webSocketLog = Logger('Websocket');

  // Router instance to handler requests.
  final router = shelf_router.Router()
    ..mount('/api', ApiRoute().pipeline)
    ..mount('/ws', (Request request) {
      try {
        return websocketHandler(request);
      } on HijackException {
        // Expected to throw on every successful websocket upgrade: the request is hijacked and handled silently by shelf_io:
        // https://pub.dev/documentation/shelf/latest/shelf_io/handleRequest.html
        // Caught here to bypass the logging of the error in the general catch block.
        rethrow;
      } catch (error, stackTrace) {
        webSocketLog.severe('Error thrown by Websocket Handler handler.', error, stackTrace);
        return Response.internalServerError();
      }
    })
    ..mount('/about', (Request request) async {
      final pubspec = await parsePubspec();
      return Response.ok('''
    Name: ${pubspec.name}
    Description: ${pubspec.description}
    Version: ${pubspec.version}
    ''');
    });

  // Serve files from the file system.
  final staticHandler = shelf_static.createStaticHandler(resolvePath('public'), defaultDocument: 'index.html');

  // See https://pub.dev/documentation/shelf/latest/shelf/Cascade-class.html
  final cascade = Cascade()
      // First, serve files from the 'public' directory
      .add(staticHandler)
      // If a corresponding file is not found, send requests to a `Router`
      .add(router.call);

  final serverLog = Logger('Server');

  // See https://pub.dev/documentation/shelf/latest/shelf/Pipeline-class.html
  final pipeline = Pipeline().addMiddleware(corsConfig).addMiddleware(loggingConfig).addHandler(cascade.handler);

  // See https://pub.dev/documentation/shelf/latest/shelf_io/serve.html
  final server = await shelf_io.serve(
    pipeline,
    env.host ?? InternetAddress.anyIPv4, // Allows external connections
    port,
  );

  final serverOrigin = 'http://${server.address.host}:${server.port}';
  serverLog.info('\n\n############## Server started at ${DateTime.now().toIso8601String()} ###########\n');
  serverLog.info('Serving at $serverOrigin');
  serverLog.info('Serving API at $serverOrigin/api');
  serverLog.info('Serving Websocket at ws://${server.address.host}:${server.port}/ws');

  return server;
}
