import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wrestling_scoreboard_client/provider/account_provider.dart';
import 'package:wrestling_scoreboard_client/view/widgets/loading_builder.dart';
import 'package:wrestling_scoreboard_common/common.dart';

/// Only shows the [child], if the user has the global [privilege].
class Restricted extends StatelessWidget {
  final Widget child;
  final UserPrivilege privilege;

  const Restricted({super.key, required this.child, this.privilege = UserPrivilege.write});

  @override
  Widget build(BuildContext context) {
    return RestrictedBuilder(
      privilege: privilege,
      builder: (context, hasPrivilege) => Visibility(visible: hasPrivilege, child: child),
    );
  }
}

/// Builds depending on whether the user has the global [privilege].
class RestrictedBuilder extends ConsumerWidget {
  final Widget Function(BuildContext context, bool hasPrivilege) builder;
  final UserPrivilege privilege;

  const RestrictedBuilder({super.key, required this.builder, this.privilege = UserPrivilege.write});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = effectivePrivilegeProvider();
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

class RestrictedAddButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final UserPrivilege privilege;

  const RestrictedAddButton({super.key, this.onPressed, this.privilege = UserPrivilege.write});

  @override
  Widget build(BuildContext context) {
    return Restricted(
      privilege: privilege,
      child: IconButton(icon: const Icon(Icons.add), onPressed: onPressed),
    );
  }
}
