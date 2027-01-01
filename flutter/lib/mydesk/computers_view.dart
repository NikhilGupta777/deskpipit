import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'motion.dart';
import 'style.dart';

class Computer {
  const Computer({required this.id, required this.name, required this.online});
  final String id, name;
  final bool online;

  String get prettyId => pretty(id);

  /// 418205736 becomes 418 205 736. An ID with letters stays as it is.
  static String pretty(String id) {
    if (!RegExp(r'^\d{4,}$').hasMatch(id)) return id;
    final out = StringBuffer();
    for (var i = 0; i < id.length; i++) {
      if (i > 0 && (id.length - i) % 3 == 0) out.write(' ');
      out.write(id[i]);
    }
    return out.toString();
  }
}

enum ComputerAction { connect, files, terminal, wake, rename, remove }

/// The first screen on the phone. It only shows what it is given.
class ComputersView extends StatelessWidget {
  const ComputersView(
      {Key? key,
      required this.computers,
      required this.onAction,
      required this.onAdd,
      this.showPublicLogin = false,
      this.onLogin,
      this.onRefresh})
      : super(key: key);
  final List<Computer> computers;
  final void Function(Computer, ComputerAction) onAction;
  final VoidCallback onAdd;
  final bool showPublicLogin;
  final VoidCallback? onLogin;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final c = Dk.of(context);
    // The first online computer is the one a person most likely wants.
    final index = computers.indexWhere((e) => e.online);
    final main = computers.isEmpty ? null : computers[index < 0 ? 0 : index];
    final rest = computers.where((e) => e != main).toList();
    final online = computers.where((e) => e.online).length;
    return Container(
      color: c.ground,
      child: RefreshIndicator(
        color: c.green,
        backgroundColor: c.card,
        onRefresh: onRefresh ?? () async {},
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
            Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                          header: true,
                          child: Text('Computers',
                              style: c.text(28, FontWeight.w600))),
                      if (main != null)
                        Text(
                            online == 0
                                ? 'None online right now'
                                : '$online of ${computers.length} online',
                            style: c.text(15, FontWeight.w400, c.muted)),
                    ]),
              ),
              IconButton(
                tooltip: 'Add a computer',
                onPressed: onAdd,
                style: IconButton.styleFrom(
                  fixedSize: const Size(48, 48),
                  backgroundColor: c.ink,
                  foregroundColor: c.ground,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.add),
              ),
            ]),
            const SizedBox(height: 16),
            if (showPublicLogin) ...[
              DkCard(child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Sign in before pairing', style: c.text(20, FontWeight.w600)),
                  const SizedBox(height: 8),
                  Text('RustDesk requires an account on its public test server. Use Google or GitHub, then return here. Keep your computer password for the connection prompt.',
                      style: c.text(15, FontWeight.w400, c.muted)),
                  const SizedBox(height: 12),
                  DkButton('Sign in to RustDesk', onPressed: onLogin),
                ],
              )),
              const SizedBox(height: 16),
            ],
            AnimatedSwitcher(
              duration: dkTime(context, 260),
              child: main == null
                  ? DkAppear(key: const ValueKey(''), child: _empty(c))
                  : DkAppear(
                      key: ValueKey(main.id), child: _main(context, c, main)),
            ),
            if (rest.isNotEmpty) ...[
              const SizedBox(height: 14),
              DkAppear(
                order: 1,
                child: DkCard(
                  child: Column(children: [
                    for (final e in rest)
                      DkRow(
                        key: ValueKey(e.id),
                        title: e.name,
                        note: e.online ? 'Online' : 'Offline',
                        last: e == rest.last,
                        trailing:
                            Row(mainAxisSize: MainAxisSize.min, children: [
                          e.online
                              ? DkButton('Connect',
                                  onPressed: () =>
                                      onAction(e, ComputerAction.connect))
                              : DkButton('Wake',
                                  tone: DkTone.warn,
                                  onPressed: () =>
                                      onAction(e, ComputerAction.wake)),
                          _more(c, e),
                        ]),
                      ),
                  ]),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _empty(Dk c) => DkCard(
        padding: const EdgeInsets.all(22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Add your first computer', style: c.text(20, FontWeight.w600)),
          const SizedBox(height: 14),
          for (final (i, text) in const [
            'Install DeskPipit on the computer and open it.',
            'Set a password and Google Authenticator there.',
            'Press Approve a phone, then type the Computer ID here.',
          ].indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: c.soft, borderRadius: BorderRadius.circular(9)),
                  child: Text('${i + 1}',
                      textScaler: TextScaler.noScaling,
                      style: c.text(15, FontWeight.w600)),
                ),
                const SizedBox(width: 12),
                Expanded(
                    child: Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(text, style: c.text(16)))),
              ]),
            ),
          const SizedBox(height: 4),
          SizedBox(
              width: double.infinity,
              child:
                  DkButton('Enter Computer ID', height: 54, onPressed: onAdd)),
        ]),
      );

  Widget _main(BuildContext context, Dk c, Computer e) => DkCard(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            AnimatedContainer(
              duration: dkTime(context, 300),
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                  color: e.online ? Dk.banner : c.soft,
                  borderRadius: BorderRadius.circular(14)),
              child: Icon(Icons.laptop_windows,
                  color: e.online ? const Color(0xFF8FD9C1) : c.muted,
                  size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: c.text(20, FontWeight.w600)),
                    Text(e.prettyId, style: c.digits(14, c.muted)),
                  ]),
            ),
            _more(c, e),
          ]),
          const SizedBox(height: 14),
          MergeSemantics(
            child: Row(children: [
              DkDot(on: e.online, color: e.online ? c.green : c.muted),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                    e.online
                        ? 'Online and ready'
                        : 'Offline. Check that it is on and connected.',
                    style: c.text(
                        15, FontWeight.w500, e.online ? c.green : c.muted)),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: e.online
                  ? DkButton('Connect',
                      height: 54,
                      onPressed: () => onAction(e, ComputerAction.connect))
                  : DkButton('Wake',
                      height: 54,
                      tone: DkTone.warn,
                      onPressed: () => onAction(e, ComputerAction.wake)),
            ),
            const SizedBox(width: 10),
            _tool(c, 'Files', Icons.folder_outlined, e, ComputerAction.files),
            const SizedBox(width: 10),
            _tool(c, 'Terminal', Icons.terminal, e, ComputerAction.terminal),
          ]),
        ]),
      );

  Widget _tool(
          Dk c, String label, IconData icon, Computer e, ComputerAction a) =>
      IconButton(
        tooltip: label,
        onPressed: e.online
            ? () {
                HapticFeedback.selectionClick();
                onAction(e, a);
              }
            : null,
        style: IconButton.styleFrom(
          fixedSize: const Size(54, 54),
          backgroundColor: c.soft,
          disabledBackgroundColor: c.soft,
          foregroundColor: c.ink,
          disabledForegroundColor: c.muted.withOpacity(0.6),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        icon: Icon(icon),
      );

  Widget _more(Dk c, Computer e) => PopupMenuButton<ComputerAction>(
        tooltip: 'More for ${e.name}',
        color: c.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        icon: Icon(Icons.more_vert, color: c.muted),
        onSelected: (a) => onAction(e, a),
        itemBuilder: (_) => [
          for (final (a, label, icon) in const [
            (ComputerAction.wake, 'Wake', Icons.power_settings_new),
            (ComputerAction.rename, 'Rename', Icons.edit_outlined),
            (
              ComputerAction.remove,
              'Remove from this phone',
              Icons.delete_outline
            ),
          ])
            PopupMenuItem(
                value: a,
                height: 52,
                child: Row(children: [
                  Icon(icon,
                      size: 22,
                      color: a == ComputerAction.remove ? c.badText : c.muted),
                  const SizedBox(width: 12),
                  Flexible(
                      child: Text(label,
                          style: c.text(16, FontWeight.w400,
                              a == ComputerAction.remove ? c.badText : c.ink))),
                ])),
        ],
      );
}
