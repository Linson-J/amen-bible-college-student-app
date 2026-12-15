import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/strings.dart';
import '../core/theme.dart';

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final Color bg, fg;
  final Color? border;
  final IconData? icon;
  const AppButton(this.label,
      {super.key, this.onPressed, this.loading = false, this.bg = C.blue, this.fg = Colors.white, this.border, this.icon});

  const AppButton.outline(this.label, {super.key, this.onPressed, this.loading = false, this.icon})
      : bg = Colors.white, fg = C.blue, border = C.blue;

  @override
  Widget build(BuildContext context) {
    final off = onPressed == null || loading;
    return SizedBox(
      height: 52,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: off ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: bg.withValues(alpha: .55),
          disabledForegroundColor: fg.withValues(alpha: .7),
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: border == null ? BorderSide.none : BorderSide(color: border!, width: 1.5)),
        ),
        child: loading
            ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
            : Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
                Flexible(child: Text(label, style: figtree(16, w: FontWeight.w600, color: fg), overflow: TextOverflow.ellipsis)),
              ]),
      ),
    );
  }
}

class AppField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hint, error;
  final bool obscure;
  final TextInputType? keyboard;
  final int maxLines;
  final Widget? suffix;
  final bool readOnly;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? formatters;
  const AppField(this.label, this.controller,
      {super.key, this.hint, this.error, this.obscure = false, this.keyboard, this.maxLines = 1, this.suffix,
       this.readOnly = false, this.onTap, this.onChanged, this.formatters});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: figtree(13, w: FontWeight.w600)),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            obscureText: obscure,
            keyboardType: keyboard,
            maxLines: obscure ? 1 : maxLines,
            readOnly: readOnly,
            onTap: onTap,
            onChanged: onChanged,
            inputFormatters: formatters,
            style: figtree(15),
            decoration: InputDecoration(hintText: hint, errorText: error, errorMaxLines: 3, suffixIcon: suffix),
          ),
        ]),
      );
}

class PasswordField extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final String? error;
  const PasswordField(this.label, this.controller, {super.key, this.error});
  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool hide = true;
  @override
  Widget build(BuildContext context) => AppField(widget.label, widget.controller,
      obscure: hide,
      error: widget.error,
      suffix: IconButton(
        tooltip: hide ? 'Show password' : 'Hide password',
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        icon: Icon(hide ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: C.muted, size: 20),
        onPressed: () => setState(() => hide = !hide),
      ));
}

/// Only three words are ever shown to a student: Pending, Approved, Rejected.
class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});
  @override
  Widget build(BuildContext context) {
    final (text, bg, fg) = switch (status) {
      'approved' => (tr('approved'), C.greenSoft, C.green),
      'rejected' => (tr('rejected'), C.redSoft, C.red),
      _ => (tr('pending'), C.pendingBg, C.pendingFg), // everything else is Pending
    };
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(text, style: figtree(12, w: FontWeight.w700, color: fg)),
    );
  }
}

class KeyValueRow extends StatelessWidget {
  final String k, v;
  const KeyValueRow(this.k, this.v, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(k, style: figtree(14, color: C.muted)),
          const SizedBox(width: 16),
          Expanded(child: Text(v, textAlign: TextAlign.right, style: figtree(14, w: FontWeight.w700))),
        ]),
      );
}

class CopyRow extends StatelessWidget {
  final String label, value;
  const CopyRow(this.label, this.value, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: figtree(12, color: C.muted)),
              Text(value, style: figtree(15, w: FontWeight.w700)),
            ]),
          ),
          IconButton(
            tooltip: 'Copy $label',
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            icon: const Icon(Icons.copy_rounded, size: 20, color: C.blue),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: value));
              toast(context, tr('copied'));
            },
          ),
        ]),
      );
}

class EmptyState extends StatelessWidget {
  final String text;
  const EmptyState(this.text, {super.key});
  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.all(40), child: Center(child: Text(text, textAlign: TextAlign.center, style: spectral(18, color: C.muted))));
}

class ErrorState extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;
  const ErrorState(this.error, this.onRetry, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(error is Exception ? '$error' : tr('err_generic'), textAlign: TextAlign.center, style: figtree(15, color: C.muted)),
            const SizedBox(height: 12),
            TextButton(onPressed: onRetry, child: Text(tr('try_again'), style: figtree(15, w: FontWeight.w700, color: C.blue))),
          ]),
        ),
      );
}

class Skeleton extends StatelessWidget {
  final double height;
  const Skeleton({super.key, this.height = 88});
  @override
  Widget build(BuildContext context) => Container(
      height: height, margin: const EdgeInsets.fromLTRB(22, 0, 22, 12),
      decoration: BoxDecoration(color: C.segmentTrack.withValues(alpha: .7), borderRadius: BorderRadius.circular(18)));
}

class Logo extends StatelessWidget {
  final double size;
  final bool ring;
  const Logo(this.size, {super.key, this.ring = false});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: ring ? Border.all(color: C.gold, width: 4) : null),
        // Swap for Image.asset('assets/logo.png') once the college logo is added.
        child: Icon(Icons.auto_stories_outlined, color: C.blue, size: size * .5),
      );
}

class Avatar extends StatelessWidget {
  final String initials;
  final double size;
  const Avatar(this.initials, {super.key, this.size = 88});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: C.blue, shape: BoxShape.circle, border: Border.all(color: C.gold, width: 3)),
        child: Text(initials, style: spectral(size * .34, color: Colors.white)),
      );
}

/// The red bookmark ribbon (14 × 20) that marks "where you are".
class Ribbon extends StatelessWidget {
  const Ribbon({super.key});
  @override
  Widget build(BuildContext context) => ClipPath(clipper: _RibbonClip(), child: Container(width: 14, height: 20, color: C.red));
}

class _RibbonClip extends CustomClipper<Path> {
  @override
  Path getClip(Size s) => Path()
    ..moveTo(0, 0)
    ..lineTo(s.width, 0)
    ..lineTo(s.width, s.height)
    ..lineTo(s.width / 2, s.height - 5)
    ..lineTo(0, s.height)
    ..close();
  @override
  bool shouldReclip(covariant CustomClipper<Path> o) => false;
}

class ProgressBar extends StatelessWidget {
  final double value;
  final Color color;
  const ProgressBar(this.value, {super.key, this.color = C.green});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: LinearProgressIndicator(value: value.clamp(0, 1), minHeight: 6, backgroundColor: C.progressTrack, color: color),
      );
}

class SegmentedTabs extends StatelessWidget {
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  const SegmentedTabs(this.labels, this.index, this.onChanged, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        height: 44,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(color: C.segmentTrack, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: i == index ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(10)),
                  child: Text(labels[i], style: figtree(14, w: i == index ? FontWeight.w700 : FontWeight.w500, color: i == index ? C.blue : C.muted)),
                ),
              ),
            ),
        ]),
      );
}

class ScreenTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  const ScreenTitle(this.title, {super.key, this.subtitle, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 14),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: spectral(26)),
              if (subtitle case final st?) Text(st, style: figtree(14, color: C.muted)),
            ]),
          ),
          ?trailing,
        ]),
      );
}

/// Pushed-screen header: back chevron + title.
class BackHeader extends StatelessWidget {
  final String title;
  const BackHeader(this.title, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 22, 8),
        child: Row(children: [
          IconButton(
              tooltip: 'Back',
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              icon: const Icon(Icons.chevron_left_rounded, size: 30),
              onPressed: () => Navigator.of(context).maybePop()),
          Expanded(child: Text(title, style: spectral(22), overflow: TextOverflow.ellipsis)),
        ]),
      );
}

void toast(BuildContext c, String msg) => ScaffoldMessenger.of(c)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
