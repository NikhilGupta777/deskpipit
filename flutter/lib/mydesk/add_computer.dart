import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'computers_view.dart';
import 'style.dart';

/// Shows an ID the way the computer shows it, 418 205 736, however it is typed or pasted.
class ComputerIdFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue v) {
    final raw = v.text.replaceAll(RegExp(r'[^0-9A-Za-z_-]'), '');
    final text = Computer.pretty(raw);
    // The cursor stays behind the same character, whatever spaces moved.
    final end = v.selection.end.clamp(0, v.text.length);
    var before = v.text
        .substring(0, end)
        .replaceAll(RegExp(r'[^0-9A-Za-z_-]'), '')
        .length;
    var at = 0;
    while (before > 0 && at < text.length) {
      if (text[at] != ' ') before--;
      at++;
    }
    return TextEditingValue(
        text: text, selection: TextSelection.collapsed(offset: at));
  }
}

String? computerIdError(String id) {
  if (RegExp(r'^\d{6,16}$').hasMatch(id) ||
      RegExp(r'^[A-Za-z][A-Za-z0-9_-]{5,15}$').hasMatch(id)) return null;
  return 'An ID has at least 6 characters. Copy it from DeskPipit on the computer.';
}

Future<String?> askComputerId(BuildContext context) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: const AddComputerSheet(),
      ),
    );

class AddComputerSheet extends StatefulWidget {
  const AddComputerSheet({Key? key}) : super(key: key);

  @override
  State<AddComputerSheet> createState() => _AddComputerSheetState();
}

class _AddComputerSheetState extends State<AddComputerSheet> {
  final _text = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _finish() {
    final id = _text.text.replaceAll(' ', '');
    final error = computerIdError(id);
    if (error != null) {
      setState(() => _error = error);
    } else {
      Navigator.pop(context, id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Dk.of(context);
    return Material(
      color: c.card,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                    child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                            color: c.line,
                            borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 18),
                Text('Add a computer', style: c.text(22, FontWeight.w600)),
                const SizedBox(height: 4),
                Text(
                    'On the computer, open DeskPipit and press Approve a phone. Then type its Computer ID.',
                    style: c.text(15, FontWeight.w400, c.muted)),
                const SizedBox(height: 18),
                TextField(
                  controller: _text,
                  autofocus: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  keyboardType: TextInputType.visiblePassword,
                  textInputAction: TextInputAction.go,
                  inputFormatters: [ComputerIdFormatter()],
                  style: c.digits(24),
                  decoration: dkField(c, 'Computer ID', error: _error),
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  onSubmitted: (_) => _finish(),
                ),
                const SizedBox(height: 18),
                DkButton('Connect', height: 54, onPressed: _finish),
              ]),
        ),
      ),
    );
  }
}
