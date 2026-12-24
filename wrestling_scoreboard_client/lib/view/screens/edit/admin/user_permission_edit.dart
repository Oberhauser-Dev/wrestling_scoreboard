import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wrestling_scoreboard_client/localization/build_context.dart';
import 'package:wrestling_scoreboard_client/localization/team_match.dart';
import 'package:wrestling_scoreboard_client/localization/user_permission.dart';
import 'package:wrestling_scoreboard_client/provider/account_provider.dart';
import 'package:wrestling_scoreboard_client/provider/network_provider.dart';
import 'package:wrestling_scoreboard_client/services/network/data_manager.dart';
import 'package:wrestling_scoreboard_client/view/widgets/dropdown.dart';
import 'package:wrestling_scoreboard_client/view/widgets/edit.dart';
import 'package:wrestling_scoreboard_common/common.dart';

class UserPermissionEdit extends ConsumerStatefulWidget {
  /// The user is selectable, if not given.
  final User? initialUser;

  /// The scope is selectable, if not given.
  final DataObject? initialScope;
  final UserPermission? userPermission;

  const UserPermissionEdit({this.initialUser, this.initialScope, this.userPermission, super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => UserPermissionEditState();
}

class UserPermissionEditState extends ConsumerState<UserPermissionEdit> {
  final _formKey = GlobalKey<FormState>();

  User? _user;
  late UserPrivilege _privilege;
  late PermissionScopeType _scopeType;
  Organization? _organization;
  Club? _club;
  Competition? _competition;
  TeamMatch? _teamMatch;

  /// Only used to narrow down the matches.
  Team? _team;

  @override
  void initState() {
    super.initState();
    final permission = widget.userPermission;
    _privilege = permission?.privilege ?? UserPrivilege.write;
    _user = permission?.user ?? widget.initialUser;
    final scope = permission?.scope ?? widget.initialScope;
    // A new permission is most likely granted on a club.
    _scopeType = permission?.scopeType ?? (scope == null ? PermissionScopeType.club : PermissionScopeType.of(scope));
    _organization = scope is Organization ? scope : null;
    _club = scope is Club ? scope : null;
    _competition = scope is Competition ? scope : null;
    _teamMatch = scope is TeamMatch ? scope : null;
    _team = _teamMatch?.home.team;
  }

  Widget _buildDropdown<T extends DataObject>({
    required String label,
    required IconData iconData,
    required T? selectedItem,
    required String Function(T item) itemAsString,
    required Future<List<T>> Function(DataManager dataManager) load,
    int Function(T a, T b)? sortBy,
    void Function(T? value)? onChanged,
    void Function(T? value)? onSaved,
    Key? key,
  }) {
    Future<List<T>>? items;
    return ListTile(
      // Changing the type of the scope must not keep the selection of the previous one.
      key: key ?? ValueKey(T),
      title: SearchableDropdown<T>.stringItems(
        icon: Icon(iconData),
        selectedItem: selectedItem,
        label: label,
        context: context,
        allowEmpty: false,
        onChanged: onChanged,
        onSaved: onSaved,
        itemAsString: itemAsString,
        sortBy: sortBy,
        asyncItems: (String filter) async => (await (items ??= ref.read(dataManagerProvider).then(load))).toList(),
      ),
    );
  }

  List<Widget> _buildScope(BuildContext context) {
    final localizations = context.l10n;
    final label = _scopeType.localize(context);
    final iconData = _scopeType.icon;
    return switch (_scopeType) {
      PermissionScopeType.global => [],
      PermissionScopeType.organization => [
        _buildDropdown<Organization>(
          label: label,
          iconData: iconData,
          selectedItem: _organization,
          itemAsString: (organization) => organization.name,
          load: (dataManager) => dataManager.readMany<Organization, Null>(),
          onSaved: (value) => _organization = value,
        ),
      ],
      PermissionScopeType.club => [
        _buildDropdown<Club>(
          label: label,
          iconData: iconData,
          selectedItem: _club,
          itemAsString: (club) => club.name,
          load: (dataManager) => dataManager.readMany<Club, Null>(),
          onSaved: (value) => _club = value,
        ),
      ],
      PermissionScopeType.competition => [
        _buildDropdown<Competition>(
          label: label,
          iconData: iconData,
          selectedItem: _competition,
          itemAsString: (competition) => competition.name,
          load: (dataManager) => dataManager.readMany<Competition, Null>(),
          onSaved: (value) => _competition = value,
        ),
      ],
      PermissionScopeType.teamMatch => [
        _buildDropdown<Team>(
          label: localizations.team,
          iconData: Icons.group,
          selectedItem: _team,
          itemAsString: (team) => team.name,
          load: (dataManager) => dataManager.readMany<Team, Null>(),
          onChanged: (value) => setState(() {
            _team = value;
            _teamMatch = null;
          }),
        ),
        if (_team != null)
          _buildDropdown<TeamMatch>(
            key: ValueKey(_team!.id),
            label: label,
            iconData: iconData,
            selectedItem: _teamMatch,
            itemAsString: (match) => match.localize(context),
            // Most recent first
            sortBy: (a, b) => b.date.compareTo(a.date),
            load: (dataManager) => dataManager.readMany<TeamMatch, Team>(filterObject: _team),
            onSaved: (value) => _teamMatch = value,
          ),
      ],
    };
  }

  @override
  Widget build(BuildContext context) {
    final localizations = context.l10n;
    final navigator = Navigator.of(context);
    // Only global admins can grant global permissions.
    final isGlobalAdmin = ref.watch(effectivePrivilegeProvider()).value == UserPrivilege.admin;

    final items = [
      if (widget.initialUser != null || widget.userPermission != null)
        ListTile(
          leading: const Icon(Icons.account_circle),
          title: Text(_user!.username),
          subtitle: Text(localizations.user),
        )
      else
        _buildDropdown<User>(
          label: localizations.user,
          iconData: Icons.account_circle,
          selectedItem: _user,
          itemAsString: (user) => [user.username, ?user.person?.fullName, ?user.email].join(', '),
          load: (dataManager) => dataManager.readMany<User, Null>(),
          onSaved: (value) => _user = value,
        ),
      ListTile(
        leading: const Icon(Icons.key),
        title: SimpleDropdown<UserPrivilege>(
          isNullable: false,
          label: localizations.privilege,
          isExpanded: true,
          options: UserPrivilege.values
              .where((value) => value > UserPrivilege.none)
              .map((value) => DropdownMenuEntry(value: value, label: value.name)),
          selected: _privilege,
          onSaved: (newValue) => _privilege = newValue!,
        ),
      ),
      if (widget.initialScope != null)
        ListTile(
          leading: Icon(_scopeType.icon),
          title: Text(widget.initialScope!.localizeScope(context)),
          subtitle: Text(_scopeType.localize(context)),
        )
      else ...[
        ListTile(
          leading: const Icon(Icons.account_tree),
          title: SimpleDropdown<PermissionScopeType>(
            isNullable: false,
            label: localizations.scope,
            isExpanded: true,
            options: PermissionScopeType.values
                .where((value) => value != PermissionScopeType.global || isGlobalAdmin || value == _scopeType)
                .map((value) => DropdownMenuEntry(value: value, label: value.localize(context))),
            selected: _scopeType,
            onChange: (newValue) => setState(() => _scopeType = newValue!),
          ),
        ),
        ..._buildScope(context),
      ],
    ];

    return Form(
      key: _formKey,
      child: EditWidget(
        typeLocalization: localizations.permission,
        id: widget.userPermission?.id,
        onSubmit: () => handleSubmit(navigator),
        items: items,
      ),
    );
  }

  Future<void> handleSubmit(NavigatorState navigator) async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      final permission = UserPermission(
        id: widget.userPermission?.id,
        user: _user!,
        privilege: _privilege,
        // A global permission has no scope, any other exactly one.
        isGlobal: _scopeType == PermissionScopeType.global,
        organization: _scopeType == PermissionScopeType.organization ? _organization : null,
        club: _scopeType == PermissionScopeType.club ? _club : null,
        competition: _scopeType == PermissionScopeType.competition ? _competition : null,
        teamMatch: _scopeType == PermissionScopeType.teamMatch ? _teamMatch : null,
      );
      await (await ref.read(dataManagerProvider)).createOrUpdateSingle(permission);
      navigator.pop();
    }
  }
}
