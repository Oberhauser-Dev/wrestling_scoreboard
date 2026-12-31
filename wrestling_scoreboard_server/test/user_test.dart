import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:test/test.dart';
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/user_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/user_permission_controller.dart';
import 'package:wrestling_scoreboard_server/server.dart' as server;
import 'package:wrestling_scoreboard_server/services/postgres_db.dart';

import 'common.dart';

void main() {
  group('User', () {
    const verificationCode = 'ABC123';

    late PostgresDb db;
    late HttpServer instance;
    late String apiUrl;
    late Map<String, String> adminHeaders;
    late SecuredUser private;

    setUp(() async {
      db = PostgresDb();
      await db.open();
      await db.reset();

      private = await SecuredUserController().createSingleReturn(
        User(
          username: 'private',
          password: 'private',
          email: 'private@example.com',
          createdAt: DateTime(2024),
        ).toSecuredUser(),
      );
      private = private.copyWith(
        emailVerificationCode: verificationCode,
        emailVerificationCodeExpirationDate: DateTime.now().add(const Duration(hours: 1)),
      );
      await SecuredUserController().updateSingle(private);

      instance = await server.init();
      apiUrl = 'http://${instance.address.address}:${instance.port}/api';
      adminHeaders = await getAuthHeaders(apiUrl);
    });

    tearDown(() async {
      await instance.close(force: true);
      await db.close();
    });

    /// Both the names of the JSON properties and of the columns of raw data.
    const secrets = [
      'passwordHash',
      'password_hash',
      'salt',
      'emailVerificationCode',
      'email_verification_code',
      verificationCode,
    ];

    void expectNoSecrets(String body, {String? reason}) {
      for (final secret in secrets) {
        expect(body, isNot(contains(secret)), reason: '$reason: $secret');
      }
    }

    test('Only admins can change accounts', () async {
      final writer = await createUser('writer');
      await UserPermissionController().createSingle(
        UserPermission(user: writer, privilege: UserPrivilege.write, isGlobal: true),
      );
      final writerHeaders = await getAuthHeaders(apiUrl, username: 'writer', password: 'writer');
      final created = User(username: 'other', password: 'other', createdAt: DateTime(2024));
      final updated = private.toUser().copyWith(username: 'changed');
      for (final (headers, statusCode) in [(<String, String>{}, 401), (writerHeaders, 403)]) {
        for (final user in [created, updated]) {
          final res = await postOrPut('$apiUrl/user', user, headers: headers);
          expect(res.statusCode, statusCode, reason: user.username);
        }
        final res = await http.delete(Uri.parse('$apiUrl/user/${private.id}'), headers: headers);
        expect(res.statusCode, statusCode);
      }
      expect(await SecuredUserController().getSingleByUsername('other'), isNull);
      expect((await SecuredUserController().getSingle(private.id!, obfuscate: false)).username, 'private');

      // Admins can.
      final res = await http.delete(Uri.parse('$apiUrl/user/${private.id}'), headers: adminHeaders);
      expect(res.statusCode, 200, reason: res.body);
      expect(await SecuredUserController().getSingleByUsername('private'), isNull);
    });

    test('Admins cannot delete their own account', () async {
      final admin = (await SecuredUserController().getSingleByUsername('admin'))!;
      for (final path in ['user/${admin.id}', 'auth/user']) {
        final res = await http.delete(Uri.parse('$apiUrl/$path'), headers: adminHeaders);
        expect(res.statusCode, 400, reason: path);
        expect(res.body, contains('cannot delete your own account'), reason: path);
      }
      expect(await SecuredUserController().getSingleByUsername('admin'), isNotNull);
    });

    test('Changing the own account requires to sign in', () async {
      final url = Uri.parse('$apiUrl/auth/user');
      final updated = private.toUser().copyWith(username: 'changed');
      expect((await http.put(url, body: jsonEncode(updated))).statusCode, 401);
      expect((await http.delete(url)).statusCode, 401);
      expect((await SecuredUserController().getSingle(private.id!, obfuscate: false)).username, 'private');
    });

    test('Credentials never leave the server', () async {
      final adminSocket = await WebSocket.connect('${apiUrl.replaceFirst('http', 'ws').replaceFirst('/api', '')}/ws');
      final messages = <String>[];
      adminSocket.listen((message) => messages.add(message as String));
      adminSocket.add(jsonEncode(adminHeaders));
      await Future.delayed(const Duration(milliseconds: 500));

      final privateHeaders = await getAuthHeaders(apiUrl, username: 'private', password: 'private');
      for (final (path, headers) in [
        ('users', adminHeaders),
        ('user/${private.id}', adminHeaders),
        ('auth/user', privateHeaders),
      ]) {
        final res = await http.get(Uri.parse('$apiUrl/$path'), headers: headers);
        expect(res.statusCode, 200, reason: path);
        expect(res.body, contains('private'), reason: path);
        expectNoSecrets(res.body, reason: path);
      }

      // Accounts are never exposed as secured users.
      for (final path in ['secured_users', 'secured_user/${private.id}']) {
        expect((await http.get(Uri.parse('$apiUrl/$path'), headers: adminHeaders)).statusCode, 404, reason: path);
      }

      // Edit the account as admin, as the client would do: with the data it received.
      final received = User.fromJson(
        jsonDecode((await http.get(Uri.parse('$apiUrl/user/${private.id}'), headers: adminHeaders)).body),
      );
      final res = await postOrPut('$apiUrl/user', received.copyWith(username: 'renamed'), headers: adminHeaders);
      expect(res.statusCode, 200, reason: res.body);
      await Future.delayed(const Duration(milliseconds: 500));

      // The credentials are kept, although the client did not send them.
      final saved = await SecuredUserController().getSingle(private.id!, obfuscate: false);
      expect(saved.username, 'renamed');
      expect(saved.passwordHash, private.passwordHash);
      expect(saved.salt, private.salt);
      expect(saved.emailVerificationCode, verificationCode);
      final signedIn = await getAuthHeaders(apiUrl, username: 'renamed', password: 'private');
      expect((await http.get(Uri.parse('$apiUrl/auth/user'), headers: signedIn)).statusCode, 200);

      expect(messages, isNotEmpty);
      for (final message in messages) {
        expectNoSecrets(message, reason: 'broadcast');
      }
      await adminSocket.close();
    });

    test('Failed changes of accounts do not reveal credentials', () async {
      // The username of the admin is already taken.
      final created = User(username: 'admin', password: 'other', createdAt: DateTime(2024));
      final updated = private.toUser().copyWith(username: 'admin');
      final privateHeaders = await getAuthHeaders(apiUrl, username: 'private', password: 'private');
      for (final (path, user, headers) in [
        ('user', created, adminHeaders),
        ('user', updated, adminHeaders),
        ('auth/user', updated, privateHeaders),
      ]) {
        final res = path == 'auth/user'
            ? await http.put(Uri.parse('$apiUrl/$path'), headers: headers, body: jsonEncode(user))
            : await postOrPut('$apiUrl/$path', user, headers: headers);
        expect(res.statusCode, 400, reason: '$path: ${res.body}');
        // Only the names of the columns are mentioned, but not their values.
        for (final secret in [private.passwordHash.toString(), private.salt!, verificationCode]) {
          expect(res.body, isNot(contains(secret)), reason: path);
        }
      }
    });
  });
}
