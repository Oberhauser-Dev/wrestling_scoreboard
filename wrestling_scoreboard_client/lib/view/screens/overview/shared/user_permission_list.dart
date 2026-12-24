import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wrestling_scoreboard_client/localization/build_context.dart';
import 'package:wrestling_scoreboard_client/localization/user_permission.dart';
import 'package:wrestling_scoreboard_client/provider/network_provider.dart';
import 'package:wrestling_scoreboard_client/view/screens/edit/admin/user_permission_edit.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/common.dart';
import 'package:wrestling_scoreboard_client/view/widgets/auth.dart';
import 'package:wrestling_scoreboard_client/view/widgets/dialogs.dart';
import 'package:wrestling_scoreboard_client/view/widgets/font.dart';
import 'package:wrestling_scoreboard_client/view/widgets/grouped_list.dart';
import 'package:wrestling_scoreboard_client/view/widgets/tab_group.dart';
import 'package:wrestling_scoreboard_common/common.dart';

/// Opens the permissions of the [scope], only shown to its admins.
class UserPermissionsActionItem<T extends DataObject> extends RestrictedResponsiveScaffoldActionItem {
  UserPermissionsActionItem({required BuildContext context, required T scope, super.style})
    : super(
        privilege: UserPrivilege.admin,
        entity: scope,
        icon: const Icon(Icons.key),
        label: context.l10n.permissions,
        onTap: () =>
            Navigator.push(context, MaterialPageRoute(builder: (context) => UserPermissionOverview<T>(scope: scope))),
      );
}

/// The permissions, which are granted on a single [scope], but not those on the scopes containing it.
class UserPermissionOverview<T extends DataObject> extends StatelessWidget {
  final T scope;

  const UserPermissionOverview({required this.scope, super.key});

  @override
  Widget build(BuildContext context) {
    final localizations = context.l10n;
    return OverviewScaffold(
      label: PermissionScopeType.of(scope).localize(context),
      details: scope.localizeScope(context),
      tabs: [Tab(child: HeadingText(localizations.permissions))],
      body: TabGroup(items: [UserPermissionList<T>(filterObject: scope)]),
    );
  }
}

/// Lists the permissions of a [User], including the global one, or of a scope.
class UserPermissionList<T extends DataObject> extends ConsumerWidget {
  final T filterObject;

  const UserPermissionList({required this.filterObject, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localizations = context.l10n;
    final filterObject = this.filterObject;
    final user = filterObject is User ? filterObject : null;
    final scope = user == null ? filterObject : null;

    return FilterableManyConsumer<UserPermission, T>.add(
      context: context,
      addPageBuilder: (context) => UserPermissionEdit(initialUser: user, initialScope: scope),
      filterObject: filterObject,
      itemBuilder: (context, permission) => ContentItem.icon(
        title: user == null ? permission.user.username : permission.localizeScopeName(context),
        subtitle: user == null || permission.isGlobal
            ? permission.privilege.name
            : '${permission.scopeType.localize(context)}, ${permission.privilege.name}',
        iconData: user == null ? Icons.account_circle : permission.scopeType.icon,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                UserPermissionEdit(initialUser: user, initialScope: scope, userPermission: permission),
          ),
        ),
        trailing: IconButton(
          tooltip: localizations.remove,
          icon: const Icon(Icons.delete),
          onPressed: () => _delete(context, ref, permission),
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, UserPermission permission) async {
    final localizations = context.l10n;
    final description = '${permission.user.username}, ${permission.localizeScopeName(context)}';
    final confirmDelete = await showOkCancelDialog(
      context: context,
      child: Text('${localizations.remove} ${localizations.permission}: $description?'),
    );
    if (!confirmDelete || !context.mounted) return;
    await catchAsync(
      context,
      () async => (await ref.read(dataManagerProvider)).deleteSingle<UserPermission>(permission),
    );
  }
}
