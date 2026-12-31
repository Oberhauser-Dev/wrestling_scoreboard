// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(UserNotifier)
final userProvider = UserNotifierProvider._();

final class UserNotifierProvider extends $NotifierProvider<UserNotifier, Raw<Future<User?>>> {
  UserNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'userProvider',
        isAutoDispose: false,
        dependencies: <ProviderOrFamily>[dataManagerProvider],
        $allTransitiveDependencies: <ProviderOrFamily>[UserNotifierProvider.$allTransitiveDependencies0],
      );

  static final $allTransitiveDependencies0 = dataManagerProvider;

  @override
  String debugGetCreateSourceHash() => _$userNotifierHash();

  @$internal
  @override
  UserNotifier create() => UserNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Raw<Future<User?>> value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<Raw<Future<User?>>>(value));
  }
}

String _$userNotifierHash() => r'62ec3741f5b6df50a18c93439710469909ee73eb';

abstract class _$UserNotifier extends $Notifier<Raw<Future<User?>>> {
  Raw<Future<User?>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Raw<Future<User?>>, Raw<Future<User?>>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Raw<Future<User?>>, Raw<Future<User?>>>,
              Raw<Future<User?>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The global and scoped permissions of the signed in user.
/// They are cached, so changes of them may be noticed with a delay.

@ProviderFor(userPermissions)
final userPermissionsProvider = UserPermissionsProvider._();

/// The global and scoped permissions of the signed in user.
/// They are cached, so changes of them may be noticed with a delay.

final class UserPermissionsProvider
    extends $FunctionalProvider<AsyncValue<List<UserPermission>>, List<UserPermission>, FutureOr<List<UserPermission>>>
    with $FutureModifier<List<UserPermission>>, $FutureProvider<List<UserPermission>> {
  /// The global and scoped permissions of the signed in user.
  /// They are cached, so changes of them may be noticed with a delay.
  UserPermissionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'userPermissionsProvider',
        isAutoDispose: true,
        dependencies: <ProviderOrFamily>[userProvider, dataManagerProvider],
        $allTransitiveDependencies: <ProviderOrFamily>[
          UserPermissionsProvider.$allTransitiveDependencies0,
          UserPermissionsProvider.$allTransitiveDependencies1,
        ],
      );

  static final $allTransitiveDependencies0 = userProvider;
  static final $allTransitiveDependencies1 = UserNotifierProvider.$allTransitiveDependencies0;

  @override
  String debugGetCreateSourceHash() => _$userPermissionsHash();

  @$internal
  @override
  $FutureProviderElement<List<UserPermission>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<List<UserPermission>> create(Ref ref) {
    return userPermissions(ref);
  }
}

String _$userPermissionsHash() => r'de032c2028bc86848fbe97e1252681fd9f609f5d';

/// The privilege of the user on all entities, by its global permission.

@ProviderFor(effectivePrivilege)
final effectivePrivilegeProvider = EffectivePrivilegeProvider._();

/// The privilege of the user on all entities, by its global permission.

final class EffectivePrivilegeProvider
    extends $FunctionalProvider<AsyncValue<UserPrivilege>, UserPrivilege, FutureOr<UserPrivilege>>
    with $FutureModifier<UserPrivilege>, $FutureProvider<UserPrivilege> {
  /// The privilege of the user on all entities, by its global permission.
  EffectivePrivilegeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'effectivePrivilegeProvider',
        isAutoDispose: true,
        dependencies: <ProviderOrFamily>[userPermissionsProvider],
        $allTransitiveDependencies: <ProviderOrFamily>[
          EffectivePrivilegeProvider.$allTransitiveDependencies0,
          EffectivePrivilegeProvider.$allTransitiveDependencies1,
          EffectivePrivilegeProvider.$allTransitiveDependencies2,
        ],
      );

  static final $allTransitiveDependencies0 = userPermissionsProvider;
  static final $allTransitiveDependencies1 = UserPermissionsProvider.$allTransitiveDependencies0;
  static final $allTransitiveDependencies2 = UserPermissionsProvider.$allTransitiveDependencies1;

  @override
  String debugGetCreateSourceHash() => _$effectivePrivilegeHash();

  @$internal
  @override
  $FutureProviderElement<UserPrivilege> $createElement($ProviderPointer pointer) => $FutureProviderElement(pointer);

  @override
  FutureOr<UserPrivilege> create(Ref ref) {
    return effectivePrivilege(ref);
  }
}

String _$effectivePrivilegeHash() => r'142e568226f3f20e4c67ef4cf6f3e56e56e4a6fe';
