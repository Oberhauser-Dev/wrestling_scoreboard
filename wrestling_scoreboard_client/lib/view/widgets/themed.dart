import 'package:material_ui/material_ui.dart';

class ThemedContainer extends StatelessWidget {
  final Color? color;
  final double? height;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final Widget child;

  const ThemedContainer({required this.child, this.height, this.color, this.padding, this.margin, super.key});

  /// The text color on the background [color], which is either black or white depending on its brightness.
  static Color textColorOn(Color color) =>
      ThemeData.estimateBrightnessForColor(color) == Brightness.light ? Colors.black : Colors.white;

  @override
  Widget build(BuildContext context) {
    final textColor = textColorOn(color ?? Theme.of(context).colorScheme.surface);
    return Container(
      color: color,
      padding: padding,
      margin: margin,
      height: height,
      child: DefaultTextStyle.merge(
        style: TextStyle(color: textColor),
        child: child,
      ),
    );
  }
}

/// The theme of the display screens.
///
/// Buttons show the click cursor on all platforms, as Flutter only does it on the web by default.
/// The cursor of an [InkWell] cannot be themed, so it has to be set separately.
class DisplayTheme extends StatelessWidget {
  final Widget child;

  const DisplayTheme({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    const buttonStyle = ButtonStyle(mouseCursor: WidgetStateMouseCursor.clickable);
    return Theme(
      data: Theme.of(context).copyWith(
        scaffoldBackgroundColor: Theme.of(context).brightness == Brightness.light ? Colors.white : Colors.black,
        elevatedButtonTheme: const ElevatedButtonThemeData(style: buttonStyle),
        iconButtonTheme: const IconButtonThemeData(style: buttonStyle),
        menuButtonTheme: const MenuButtonThemeData(style: buttonStyle),
        outlinedButtonTheme: const OutlinedButtonThemeData(style: buttonStyle),
        textButtonTheme: const TextButtonThemeData(style: buttonStyle),
      ),
      child: child,
    );
  }
}
