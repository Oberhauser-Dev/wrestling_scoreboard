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

/// The effective privilege of the user on the [entity], or the global privilege, if there is no [entity].
/// The entity is identified by its table and id, so that the privilege is not requested again on each change of it.

@ProviderFor(effectivePrivilege)
final effectivePrivilegeProvider = EffectivePrivilegeFamily._();

/// The effective privilege of the user on the [entity], or the global privilege, if there is no [entity].
/// The entity is identified by its table and id, so that the privilege is not requested again on each change of it.

final class EffectivePrivilegeProvider
    extends $FunctionalProvider<AsyncValue<UserPrivilege>, UserPrivilege, FutureOr<UserPrivilege>>
    with $FutureModifier<UserPrivilege>, $FutureProvider<UserPrivilege> {
  /// The effective privilege of the user on the [entity], or the global privilege, if there is no [entity].
  /// The entity is identified by its table and id, so that the privilege is not requested again on each change of it.
  EffectivePrivilegeProvider._({
    required EffectivePrivilegeFamily super.from,
    required ({int id, String tableName})? super.argument,
  }) : super(
         retry: null,
         name: r'effectivePrivilegeProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  static final $allTransitiveDependencies0 = dataManagerProvider;
  static final $allTransitiveDependencies1 = userPermissionsProvider;
  static final $allTransitiveDependencies2 = UserPermissionsProvider.$allTransitiveDependencies0;

  @override
  String debugGetCreateSourceHash() => _$effectivePrivilegeHash();

  @override
  String toString() {
    return r'effectivePrivilegeProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<UserPrivilege> $createElement($ProviderPointer pointer) => $FutureProviderElement(pointer);

  @override
  FutureOr<UserPrivilege> create(Ref ref) {
    final argument = this.argument as ({int id, String tableName})?;
    return effectivePrivilege(ref, entity: argument);
  }

  @override
  bool operator ==(Object other) {
    return other is EffectivePrivilegeProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$effectivePrivilegeHash() => r'f3223d8f3375c919a6104be2ef6d2755715219c2';

/// The effective privilege of the user on the [entity], or the global privilege, if there is no [entity].
/// The entity is identified by its table and id, so that the privilege is not requested again on each change of it.

final class EffectivePrivilegeFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<UserPrivilege>, ({int id, String tableName})?> {
  EffectivePrivilegeFamily._()
    : super(
        retry: null,
        name: r'effectivePrivilegeProvider',
        dependencies: <ProviderOrFamily>[dataManagerProvider, userPermissionsProvider],
        $allTransitiveDependencies: <ProviderOrFamily>[
          EffectivePrivilegeProvider.$allTransitiveDependencies0,
          EffectivePrivilegeProvider.$allTransitiveDependencies1,
          EffectivePrivilegeProvider.$allTransitiveDependencies2,
        ],
        isAutoDispose: true,
      );

  /// The effective privilege of the user on the [entity], or the global privilege, if there is no [entity].
  /// The entity is identified by its table and id, so that the privilege is not requested again on each change of it.

  EffectivePrivilegeProvider call({({int id, String tableName})? entity}) =>
      EffectivePrivilegeProvider._(argument: entity, from: this);

  @override
  String toString() => r'effectivePrivilegeProvider';
}
