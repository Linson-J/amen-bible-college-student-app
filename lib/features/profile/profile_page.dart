import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/format.dart';
import '../../core/state.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/contact_sheet.dart';
import '../auth/change_password_page.dart';

/// Bumped when the language changes so the whole app rebuilds with new strings.
class LangNotifier extends Notifier<String> {
  @override
  String build() => currentLang;
  Future<void> set(String l) async {
    await saveLang(l);
    state = l;
  }
}

final langProvider = NotifierProvider<LangNotifier, String>(LangNotifier.new);

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider);
    final enr = ref.watch(enrollmentsProvider).value ?? [];
    final active = enr.where((e) => e['status'] == 'active').toList();
    final courseTitle = active.isEmpty ? '' : '${(active.first['course'] as Map)['title']}';
    final d = me.value;

    Widget row(IconData icon, String label, VoidCallback onTap, {Color color = C.ink}) => InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
            child: Row(children: [
              Icon(icon, size: 22, color: color == C.ink ? C.muted : color),
              const SizedBox(width: 14),
              Expanded(child: Text(label, style: figtree(15, w: FontWeight.w600, color: color))),
              if (color == C.ink) const Icon(Icons.chevron_right_rounded, color: C.muted),
            ]),
          ),
        );

    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      const SizedBox(height: 24),
      Center(child: Avatar(initials(d?['name'] as String?))),
      const SizedBox(height: 12),
      Center(child: Text('${d?['name'] ?? ''}', style: spectral(26))),
      if ('${d?['student_code'] ?? ''}'.isNotEmpty) Center(child: Text('${tr('student_id')} ${d!['student_code']}', style: figtree(14, color: C.muted))),
      if (courseTitle.isNotEmpty) Center(child: Text(courseTitle, style: figtree(14, color: C.muted))),
      const SizedBox(height: 22),
      Container(
        margin: const EdgeInsets.symmetric(horizontal: 22),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: C.line)),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          row(Icons.badge_outlined, tr('personal_details'), () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => _PersonalDetails(d)))),
          row(Icons.language, tr('language'), () => _pickLanguage(context, ref)),
          row(Icons.chat_outlined, tr('contact_whatsapp'), () => showContactSheet(context, ref)),
          row(Icons.lock_outline, tr('change_password'), () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChangePasswordPage()))),
          row(Icons.logout, tr('sign_out'), () => ref.read(authProvider.notifier).signOut(), color: C.red),
        ]),
      ),
    ]);
  }

  void _pickLanguage(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final l in const [('en', 'English'), ('ta', 'தமிழ்')])
            ListTile(
              title: Text(l.$2, style: figtree(16, w: FontWeight.w600)),
              trailing: currentLang == l.$1 ? const Icon(Icons.check, color: C.blue) : null,
              onTap: () {
                Navigator.pop(c);
                ref.read(langProvider.notifier).set(l.$1);
              },
            ),
        ]),
      ),
    );
  }
}

class _PersonalDetails extends StatelessWidget {
  final Map<String, dynamic>? d;
  const _PersonalDetails(this.d);
  @override
  Widget build(BuildContext context) {
    String v(String k) => '${d?[k] ?? ''}'.isEmpty ? '–' : '${d![k]}';
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          BackHeader(tr('personal_details')),
          Expanded(
            child: ListView(padding: const EdgeInsets.symmetric(horizontal: 22), children: [
              KeyValueRow(tr('name'), v('name')),
              KeyValueRow(tr('student_id'), v('student_code')),
              KeyValueRow(tr('email'), v('email')),
              KeyValueRow(tr('phone'), v('phone')),
              KeyValueRow(tr('address'), v('address')),
              const SizedBox(height: 16),
              Text(tr('personal_hint'), style: figtree(14, color: C.muted)),
            ]),
          ),
        ]),
      ),
    );
  }
}
