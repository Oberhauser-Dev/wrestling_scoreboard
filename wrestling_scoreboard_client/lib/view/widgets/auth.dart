import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wrestling_scoreboard_client/provider/account_provider.dart';
import 'package:wrestling_scoreboard_client/view/widgets/loading_builder.dart';
import 'package:wrestling_scoreboard_client/view/widgets/responsive_container.dart';
import 'package:wrestling_scoreboard_common/common.dart';

/// Only shows the [child], if the user has the [privilege] on the [entity], or globally, if there is no [entity].
class Restricted extends StatelessWidget {
  final Widget child;
  final UserPrivilege privilege;
  final DataObject? entity;

  const Restricted({super.key, required this.child, this.privilege = UserPrivilege.write, this.entity});

  @override
  Widget build(BuildContext context) {
    return RestrictedBuilder(
      privilege: privilege,
      entity: entity,
      builder: (context, hasPrivilege) => Visibility(visible: hasPrivilege, child: child),
    );
  }
}

/// Builds depending on whether the user has the [privilege] on the [entity], or globally, if there is no [entity].
class RestrictedBuilder extends ConsumerWidget {
  final Widget Function(BuildContext context, bool hasPrivilege) builder;
  final UserPrivilege privilege;
  final DataObject? entity;

  const RestrictedBuilder({super.key, required this.builder, this.privilege = UserPrivilege.write, this.entity});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = entity?.id;
    final provider = effectivePrivilegeProvider(entity: id == null ? null : (tableName: entity!.tableName, id: id));
    return LoadingBuilder.icon(
      // Only rebuilds, if the result of the comparison changes.
      future: ref.watch(provider.selectAsync((effectivePrivilege) => effectivePrivilege >= privilege)),
      // Center widget has no size, so use CircularProgressIndicator directly.
      onLoad: (context) => const CircularProgressIndicator(),
      builder: builder,
      onRetry: () {
        ref.invalidate(userProvider);
        ref.invalidate(provider);
      },
    );
  }
}

/// Only shows the action, if the user has the [privilege] on the [entity]. See [Restricted].
class RestrictedResponsiveScaffoldActionItem extends DefaultResponsiveScaffoldActionItem {
  final UserPrivilege privilege;
  final DataObject? entity;

  const RestrictedResponsiveScaffoldActionItem({
    super.style,
    required super.icon,
    required super.label,
    super.onTap,
    this.privilege = UserPrivilege.write,
    this.entity,
  });

  @override
  Widget buildForAppBar(BuildContext context) =>
      Restricted(privilege: privilege, entity: entity, child: super.buildForAppBar(context));

  @override
  Widget buildForPopupMenu(BuildContext context) =>
      Restricted(privilege: privilege, entity: entity, child: super.buildForPopupMenu(context));
}

/// The [entity] is the one, to which something is added.
class RestrictedAddButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final UserPrivilege privilege;
  final DataObject? entity;

  const RestrictedAddButton({super.key, this.onPressed, this.privilege = UserPrivilege.write, this.entity});

  @override
  Widget build(BuildContext context) {
    return Restricted(
      privilege: privilege,
      entity: entity,
      child: IconButton(icon: const Icon(Icons.add), onPressed: onPressed),
    );
  }
}
