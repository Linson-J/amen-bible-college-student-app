import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api.dart';
import '../../core/state.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// [forced] = first sign-in: not skippable, no back button.
class ChangePasswordPage extends ConsumerStatefulWidget {
  final bool forced;
  const ChangePasswordPage({super.key, this.forced = false});
  @override
  ConsumerState<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends ConsumerState<ChangePasswordPage> {
  final current = TextEditingController();
  final next = TextEditingController();
  final confirm = TextEditingController();
  bool busy = false;
  String? eCurrent, eNext, eConfirm, eGeneral;

  bool strong(String p) => p.length >= 8 && RegExp(r'[a-z]').hasMatch(p) && RegExp(r'[A-Z]').hasMatch(p) && RegExp(r'\d').hasMatch(p);

  Future<void> submit() async {
    setState(() {
      eCurrent = current.text.isEmpty ? tr('v_required') : null;
      eNext = strong(next.text) ? null : tr('password_weak');
      eConfirm = confirm.text == next.text ? null : tr('password_mismatch');
      eGeneral = null;
    });
    if (eCurrent != null || eNext != null || eConfirm != null) return;
    setState(() => busy = true);
    try {
      await ref.read(apiProvider).put('/auth/password', {
        'current_password': current.text,
        'password': next.text,
        'password_confirmation': confirm.text,
      });
      if (widget.forced) {
        // this device's token stays valid (other devices are signed out by the server)
        await ref.read(authProvider.notifier).passwordChanged();
      } else if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        eCurrent = e.field('current_password');
        eNext = e.field('password');
        eGeneral = (eCurrent == null && eNext == null) ? e.friendly : null;
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !widget.forced,
        child: Scaffold(
          body: SafeArea(
            child: ListView(padding: const EdgeInsets.fromLTRB(22, 12, 22, 24), children: [
              if (!widget.forced) const BackHeader('') else const SizedBox(height: 24),
              Text(tr('change_password'), style: spectral(26)),
              const SizedBox(height: 6),
              Text(widget.forced ? tr('change_password_intro') : tr('password_rules'), style: figtree(14, color: C.muted)),
              const SizedBox(height: 20),
              PasswordField(tr('current_password'), current, error: eCurrent),
              PasswordField(tr('new_password'), next, error: eNext),
              PasswordField(tr('confirm_password'), confirm, error: eConfirm),
              Text(tr('password_rules'), style: figtree(13, color: C.muted)),
              if (eGeneral != null) ...[const SizedBox(height: 10), Text(eGeneral!, style: figtree(14, color: C.red))],
              const SizedBox(height: 20),
              AppButton(tr('save'), loading: busy, onPressed: submit),
              if (widget.forced)
                Center(
                  child: TextButton(
                    onPressed: () => ref.read(authProvider.notifier).signOut(),
                    child: Text(tr('sign_out'), style: figtree(14, color: C.muted)),
                  ),
                ),
            ]),
          ),
        ),
      );
}
