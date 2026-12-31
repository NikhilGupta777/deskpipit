import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'motion.dart';
import 'style.dart';

/// Six boxes for a Google Authenticator code. Calls [onDone] at the sixth digit.
class CodeCells extends StatefulWidget {
  const CodeCells(
      {Key? key,
      required this.controller,
      required this.onDone,
      this.onChanged,
      this.wrong = false})
      : super(key: key);
  final TextEditingController controller;
  final VoidCallback onDone;
  final VoidCallback? onChanged;
  final bool wrong;

  @override
  State<CodeCells> createState() => _CodeCellsState();
}

class _CodeCellsState extends State<CodeCells> {
  final _focus = FocusNode();
  bool _sent = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_refresh);
    widget.controller.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_refresh);
    _focus.dispose();
    super.dispose();
  }

  void _changed(String text) {
    widget.onChanged?.call();
    if (text.length < 6) _sent = false;
    if (text.length == 6 && !_sent) {
      _sent = true;
      widget.onDone();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Dk.of(context);
    final text = widget.controller.text;
    return Semantics(
      label: '6-digit code',
      child: Stack(children: [
        Row(children: [
          for (var i = 0; i < 6; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: AnimatedContainer(
                duration: dkTime(context, 140),
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.ground,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      width: i == text.length && _focus.hasFocus ? 2 : 1,
                      color: i == text.length && _focus.hasFocus
                          ? c.green
                          : widget.wrong && text.isEmpty
                              ? c.badText
                              : c.muted),
                ),
                child: AnimatedScale(
                  scale: i < text.length ? 1 : 0.6,
                  duration: dkTime(context, 140),
                  curve: Curves.easeOutBack,
                  child: Text(i < text.length ? text[i] : '',
                      textScaler: TextScaler.noScaling, style: c.digits(26)),
                ),
              ),
            ),
          ],
        ]),
        // The real field lies over the boxes, unseen, so typing, paste and the keyboard all work.
        Positioned.fill(
          child: TextSelectionTheme(
              data: const TextSelectionThemeData(
                  selectionHandleColor: Colors.transparent,
                  selectionColor: Colors.transparent),
              child: TextField(
                controller: widget.controller,
                focusNode: _focus,
                autofocus: true,
                showCursor: false,
                enableSuggestions: false,
                autocorrect: false,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.transparent, fontSize: 1),
                decoration: const InputDecoration(
                    border: InputBorder.none,
                    filled: false,
                    counterText: '',
                    contentPadding: EdgeInsets.zero),
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6)
                ],
                onChanged: _changed,
              )),
        ),
      ]),
    );
  }
}
