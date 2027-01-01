import 'package:material_ui/material_ui.dart';
import 'package:material_duration_picker/material_duration_picker.dart';
import 'package:wrestling_scoreboard_client/localization/build_context.dart';
import 'package:wrestling_scoreboard_client/view/utils.dart';
import 'package:wrestling_scoreboard_client/view/widgets/exception.dart';
import 'package:wrestling_scoreboard_client/view/widgets/responsive_container.dart';

class SizedDialog extends StatelessWidget {
  /// Do not wrap this into a column with shrinkwrap, so that ListViews act dynamically.
  const SizedDialog({super.key, required this.actions, this.title, required this.child, this.isScrollable = true});

  final Widget? title;
  final List<Widget> actions;
  final Widget child;
  final bool isScrollable;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: title,
      content: SizedBox(width: 300, child: isScrollable ? SingleChildScrollView(child: child) : child),
      actions: actions,
    );
  }
}

class OkDialog extends StatelessWidget {
  final Widget child;

  const OkDialog({required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    final localizations = context.l10n;
    return SizedDialog(
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(localizations.ok))],
      child: child,
    );
  }
}

class CancelDialog extends StatelessWidget {
  final Widget child;

  const CancelDialog({required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    final localizations = context.l10n;
    return SizedDialog(
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(localizations.cancel))],
      child: child,
    );
  }
}

Future<void> showOkDialog({required BuildContext context, required Widget child}) async {
  await showDialog(
    context: context,
    builder: (context) => OkDialog(child: child),
  );
}

class OkCancelDialog<T extends Object?> extends StatelessWidget {
  final Widget? title;
  final Widget child;
  final String? cancelText;
  final String? okText;
  final T Function() getResult;
  final T? cancelResult;
  final bool isScrollable;

  const OkCancelDialog({
    required this.child,
    this.title,
    required this.getResult,
    this.cancelResult,
    this.cancelText,
    this.okText,
    super.key,
    this.isScrollable = true,
  });

  @override
  Widget build(BuildContext context) {
    final localizations = context.l10n;
    return SizedDialog(
      isScrollable: isScrollable,
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context, cancelResult),
          child: Text(cancelText ?? localizations.cancel),
        ),
        TextButton(onPressed: () => Navigator.pop(context, getResult()), child: Text(okText ?? localizations.ok)),
      ],
      title: title,
      child: child,
    );
  }
}

Future<bool> showOkCancelDialog({
  required BuildContext context,
  Widget? title,
  required Widget child,
  final String? cancelText,
  String? okText,
}) async {
  return (await showDialog<bool>(
        context: context,
        builder: (context) => OkCancelDialog<bool>(
          getResult: () => true,
          title: title,
          cancelText: cancelText,
          okText: okText,
          child: child,
        ),
      )) ??
      false;
}

Future<void> showExceptionDialog({
  required BuildContext context,
  required Object exception,
  required StackTrace? stackTrace,
  void Function()? onRetry,
}) async {
  if (onRetry == null) {
    return await showOkDialog(
      context: context,
      child: ExceptionInfo(exception, stackTrace: stackTrace),
    );
  }
  await showDialog(
    context: context,
    builder: (context) => OkCancelDialog<bool>(
      getResult: () {
        onRetry();
        return true;
      },
      okText: context.l10n.retry,
      child: ExceptionInfo(exception, stackTrace: stackTrace),
    ),
  );
}

/// Shows a loading dialog, until [runAsync] is completed.
///
/// Returns `false`, if the user closed the dialog before. This does not abort [runAsync].
Future<bool> showLoadingDialog({
  required BuildContext context,
  required Future<void> Function() runAsync,
  String? label,
  void Function()? onRetry,
  bool showSuccess = true,
}) async {
  final localizations = context.l10n;
  var isOpen = true;
  final futureLoading = showDialog(
    useRootNavigator: false, // Pop from outside of this dialog.
    context: context,
    barrierDismissible: false,
    builder: (context) => ResponsiveContainer(
      child: CancelDialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (label != null) Text(label),
            const Padding(
              padding: EdgeInsets.all(8),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
        ),
      ),
    ),
  ).whenComplete(() => isOpen = false);

  Future<void> closeLoading() async {
    // Do not pop the page below, if the user already closed the dialog.
    if (isOpen) Navigator.of(context).pop();
    await futureLoading;
  }

  try {
    await runAsync();
    if (!context.mounted) return false;
    final isCompleted = isOpen;
    await closeLoading();
    if (showSuccess && context.mounted) {
      await showOkDialog(context: context, child: Text(localizations.actionSuccessful));
    }
    return isCompleted;
  } catch (exception, stackTrace) {
    if (!context.mounted) return false;
    await closeLoading();
    if (!context.mounted) return false;
    await showExceptionDialog(context: context, exception: exception, stackTrace: stackTrace, onRetry: onRetry);
    rethrow;
  }
}

Future<void> catchAsync(BuildContext context, Future<void> Function() doAsync, {void Function()? onRetry}) async {
  try {
    await doAsync();
  } catch (exception, stackTrace) {
    if (context.mounted) {
      await showExceptionDialog(context: context, exception: exception, stackTrace: stackTrace, onRetry: onRetry);
    }
    rethrow;
  }
}

class TextInputDialog extends StatelessWidget {
  final String? initialValue;

  const TextInputDialog({required this.initialValue, super.key});

  @override
  Widget build(BuildContext context) {
    String? result;
    return OkCancelDialog(
      child: TextFormField(initialValue: initialValue, onChanged: (value) => result = value),
      getResult: () => result,
    );
  }
}

Future<Duration?> showDurationDialog({
  required BuildContext context,
  Duration initialDuration = Duration.zero,
  DurationPickerMode mode = DurationPickerMode.ms,
  Duration minValue = Duration.zero,
  required Duration maxValue,
}) async {
  final res = await showDurationPicker(
    context: context,
    initialDuration: initialDuration,
    initialEntryMode: isMobile ? DurationPickerEntryMode.dial : DurationPickerEntryMode.input,
    durationPickerMode: mode,
  );
  if (res == null) return res;
  return (res < minValue) ? minValue : ((res > maxValue) ? maxValue : res);
}

Future<void> showRadioDialog<T>({
  required BuildContext context,
  required T initialValue,
  List<MapEntry<T, String>>? values,
  required void Function(T value) onSuccess,
  void Function(T value)? onChanged,
  (T, Widget) Function(int index)? itemBuilder,
  int? itemCount,
  bool shrinkWrap = true,
}) async {
  assert(values != null || itemBuilder != null);
  final value = await showDialog<_DialogResult<T>>(
    context: context,
    builder: (BuildContext context) {
      return RadioDialog<T>(
        values: values,
        itemBuilder: itemBuilder,
        itemCount: itemCount,
        initialValue: initialValue,
        onChanged: onChanged,
        shrinkWrap: shrinkWrap,
      );
    },
  );
  if (value != null && value is _DialogSuccessResult<T>) {
    onSuccess(value.unwrap());
  }
}

class RadioDialog<T> extends StatefulWidget {
  final T initialValue;
  final List<MapEntry<T, String>>? values;
  final (T, Widget) Function(int index)? itemBuilder;
  final int? itemCount;
  final void Function(T value)? onChanged;
  final bool shrinkWrap;

  const RadioDialog({
    super.key,
    this.values,
    this.itemBuilder,
    required this.initialValue,
    this.onChanged,
    this.itemCount,
    this.shrinkWrap = true,
  }) : assert(values != null || itemBuilder != null);

  @override
  State<RadioDialog<T>> createState() => _RadioDialogState<T>();
}

class _RadioDialogState<T> extends State<RadioDialog<T>> {
  late T result;

  @override
  void initState() {
    result = widget.initialValue;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return OkCancelDialog<_DialogResult<T>?>(
      isScrollable: widget.shrinkWrap,
      getResult: () => _DialogSuccessResult<T>(result),
      cancelResult: _DialogCancelResult<T>(),
      child: RadioGroup<T>(
        groupValue: result,
        onChanged: (v) {
          if (widget.onChanged != null) widget.onChanged!(v as T);
          setState(() {
            result = v as T;
          });
        },
        child: ListView.builder(
          // key: Key(result.toString()), // Specifying a key will reset the list position, so try to avoid it.
          shrinkWrap: widget.shrinkWrap,
          itemCount: widget.itemCount ?? widget.values?.length,
          itemBuilder: (context, index) {
            final T key;
            final Widget child;
            if (widget.values != null) {
              final entry = widget.values![index];
              key = entry.key;
              child = Text(entry.value);
            } else {
              (key, child) = widget.itemBuilder!(index);
            }
            return RadioListTile<T>(value: key, title: child);
          },
        ),
      ),
    );
  }
}

sealed class _DialogResult<T> {
  const _DialogResult();

  T unwrap() {
    if (this is _DialogSuccessResult<T>) {
      return (this as _DialogSuccessResult<T>).value;
    }
    throw Exception('Tried to unwrap a DialogCancel');
  }
}

class _DialogSuccessResult<T> extends _DialogResult<T> {
  final T value;

  const _DialogSuccessResult(this.value);
}

class _DialogCancelResult<T> extends _DialogResult<T> {}
