import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'motion.dart';

/// Colours and parts shared by every DeskPipit screen.
class Dk {
  final Color ground,
      card,
      soft,
      line,
      ink,
      muted,
      green,
      onGreen,
      warnBg,
      warnInk,
      badBg,
      badInk;
  const Dk._(
      this.ground,
      this.card,
      this.soft,
      this.line,
      this.ink,
      this.muted,
      this.green,
      this.onGreen,
      this.warnBg,
      this.warnInk,
      this.badBg,
      this.badInk);

  static const light = Dk._(
      Color(0xFFF3F5F4),
      Color(0xFFFFFFFF),
      Color(0xFFE3ECE8),
      Color(0xFFE3ECE8),
      Color(0xFF12211C),
      Color(0xFF52645D),
      Color(0xFF0B6B53),
      Color(0xFFFFFFFF),
      Color(0xFFFBE9C8),
      Color(0xFF5C3D00),
      Color(0xFFFBE3DC),
      Color(0xFF7A1F0B));
  static const dark = Dk._(
      Color(0xFF0A1613),
      Color(0xFF12241F),
      Color(0xFF1D332D),
      Color(0xFF1D332D),
      Color(0xFFEAF2EF),
      Color(0xFFA8BDB5),
      Color(0xFF5FC3A5),
      Color(0xFF0A1613),
      Color(0xFF3D3012),
      Color(0xFFF6D48F),
      Color(0xFF45221A),
      Color(0xFFF2B8A8));

  /// The banner is the same dark green in both themes.
  static const banner = Color(0xFF12392F);

  static Dk of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  /// Error text straight on a card or the ground.
  Color get badText => this == dark ? badInk : const Color(0xFFA62B10);

  static const sans = 'IBM Plex Sans';
  static const mono = 'IBM Plex Mono';

  TextStyle text(double size,
          [FontWeight weight = FontWeight.w400, Color? color]) =>
      TextStyle(
          fontFamily: sans,
          fontSize: size,
          fontWeight: weight,
          height: 1.35,
          color: color ?? ink);
  TextStyle digits(double size, [Color? color]) => TextStyle(
      fontFamily: mono,
      fontSize: size,
      fontWeight: FontWeight.w500,
      color: color ?? ink);
}

class DkCard extends StatelessWidget {
  const DkCard(
      {Key? key,
      required this.child,
      this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 4)})
      : super(key: key);
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Material(
        color: Dk.of(context).card,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: padding, child: child),
      );
}

enum DkTone { primary, soft, warn, bad }

class DkButton extends StatelessWidget {
  const DkButton(this.label,
      {Key? key,
      required this.onPressed,
      this.tone = DkTone.primary,
      this.height = 44})
      : super(key: key);
  final String label;
  final VoidCallback? onPressed;
  final DkTone tone;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = Dk.of(context);
    final (bg, ink) = switch (tone) {
      DkTone.primary => (c.green, c.onGreen),
      DkTone.soft => (c.soft, c.ink),
      DkTone.warn => (c.warnBg, c.warnInk),
      DkTone.bad => (c.badBg, c.badInk),
    };
    final button = TextButton(
      onPressed: onPressed == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onPressed!();
            },
      style: TextButton.styleFrom(
        minimumSize: Size(64, height),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        backgroundColor: onPressed == null ? c.soft : bg,
        foregroundColor: ink,
        disabledForegroundColor: c.muted,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: c.text(height > 48 ? 17 : 15, FontWeight.w600),
      ),
      child: Text(label, textAlign: TextAlign.center),
    );
    return onPressed == null ? button : DkPress(child: button);
  }
}

/// A title, a line under it and something at the end.
class DkRow extends StatelessWidget {
  const DkRow(
      {Key? key,
      required this.title,
      this.note = '',
      this.trailing,
      this.last = false,
      this.onTap})
      : super(key: key);
  final String title, note;
  final Widget? trailing;
  final bool last;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = Dk.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 68),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
            border: last ? null : Border(bottom: BorderSide(color: c.line))),
        child: Row(children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: c.text(16, FontWeight.w500)),
                if (note.isNotEmpty)
                  Text(note, style: c.text(14, FontWeight.w400, c.muted)),
              ],
            ),
          ),
          if (trailing != null)
            Padding(padding: const EdgeInsets.only(left: 12), child: trailing),
        ]),
      ),
    );
  }
}

/// Gives under the finger and springs back.
class DkPress extends StatefulWidget {
  const DkPress({Key? key, required this.child}) : super(key: key);
  final Widget child;

  @override
  State<DkPress> createState() => _DkPressState();
}

class _DkPressState extends State<DkPress> {
  bool _down = false;
  void _set(bool v) => setState(() => _down = v);

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) => _set(true),
        onPointerUp: (_) => _set(false),
        onPointerCancel: (_) => _set(false),
        child: AnimatedScale(
            scale: _down ? 0.97 : 1,
            duration: dkTime(context, _down ? 60 : 160),
            curve: Curves.easeOutCubic,
            child: widget.child),
      );
}

InputDecoration dkField(Dk c, String label, {String? error, Widget? suffix}) {
  OutlineInputBorder line(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: width));
  return InputDecoration(
    labelText: label,
    labelStyle: c.text(16, FontWeight.w400, c.muted),
    floatingLabelStyle: c.text(16, FontWeight.w500, error == null ? c.green : c.badText),
    errorText: error,
    errorMaxLines: 3,
    errorStyle: c.text(14, FontWeight.w500, c.badText),
    suffixIcon: suffix,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    enabledBorder: line(c.muted, 1),
    focusedBorder: line(c.green, 2),
    errorBorder: line(c.badText, 1),
    focusedErrorBorder: line(c.badText, 2),
  );
}
