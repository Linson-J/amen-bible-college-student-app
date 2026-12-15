import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/state.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import 'common.dart';

String _digits(String s) => s.replaceAll(RegExp(r'[^0-9]'), '');

/// WhatsApp / Email sheet. A button is hidden when its detail is missing.
/// [message] overrides the WhatsApp text (e.g. "I would like to enrol in …").
Future<void> showContactSheet(BuildContext context, WidgetRef ref, {String? title, String? message}) async {
  final contact = await ref.read(contactProvider.future);
  if (!context.mounted) return;
  final wa = '${contact['whatsapp'] ?? ''}'.trim();
  final mail = '${contact['email'] ?? ''}'.trim();
  final text = message ?? '${contact['whatsapp_message'] ?? ''}';
  final hours = '${contact['office_hours'] ?? ''}'.trim();

  Future<void> open(Uri u) async {
    final ok = await launchUrl(u, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) toast(context, tr('err_generic'));
  }

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title ?? tr('contact_office'), style: spectral(22)),
          if (hours.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('${tr('office_hours')}: $hours', style: figtree(14, color: C.muted)),
          ],
          const SizedBox(height: 16),
          if (wa.isEmpty && mail.isEmpty) Text(tr('contact_missing'), style: figtree(15, color: C.muted)),
          if (wa.isNotEmpty) ...[
            AppButton(tr('whatsapp'), icon: Icons.chat_outlined, onPressed: () {
              Navigator.pop(ctx);
              open(Uri.https('wa.me', '/${_digits(wa)}', text.isEmpty ? null : {'text': text}));
            }),
            const SizedBox(height: 10),
          ],
          if (mail.isNotEmpty) ...[
            AppButton.outline(tr('email'), icon: Icons.mail_outline, onPressed: () {
              Navigator.pop(ctx);
              open(Uri(scheme: 'mailto', path: mail, query: text.isEmpty ? null : 'body=${Uri.encodeComponent(text)}'));
            }),
            const SizedBox(height: 6),
          ],
          Center(child: TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('cancel'), style: figtree(15, color: C.muted)))),
        ]),
      ),
    ),
  );
}
