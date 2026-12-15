import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api.dart';
import '../../core/env.dart';
import '../../core/state.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/contact_sheet.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});
  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final login = TextEditingController();
  final password = TextEditingController();
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    final n = ref.read(authProvider).notice;
    if (n != null) error = tr(n);
  }

  Future<void> submit() async {
    if (login.text.trim().isEmpty || password.text.isEmpty) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ref.read(authProvider.notifier).login(login.text, password.text);
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.friendly;
        busy = false;
        password.clear(); // keep the typed login, clear the password
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.blue,
      body: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: MediaQuery.of(context).size.height),
          child: Column(children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 40),
                child: Column(children: [
                  const Logo(120, ring: true),
                  const SizedBox(height: 16),
                  Text(Env.appName, style: spectral(30, color: Colors.white), textAlign: TextAlign.center),
                  Text(tr('student_portal'), style: figtree(15, w: FontWeight.w600, color: C.gold)),
                ]),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
              decoration: const BoxDecoration(color: C.bg, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('greeting'), style: tamil(18)),
                Text(tr('welcome_back'), style: spectral(30)),
                const SizedBox(height: 20),
                AppField(tr('login_label'), login, keyboard: TextInputType.emailAddress),
                PasswordField(tr('password'), password),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(error!, style: figtree(14, w: FontWeight.w600, color: C.red)),
                  ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => showContactSheet(context, ref, title: tr('reset_title')),
                    child: Text(tr('forgot'), style: figtree(14, w: FontWeight.w600, color: C.blue)),
                  ),
                ),
                const SizedBox(height: 4),
                AppButton(tr('sign_in'), loading: busy, onPressed: submit),
                const SizedBox(height: 18),
                Center(
                  child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
                    Text(tr('new_to_amen'), style: figtree(14, color: C.muted)),
                    TextButton(
                      onPressed: () => showContactSheet(context, ref, title: tr('request_admission')),
                      child: Text(tr('request_admission'), style: figtree(14, w: FontWeight.w700, color: C.blue)),
                    ),
                  ]),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
