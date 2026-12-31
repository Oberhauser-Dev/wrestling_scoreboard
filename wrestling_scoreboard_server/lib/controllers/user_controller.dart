import 'dart:convert';

import 'package:postgres/postgres.dart' as psql;
import 'package:shelf/shelf.dart';
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/exceptions.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/websocket_handler.dart';
import 'package:wrestling_scoreboard_server/services/access_control.dart';
import 'package:wrestling_scoreboard_server/services/mail.dart';

User parseAndCheckUser(String message) {
  User user;
  try {
    user = User.fromJson(jsonDecode(message));
  } catch (e) {
    // Only parsing can fail here, e.g. by invalid JSON or missing attributes.
    throw InvalidParameterException('The body is no valid ${User.cTableName}: $e');
  }
  if (!User.isValidUsername(user.username)) {
    throw InvalidParameterException('Username not valid: ${user.username}');
  }
  if (user.email != null && !User.isValidEmail(user.email!)) {
    throw InvalidParameterException('Email address not valid: ${user.email}');
  }
  user = user.copyWith(
    // Only allow lowercase usernames to be registered, to avoid confusion with other accounts.
    username: user.username.toLowerCase(),
    email: user.email?.toLowerCase(),
  );
  if (supportEmail && user.email == null) {
    throw InvalidParameterException('User ${user.username} must provide an email');
  }
  return user;
}

/// Admins must not delete their own account, regardless of the route.
const deleteOwnAdminAccountMessage = '''As admin you cannot delete your own account.
This prevents accidentally excluding access to the system.
Ask another admin to remove you.''';

class SecuredUserController extends ShelfController<SecuredUser> {
  static final SecuredUserController _singleton = SecuredUserController._internal();

  factory SecuredUserController() {
    return _singleton;
  }

  SecuredUserController._internal() : super();

  // The handlers are overridden, so that no entry point of this controller exposes credentials:
  // accounts are only received and sent as [User].

  /// The accounts of all users as [User], so that global and scoped admins can grant them permissions.
  @override
  Future<Response> getRequestMany(Request request, AccessControl access) async {
    await access.checkAnyAdmin();
    final users = await getMany(obfuscate: false);
    return Response.ok(jsonEncode(users.map((user) => user.toUser()).toList()));
  }

  /// A single account as [User] for global and scoped admins, like the list of all accounts.
  @override
  Future<Response> getRequestSingle(Request request, AccessControl access, String id) async {
    await access.checkAnyAdmin();
    final user = await getSingle(int.parse(id), obfuscate: false);
    return Response.ok(jsonEncode(user.toUser()));
  }

  /// Creates an account as admin, received as [User] with its password.
  @override
  Future<Response> postRequestSingle(Request request, AccessControl access) async {
    await access.checkGlobal(controllerPrivilege);
    final user = parseAndCheckUser(await request.readAsString());
    if (user.id != null) throw InvalidParameterException('A new account must not have an id, update it via PUT');
    final id = await createSingle(user.toSecuredUser());
    _broadcastUsers();
    return Response.ok(jsonEncode(id));
  }

  /// Updates an account as admin, received as [User]. The password cannot be changed.
  @override
  Future<Response> putRequestSingle(Request request, AccessControl access, String id) async {
    await access.checkGlobal(controllerPrivilege);
    final user = parseAndCheckUser(await request.readAsString());
    if (user.id != int.parse(id)) {
      throw InvalidParameterException('The id ${user.id} of the body does not match the id $id of the route');
    }
    final existingSecuredUser = await getSingle(user.id!, obfuscate: false);
    final needsEmailVerification = supportEmail && user.email != existingSecuredUser.email;
    // Only take what admins can edit, as clients never receive the credentials, which would be lost otherwise.
    SecuredUser securedUser = existingSecuredUser.copyWith(
      username: user.username,
      email: user.email,
      person: user.person,
    );
    await updateSingle(securedUser);
    if (needsEmailVerification) {
      securedUser = await generateVerificationCode(securedUser);
      await updateSingle(securedUser);
      await sendVerificationEmail(securedUser);
    }
    _broadcastUser(securedUser.id!);
    return Response.ok(jsonEncode(securedUser.id));
  }

  /// Deletes an account as admin, except the own one.
  @override
  Future<Response> deleteRequestSingle(Request request, AccessControl access, String id) async {
    await access.checkGlobal(controllerPrivilege);
    final userId = int.parse(id);
    if (userId == access.checkSignedIn().id) throw InvalidParameterException(deleteOwnAdminAccountMessage);
    await deleteSingle(userId);
    _broadcastUsers();
    return Response.ok(jsonEncode(true));
  }

  /// Sends the account to admins, but only without credentials.
  void _broadcastUser(int id) => broadcastUpdateSingle<User>(
    (obfuscate) async => (await getSingle(id, obfuscate: obfuscate)).toUser(),
    id: id,
    controller: this,
  );

  /// Sends all accounts to admins, but only without credentials.
  void _broadcastUsers() => broadcastUpdateMany<User>(
    (obfuscate) async => (await getMany(obfuscate: obfuscate)).map((user) => user.toUser()).toList(),
    controller: this,
  );

  @override
  Future<int> createSingle(SecuredUser dataObject) async {
    dataObject = dataObject.copyWith(createdAt: DateTime.now());
    if (supportEmail) {
      dataObject = await generateVerificationCode(dataObject);
      final id = await super.createSingle(dataObject);
      await sendWelcomeEmail(dataObject);
      return id;
    } else {
      return super.createSingle(dataObject);
    }
  }

  /// Used to update the user for oneself
  Future<SecuredUser> updateSingleReturn(SecuredUser dataObject) async {
    final existingSecuredUser = await getSingle(dataObject.id!, obfuscate: false);

    final needsEmailVerification = supportEmail && dataObject.email != existingSecuredUser.email;

    dataObject = existingSecuredUser.copyWith(
      username: dataObject.username,
      email: dataObject.email,
      person: dataObject.person,
      passwordHash: dataObject.passwordHash ?? existingSecuredUser.passwordHash,
      salt: dataObject.salt ?? existingSecuredUser.salt,
      isEmailVerified: needsEmailVerification ? false : existingSecuredUser.isEmailVerified,
      // createdAt: Do not allow to set the createdAt property.
      // emailVerificationCode: Do not allow to set the emailVerificationCode property.
      // emailVerificationCodeExpirationDate: Do not allow to change.
    );
    await updateSingle(dataObject);
    if (needsEmailVerification) {
      dataObject = await generateVerificationCode(dataObject);
      await updateSingle(dataObject);
      await sendVerificationEmail(dataObject);
    }
    return dataObject;
  }

  @override
  Future<void> deleteSingle(int id) async {
    final existingSecuredUser = await getSingle(id, obfuscate: false);
    await super.deleteSingle(id);
    if (supportEmail) await sendAccountDeletionEmail(existingSecuredUser);
  }

  Future<SecuredUser?> getSingleByUsername(String username) async {
    final many = await getMany(
      conditions: ['username = @username'],
      substitutionValues: {'username': username.toLowerCase()},
      obfuscate: false,
    );
    return many.zeroOrOne;
  }

  Future<SecuredUser?> getSingleByEmail(String email) async {
    final many = await getMany(
      conditions: ['email = @email'],
      substitutionValues: {'email': email.toLowerCase()},
      obfuscate: false,
    );
    return many.zeroOrOne;
  }

  final _random = MockableRandom.secure();

  Future<SecuredUser> generateVerificationCode(SecuredUser securedUser) async {
    // 7 is the biggest value in RFC 4648 base32
    final verificationCode = encodeBase32(_random.nextInt(decodeBase32('777777'))).padLeft(6, '0');
    securedUser = securedUser.copyWith(
      isEmailVerified: false,
      emailVerificationCode: verificationCode,
      emailVerificationCodeExpirationDate: MockableDateTime.now().add(Duration(minutes: 30)),
    );
    return securedUser;
  }

  Future<void> sendWelcomeEmail(SecuredUser securedUser) async {
    if (securedUser.email == null) return;
    await sendMail(
      recipient: securedUser.email!,
      subject: 'Welcome to Wrestling Scoreboard',
      body:
          '''
<p>Dear <strong>${securedUser.username}</strong>,</p>
<p>Welcome aboard! We're excited to have you using <strong>Wrestling Scoreboard</strong>.</p>
<p>Please confirm your email address in your application.
 <br>Go to your Profile and click "Verify Email".
 <br>Enter the verification code below:
</p>
<p style="text-align: center; margin: 30px 0;"><code>${securedUser.emailVerificationCode}</code></p>
''',
    );
  }

  Future<void> sendVerificationEmail(SecuredUser securedUser) async {
    if (securedUser.email == null) return;
    await sendMail(
      recipient: securedUser.email!,
      subject: 'Email verification code for Wrestling Scoreboard',
      body:
          '''
<p>Dear <strong>${securedUser.username}</strong>,</p>
<p>We received a request to generate a verification for your <strong>Wrestling Scoreboard</strong> account.</p>
<p>Please login with your username and verification code:</p>
<p style="text-align: center; margin: 30px 0;"><code>${securedUser.emailVerificationCode}</code></p>
<p>You are advised to use a password and change it, if necessary.</p>
''',
    );
  }

  Future<void> sendAccountDeletionEmail(SecuredUser securedUser) async {
    if (securedUser.email == null) return;
    await sendMail(
      recipient: securedUser.email!,
      subject: 'Account deleted for Wrestling Scoreboard',
      body:
          '''
<p>Dear <strong>${securedUser.username}</strong>,</p>
<p>Your account for <strong>Wrestling Scoreboard</strong> was deleted.</p>
<p>This cannot be undone. Please create a new account if you want to rejoin.</p>
''',
    );
  }

  @override
  Map<String, psql.Type?> getPostgresDataTypes() {
    return {'password_hash': psql.Type.byteArray, 'email_verification_code_expiration_date': psql.Type.timestampTz};
  }

  @override
  UserPrivilege get controllerPrivilege => UserPrivilege.admin;
}
