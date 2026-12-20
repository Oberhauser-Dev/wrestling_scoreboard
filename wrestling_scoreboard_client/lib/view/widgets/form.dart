import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:wrestling_scoreboard_client/l10n/app_localizations.dart';
import 'package:wrestling_scoreboard_client/localization/build_context.dart';
import 'package:wrestling_scoreboard_client/view/widgets/date_time_picker.dart';
import 'package:wrestling_scoreboard_client/view/widgets/formatter.dart';
import 'package:wrestling_scoreboard_common/common.dart';

class CustomTextInput extends StatelessWidget {
  final FormFieldSetter<String>? onSaved;
  final ValueChanged<String>? onChanged;
  final Widget? icon;
  final String label;
  final String? initialValue;
  final bool isMultiline;
  final bool isMandatory;
  final FormFieldValidator<String>? validator;
  final Iterable<String>? autofillHints;
  final String? errorText;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;

  const CustomTextInput({
    this.onSaved,
    this.onChanged,
    required this.label,
    this.icon,
    this.initialValue,
    this.isMultiline = false,
    this.isMandatory = false,
    super.key,
    this.validator,
    this.autofillHints,
    this.errorText,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
  });

  factory CustomTextInput.icon({
    FormFieldSetter<String>? onSaved,
    ValueChanged<String>? onChanged,
    required String label,
    IconData? iconData,
    String? initialValue,
    bool isMultiline = false,
    bool isMandatory = false,
    Key? key,
    FormFieldValidator<String>? validator,
    Iterable<String>? autofillHints,
    String? errorText,
    List<TextInputFormatter>? inputFormatters,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) => CustomTextInput(
    onSaved: onSaved,
    onChanged: onChanged,
    label: label,
    icon: iconData == null ? null : Icon(iconData),
    initialValue: initialValue,
    isMandatory: isMandatory,
    isMultiline: isMultiline,
    key: key,
    validator: validator,
    autofillHints: autofillHints,
    errorText: errorText,
    inputFormatters: inputFormatters,
    textCapitalization: textCapitalization,
  );

  @override
  Widget build(BuildContext context) {
    final localizations = context.l10n;
    return ListTile(
      leading: icon ?? const SizedBox(),
      title: TextFormField(
        textCapitalization: textCapitalization,
        autofillHints: autofillHints,
        readOnly: onSaved == null && onChanged == null,
        maxLines: isMultiline ? null : 1,
        keyboardType: isMultiline ? TextInputType.multiline : null,
        // Convert empty value to null
        onSaved: onSaved == null ? null : (value) => onSaved!((value?.isEmpty ?? true) ? null : value),
        onChanged: onChanged == null ? null : (value) => onChanged!(value),
        validator:
            validator ??
            (value) {
              if (isMandatory && (value == null || value.isEmpty)) {
                return localizations.mandatoryField;
              }
              return null;
            },
        inputFormatters: inputFormatters,
        initialValue: initialValue,
        decoration: CustomInputDecoration(
          isMandatory: isMandatory,
          label: label,
          localizations: localizations,
          errorText: errorText,
        ),
      ),
    );
  }
}

class NumericalInput<T extends num> extends StatelessWidget {
  final FormFieldSetter<T>? onSaved;
  final ValueChanged<T?>? onChanged;
  final IconData? iconData;
  final String label;
  final T? initialValue;
  final bool isMandatory;
  final FormFieldValidator<String>? validator;
  final TextInputFormatter inputFormatter;
  final Widget? trailing;
  final Widget? subtitle;

  const NumericalInput({
    super.key,
    this.onSaved,
    this.onChanged,
    this.iconData,
    required this.label,
    this.initialValue,
    this.isMandatory = false,
    this.validator,
    this.inputFormatter = const NumericalRangeFormatter(min: 0, max: 1000),
    this.trailing,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final localizations = context.l10n;
    return ListTile(
      leading: iconData != null ? Icon(iconData) : const SizedBox(),
      trailing: trailing,
      subtitle: subtitle,
      title: TextFormField(
        initialValue: initialValue?.toString() ?? '',
        keyboardType: TextInputType.number,
        decoration: CustomInputDecoration(isMandatory: isMandatory, label: label, localizations: localizations),
        inputFormatters: <TextInputFormatter>[inputFormatter],
        onSaved: onSaved == null ? null : (String? value) => _parseValue(value, onSaved!),
        onChanged: onChanged == null ? null : (String? value) => _parseValue(value, onChanged!),
        validator:
            validator ??
            (value) {
              if (isMandatory && (value == null || value.isEmpty)) {
                return localizations.mandatoryField;
              }
              return null;
            },
      ),
    );
  }

  void _parseValue(String? value, void Function(T? val) callback) {
    if (T == int) {
      callback(int.tryParse(value ?? '') as T?);
    } else if (T == double) {
      callback(double.tryParse(value ?? '') as T?);
    } else {
      callback(num.tryParse(value ?? '') as T?);
    }
  }
}

class EmailInput extends StatelessWidget {
  final String? initialValue;
  final FormFieldSetter<String>? onSaved;
  final bool isMandatory;

  const EmailInput({this.initialValue, required this.onSaved, this.isMandatory = false, super.key});

  @override
  Widget build(BuildContext context) {
    final localizations = context.l10n;
    final label = localizations.email;
    return ListTile(
      leading: const Icon(Icons.email),
      title: TextFormField(
        initialValue: initialValue,
        // Convert empty value to null
        onSaved: onSaved == null ? null : (value) => onSaved!((value?.isEmpty ?? true) ? null : value),
        validator: (value) {
          if (value == null || value.isEmpty) {
            if (isMandatory) {
              return localizations.mandatoryField;
            }
            return null;
          } else if (User.isValidEmail(value)) {
            return null;
          }
          return 'Please enter a valid email address!';
        },
        decoration: CustomInputDecoration(isMandatory: isMandatory, label: label, localizations: localizations),
        autofillHints: const [AutofillHints.email],
      ),
    );
  }
}

class PasswordInput extends StatelessWidget {
  final String? initialValue;
  final FormFieldSetter<String> onSaved;
  final bool isNewPassword;
  final bool isRepetition;
  final bool isMandatory;
  final bool requiresMinLength;
  final String? errorText;

  const PasswordInput({
    this.initialValue,
    required this.onSaved,
    this.isNewPassword = false,
    super.key,
    this.isRepetition = false,
    this.isMandatory = false,
    this.requiresMinLength = true,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    final localizations = context.l10n;
    final label = isRepetition ? 'Repeat ${localizations.auth_Password}' : localizations.auth_Password;
    return ListTile(
      leading: const Icon(Icons.password),
      title: TextFormField(
        initialValue: initialValue,
        // Convert empty value to null
        onSaved: (value) => onSaved((value?.isEmpty ?? true) ? null : value),
        validator: (value) {
          if (value == null || value.isEmpty) {
            if (isMandatory) {
              return localizations.mandatoryField;
            }
          } else {
            if (!RegExp(r'^(?!.*\s).+$').hasMatch(value)) {
              return 'Password must not contain any whitespace!';
            }
            if (requiresMinLength && value.length < 8) {
              return 'Password must have at least 8 characters!';
            }
          }
          return null;
        },
        obscureText: true,
        decoration: CustomInputDecoration(
          isMandatory: isMandatory,
          label: label,
          localizations: localizations,
          errorText: errorText,
        ),
        autofillHints: [isNewPassword ? AutofillHints.newPassword : AutofillHints.password],
      ),
    );
  }
}

class DateInput extends StatelessWidget {
  final FormFieldSetter<DateTime?>? onSaved;
  final ValueChanged<DateTime?>? onChanged;
  final IconData? iconData;
  final String label;
  final DateTime? initialValue;
  final DatePickerMode? initialDatePickerMode;
  final bool isMandatory;
  final String? errorText;
  final DateTime? minValue;
  final DateTime? maxValue;

  const DateInput({
    this.onSaved,
    this.onChanged,
    required this.label,
    this.iconData,
    this.initialValue,
    this.isMandatory = false,
    super.key,
    this.errorText,
    this.minValue,
    this.maxValue,
    this.initialDatePickerMode,
  });

  @override
  Widget build(BuildContext context) {
    final localizations = context.l10n;
    return ListTile(
      leading: iconData != null ? Icon(iconData) : const SizedBox(),
      title: DateFormField(
        readOnly: onSaved == null && onChanged == null,
        onSaved: onSaved,
        onChange: onChanged,
        initialValue: initialValue,
        minValue: minValue,
        maxValue: maxValue,
        initialDatePickerMode: initialDatePickerMode,
        decoration: CustomInputDecoration(
          isMandatory: isMandatory,
          label: label,
          localizations: localizations,
          errorText: errorText,
        ),
      ),
    );
  }
}

class DateTimeInput extends StatelessWidget {
  final FormFieldSetter<DateTime?>? onSaved;
  final ValueChanged<DateTime?>? onChanged;
  final IconData? iconData;
  final String label;
  final DateTime? initialValue;
  final DatePickerMode? initialDatePickerMode;
  final bool isMandatory;
  final String? errorText;
  final DateTime? minValue;
  final DateTime? maxValue;

  const DateTimeInput({
    this.onSaved,
    this.onChanged,
    required this.label,
    this.iconData,
    this.initialValue,
    this.isMandatory = false,
    super.key,
    this.errorText,
    this.minValue,
    this.maxValue,
    this.initialDatePickerMode,
  });

  @override
  Widget build(BuildContext context) {
    final localizations = context.l10n;
    return ListTile(
      leading: iconData != null ? Icon(iconData) : const SizedBox(),
      title: DateTimeFormField(
        readOnly: onSaved == null && onChanged == null,
        onSaved: onSaved,
        onChange: onChanged,
        initialValue: initialValue?.toLocal(),
        minValue: minValue,
        maxValue: maxValue,
        initialDatePickerMode: initialDatePickerMode,
        decoration: CustomInputDecoration(
          isMandatory: isMandatory,
          label: label,
          localizations: localizations,
          errorText: errorText,
        ),
      ),
    );
  }
}

class CustomInputDecoration extends InputDecoration {
  CustomInputDecoration({
    required bool isMandatory,
    String? label,
    required AppLocalizations localizations,
    super.errorText,
    super.icon,
    super.suffixIcon,
  }) : super(
         border: const UnderlineInputBorder(),
         labelText: label == null
             ? null
             : isMandatory
             ? '$label*'
             : label,
         hintText: isMandatory ? null : localizations.optional,
       );
}
