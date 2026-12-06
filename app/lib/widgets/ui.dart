import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/countries.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/api.dart';
import '../data/models.dart';

final messengerKey = GlobalKey<ScaffoldMessengerState>();

void toast(String msg) {
  // after the frame, so it is safe to call from initState or while a screen is changing
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final m = messengerKey.currentState;
    if (m == null || !m.mounted) return;
    m.hideCurrentSnackBar();
    m.showSnackBar(SnackBar(content: Text(msg), duration: const Duration(seconds: 3)));
  });
  WidgetsBinding.instance.ensureVisualUpdate();
}

Future<void> openWhatsApp(String text) async {
  final ok = await launchUrl(Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}'), mode: LaunchMode.externalApplication);
  if (!ok) toast('Could not open WhatsApp');
}

enum Tone { primary, gold, ghost, line, wa, glass, white }

/// The app's main button. Give it an async onPressed: it shows a spinner while it runs
/// and turns any error into a toast.
class GwButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final Future<void> Function()? onPressed;
  final Tone tone;
  final double height;
  final Color? foreground;
  const GwButton(this.label, {super.key, this.icon, this.onPressed, this.tone = Tone.primary, this.height = 54, this.foreground});
  @override
  State<GwButton> createState() => _GwButtonState();
}

class _GwButtonState extends State<GwButton> {
  bool _busy = false;

  (Color, Color, BorderSide?) get _colors => switch (widget.tone) {
    Tone.primary => (G.em, Colors.white, null),
    Tone.gold => (G.gold, G.goldInk, null),
    Tone.ghost => (G.soft, G.ink, null),
    Tone.line => (Colors.white, G.ink, const BorderSide(color: G.line, width: 1.5)),
    Tone.wa => (G.wa, Colors.white, null),
    Tone.glass => (Colors.white.withValues(alpha: .15), Colors.white, null),
    Tone.white => (Colors.white, widget.foreground ?? G.em, null),
  };

  Future<void> _run() async {
    if (_busy || widget.onPressed == null) return;
    setState(() => _busy = true);
    try {
      await widget.onPressed!();
    } catch (e) {
      toast(friendly(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg, side) = _colors;
    final enabled = widget.onPressed != null;
    return Opacity(
      opacity: enabled ? 1 : .45,
      child: SizedBox(
        width: double.infinity,
        height: widget.height,
        child: Material(
          color: bg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: side ?? BorderSide.none),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? _run : null,
            child: Center(
              child: _busy
                  ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 3, color: fg))
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.icon != null) ...[Icon(widget.icon, color: fg, size: 20), const SizedBox(width: 8)],
                        Flexible(
                          child: Text(
                            widget.label,
                            overflow: TextOverflow.ellipsis,
                            style: archivo(size: widget.height < 50 ? 15 : 16, weight: FontWeight.w700, color: fg),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class GwCard extends StatelessWidget {
  final Widget child;
  final Color color;
  final EdgeInsets margin;
  const GwCard({super.key, required this.child, this.color = Colors.white, this.margin = const EdgeInsets.only(top: 14)});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: margin,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: G.line),
    ),
    child: child,
  );
}

Text h2(String t, {double size = 28, Color? color, TextAlign? align}) => Text(
  t,
  textAlign: align,
  style: archivo(size: size, weight: FontWeight.w700, spacing: -size * .03, height: 1.15, color: color ?? G.ink),
);
Text h3(String t, {Color? color}) => Text(
  t,
  style: archivo(size: 17, weight: FontWeight.w700, color: color ?? G.ink),
);
Text muted(String t, {double size = 14, TextAlign? align}) => Text(
  t,
  textAlign: align,
  style: archivo(size: size, color: G.mute, height: 1.45),
);

/// "Gatewise" wordmark: no logo mark, Archivo 800 in emerald.
class Wordmark extends StatelessWidget {
  final double size;
  final Color color;
  const Wordmark({super.key, this.size = 26, this.color = G.em});
  @override
  Widget build(BuildContext context) => Text(
    'Gatewise',
    style: archivo(size: size, weight: FontWeight.w800, spacing: -size * .04, color: color, height: 1),
  );
}

class FieldLabel extends StatelessWidget {
  final String text;
  const FieldLabel(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 6),
    child: Text(text, style: archivo(size: 14, weight: FontWeight.w600)),
  );
}

class PhoneField extends StatelessWidget {
  final TextEditingController controller;
  const PhoneField({super.key, required this.controller});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: G.line, width: 1.5),
        ),
        child: Row(
          children: [
            // Nigerian flag
            Container(
              width: 22,
              height: 15,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                border: Border.all(color: G.line),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: ColoredBox(color: Color(0xFF008751))),
                  Expanded(child: ColoredBox(color: Colors.white)),
                  Expanded(child: ColoredBox(color: Color(0xFF008751))),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text('+234', style: archivo(weight: FontWeight.w600)),
          ],
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: TextField(
          controller: controller,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumberNational],
          decoration: const InputDecoration(hintText: '803 555 0142'),
        ),
      ),
    ],
  );
}

class CountryField extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const CountryField({super.key, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    final options = countries.contains(value) ? countries : [value, ...countries];
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      menuMaxHeight: 360,
      borderRadius: BorderRadius.circular(14),
      icon: const Icon(Icons.keyboard_arrow_down_rounded, color: G.mute),
      style: archivo(color: G.ink),
      items: [for (final c in options) DropdownMenuItem(value: c, child: Text(c))],
      onChanged: (v) => v == null ? null : onChanged(v),
    );
  }
}

/// Simple email check for forms. Empty is not valid.
bool isEmail(String s) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s.trim());

class BackBtn extends StatelessWidget {
  final VoidCallback? onTap;
  const BackBtn({super.key, this.onTap});
  @override
  Widget build(BuildContext context) => Material(
    color: G.soft,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap ?? () => Navigator.of(context).maybePop(),
      child: const SizedBox(
        width: 44,
        height: 44,
        child: Icon(Icons.arrow_back_rounded, color: G.ink, size: 20, semanticLabel: 'Back'),
      ),
    ),
  );
}

class Dots extends StatelessWidget {
  final int active, count;
  final MainAxisAlignment align;
  const Dots(this.active, {super.key, this.count = 3, this.align = MainAxisAlignment.center});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: align,
    children: List.generate(
      count,
      (i) => AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 6),
        width: i == active ? 22 : 6,
        height: 6,
        decoration: BoxDecoration(color: i == active ? G.em : const Color(0xFFBCDCCD), borderRadius: BorderRadius.circular(3)),
      ),
    ),
  );
}

/// A row of option buttons, like the web app's .seg
class Seg<T> extends StatelessWidget {
  final List<(T, String)> options;
  final T? value;
  final ValueChanged<T> onChanged;
  final bool enabled;
  const Seg({super.key, required this.options, required this.value, required this.onChanged, this.enabled = true});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (i, o) in options.indexed) ...[
        if (i > 0) const SizedBox(width: 8),
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: enabled ? () => onChanged(o.$1) : null,
            child: Container(
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: o.$1 == value ? G.mint : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: o.$1 == value ? G.em : G.line, width: 1.5),
              ),
              child: Text(
                o.$2,
                style: archivo(size: 14, weight: FontWeight.w600, color: o.$1 == value ? G.em : G.ink),
              ),
            ),
          ),
        ),
      ],
    ],
  );
}

class Tag extends StatelessWidget {
  final String text;
  final Color bg, fg;
  const Tag(this.text, {super.key, this.bg = G.okBg, this.fg = G.okInk});
  factory Tag.forPass(Pass p) => switch (p.state) {
    PassState.active => const Tag('Active'),
    PassState.expired => const Tag('Expired', bg: G.badBg, fg: G.badInk),
    PassState.used => const Tag('Used', bg: G.line, fg: G.mute),
    PassState.revoked => const Tag('Revoked', bg: G.line, fg: G.mute),
  };
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
    child: Text(
      text,
      style: archivo(size: 12, weight: FontWeight.w700, color: fg),
    ),
  );
}

class DirTag extends StatelessWidget {
  final bool isIn;
  const DirTag(this.isIn, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    width: 38,
    padding: const EdgeInsets.symmetric(vertical: 3),
    alignment: Alignment.center,
    decoration: BoxDecoration(color: isIn ? G.okBg : G.line, borderRadius: BorderRadius.circular(8)),
    child: Text(
      isIn ? 'In' : 'Out',
      style: archivo(size: 12, weight: FontWeight.w800, color: isIn ? G.okInk : G.mute),
    ),
  );
}

/// One line in a list: optional leading, title, subtitle, trailing. Thin divider below.
class Row3 extends StatelessWidget {
  final Widget? leading, trailing;
  final String title, subtitle;
  final VoidCallback? onTap;
  final bool last;
  final Color? titleColor, subColor, lineColor;
  final TextStyle? titleStyle;
  const Row3({
    super.key,
    this.leading,
    this.trailing,
    required this.title,
    this.subtitle = '',
    this.onTap,
    this.last = false,
    this.titleColor,
    this.subColor,
    this.lineColor,
    this.titleStyle,
  });
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: lineColor ?? const Color(0xFFEAF1ED))),
      ),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 12)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: titleStyle ?? archivo(size: 14, weight: FontWeight.w600, color: titleColor ?? G.ink),
                ),
                if (subtitle.isNotEmpty) Text(subtitle, style: archivo(size: 12, color: subColor ?? G.mute)),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    ),
  );
}

class TxTile extends StatelessWidget {
  final WalletTx t;
  final bool last;
  const TxTile(this.t, {super.key, this.last = false});
  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = switch (t.kind) {
      'topup' => (const Color(0xFFE3F6EA), const Color(0xFF0B7A3E), Icons.add_rounded),
      'levy' => (G.peach, const Color(0xFF8A4A10), Icons.receipt_long_rounded),
      _ => (const Color(0xFFFFF3C4), const Color(0xFFA37800), Icons.bolt_rounded),
    };
    final ok = t.status == 'success';
    final status = ok ? '' : (t.status == 'pending' ? ' · Pending' : ' · Failed, refunded');
    return Row3(
      last: last,
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: fg, size: 18),
      ),
      title: t.title,
      subtitle: '${t.description.isEmpty ? '' : '${t.description} · '}${dateTime(t.createdAt)}$status',
      trailing: Text(
        '${t.amount > 0 ? '+' : '−'}${naira(t.amount.abs())}',
        style: archivo(
          size: 14,
          weight: FontWeight.w700,
          color: t.amount > 0 ? const Color(0xFF0B7A3E) : G.ink,
        ).copyWith(decoration: ok ? null : TextDecoration.lineThrough),
      ),
    );
  }
}

class Empty extends StatelessWidget {
  final String text;
  final Color color;
  const Empty(this.text, {super.key, this.color = G.mute});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 18),
    child: Center(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: archivo(size: 14, color: color),
      ),
    ),
  );
}

/// A bottom sheet with the app's padding. The builder gets a setState for the sheet.
Future<T?> showGwSheet<T>(BuildContext context, Widget Function(BuildContext, StateSetter) builder) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  builder: (ctx) => StatefulBuilder(
    builder: (ctx, setS) => Padding(
      padding: EdgeInsets.fromLTRB(18, 0, 18, MediaQuery.of(ctx).viewInsets.bottom + 22),
      child: SingleChildScrollView(child: builder(ctx, setS)),
    ),
  ),
);

/// Label/value rows used for payment summaries.
class SumTable extends StatelessWidget {
  final List<(String, String)> rows;
  final int boldFrom;
  const SumTable(this.rows, {super.key, this.boldFrom = 999});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(
      children: [
        for (final (i, r) in rows.indexed)
          Container(
            padding: EdgeInsets.only(top: i == boldFrom ? 6 : 2, bottom: 2),
            margin: EdgeInsets.only(top: i == boldFrom ? 4 : 0),
            decoration: i == boldFrom
                ? const BoxDecoration(
                    border: Border(top: BorderSide(color: G.line)),
                  )
                : null,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    r.$1,
                    style: archivo(size: 14, color: i >= boldFrom ? G.ink : const Color(0xFF3A4C44), weight: i >= boldFrom ? FontWeight.w800 : FontWeight.w400),
                  ),
                ),
                Text(
                  r.$2,
                  style: archivo(size: 14, color: i >= boldFrom ? G.ink : const Color(0xFF3A4C44), weight: i >= boldFrom ? FontWeight.w800 : FontWeight.w400),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
