import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wrestling_scoreboard_client/localization/build_context.dart';
import 'package:wrestling_scoreboard_client/localization/date_time.dart';
import 'package:wrestling_scoreboard_client/provider/data_provider.dart';
import 'package:wrestling_scoreboard_client/provider/network_provider.dart';
import 'package:wrestling_scoreboard_client/view/screens/edit/admin/user_edit.dart';
import 'package:wrestling_scoreboard_client/view/screens/home/more.dart';
import 'package:wrestling_scoreboard_client/view/screens/more/admin/admin_overview.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/common.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/shared/user_permission_list.dart';
import 'package:wrestling_scoreboard_client/view/widgets/card.dart';
import 'package:wrestling_scoreboard_client/view/widgets/consumer.dart';
import 'package:wrestling_scoreboard_client/view/widgets/font.dart';
import 'package:wrestling_scoreboard_client/view/widgets/grouped_list.dart';
import 'package:wrestling_scoreboard_client/view/widgets/info.dart';
import 'package:wrestling_scoreboard_client/view/widgets/loading_builder.dart';
import 'package:wrestling_scoreboard_client/view/widgets/tab_group.dart';
import 'package:wrestling_scoreboard_common/common.dart';

class UserOverview extends ConsumerWidget {
  static const route = 'user';

  static void navigateTo(User user, BuildContext context) {
    context.push('/${MoreScreen.route}/${AdminOverview.route}/$route/${user.id}');
  }

  final int id;
  final User? user;

  const UserOverview({super.key, required this.id, this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localizations = context.l10n;
    return SingleConsumer<User>(
      id: id,
      initialData: user,
      builder: (context, data) {
        final description = InfoWidget(
          obj: data,
          editPage: UserEdit(user: data),
          onDelete: () async => (await ref.read(dataManagerProvider)).deleteSingle<User>(data),
          classLocale: localizations.user,
          children: [
            ContentItem.icon(title: data.username, subtitle: localizations.username, iconData: Icons.person),
            ContentItem.icon(
              title: data.createdAt.toDateTimeString(context),
              subtitle: localizations.joinedOn,
              iconData: Icons.calendar_today,
            ),
            if (!data.isEmailVerified && data.email != null && data.email!.isNotEmpty)
              LoadingBuilder(
                future: ref.watch(remoteConfigProvider.future),
                builder: (context, remoteConfig) {
                  if (!remoteConfig.hasEmailVerification) return SizedBox.shrink();
                  return IconCard(
                    icon: const Icon(Icons.warning),
                    child: Text(localizations.auth_warning_email_not_verified),
                  );
                },
              ),
            ContentItem.icon(title: data.email ?? '-', subtitle: localizations.email, iconData: Icons.email),
          ],
        );
        return OverviewScaffold(
          label: localizations.user,
          details: data.username,
          tabs: [
            Tab(child: HeadingText(localizations.info)),
            Tab(child: HeadingText(localizations.permissions)),
          ],
          body: TabGroup(
            items: [
              description,
              UserPermissionList<User>(filterObject: data),
            ],
          ),
        );
      },
    );
  }
}
