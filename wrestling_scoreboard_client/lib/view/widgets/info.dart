import 'package:material_ui/material_ui.dart';
import 'package:wrestling_scoreboard_client/localization/build_context.dart';
import 'package:wrestling_scoreboard_client/view/widgets/auth.dart';
import 'package:wrestling_scoreboard_client/view/widgets/dialogs.dart';
import 'package:wrestling_scoreboard_client/view/widgets/grouped_list.dart';
import 'package:wrestling_scoreboard_common/common.dart';

class InfoWidget extends StatelessWidget {
  final DataObject obj;
  final Widget? editPage;
  final List<Widget> children;
  final String classLocale;
  final Future<void> Function()? onDelete;
  final List<Widget> actions;

  const InfoWidget({
    required this.obj,
    required this.children,
    required this.classLocale,
    this.editPage,
    this.onDelete,
    this.actions = const [],
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final localizations = context.l10n;
    return GroupedList(
      header: HeadingItem(
        trailing: Restricted(
          privilege: UserPrivilege.write,
          entity: obj,
          child: Wrap(
            children: [
              ...actions,
              if (editPage != null)
                IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => editPage!));
                  },
                ),
              if (onDelete != null)
                IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: () async {
                    final confirmDelete = await showOkCancelDialog(
                      context: context,
                      child: Text('${localizations.remove} $classLocale?'),
                    );
                    if (confirmDelete && context.mounted) {
                      // Only leave the page, if the deletion was successful.
                      await catchAsync(context, onDelete!);
                      if (context.mounted) Navigator.of(context).pop();
                    }
                  },
                ),
            ],
          ),
        ),
      ),
      itemCount: children.length,
      itemBuilder: (context, index) => children[index],
    );
  }
}
