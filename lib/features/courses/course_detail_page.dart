import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/format.dart';
import '../../core/state.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/contact_sheet.dart';

class CourseDetailPage extends ConsumerWidget {
  final String uuid;
  const CourseDetailPage(this.uuid, {super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(courseProvider(uuid));
    return Scaffold(
      body: c.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => SafeArea(child: Column(children: [const BackHeader(''), Expanded(child: ErrorState(e, () => ref.invalidate(courseProvider(uuid))))])),
        data: (d) {
          final enrolled = d['is_enrolled'] == true;
          final modules = (d['modules'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
          final elig = '${d['eligibility'] ?? ''}'.trim();
          return Column(children: [
            Expanded(
              child: ListView(padding: EdgeInsets.zero, children: [
                Container(
                  color: C.blue,
                  child: SafeArea(
                    bottom: false,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                        child: IconButton(
                          tooltip: 'Back',
                          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                          icon: const Icon(Icons.chevron_left_rounded, size: 30, color: Colors.white),
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 4, 22, 26),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${d['title']}', style: spectral(30, color: Colors.white)),
                          if ('${d['description'] ?? ''}'.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text('${d['description']}', style: figtree(15, color: C.heroSub, height: 1.4)),
                          ],
                        ]),
                      ),
                    ]),
                  ),
                ),
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(children: [
                    _cell(tr('length'), '${d['duration_label'] ?? '–'}'),
                    _cell(tr('fee'), d['fee_amount'] == null ? '–' : money(d['fee_amount'], '${d['fee_currency']}')),
                    _cell(tr('status'), enrolled ? tr('enrolled') : tr('not_enrolled')),
                  ]),
                ),
                Padding(padding: const EdgeInsets.fromLTRB(22, 22, 22, 8), child: Text(tr('modules'), style: spectral(21))),
                for (var i = 0; i < modules.length; i++)
                  Container(
                    margin: const EdgeInsets.fromLTRB(22, 0, 22, 8),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.line)),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: C.inputBorder, width: 1.5)),
                        child: Text('${i + 1}', style: figtree(13, w: FontWeight.w700, color: C.muted)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${modules[i]['title']}', style: figtree(15, w: FontWeight.w700)),
                          if ('${modules[i]['description'] ?? ''}'.isNotEmpty)
                            Text('${modules[i]['description']}', style: figtree(13, color: C.muted)),
                        ]),
                      ),
                    ]),
                  ),
                if (elig.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(tr('eligibility'), style: figtree(13, w: FontWeight.w700, color: C.muted)),
                      const SizedBox(height: 4),
                      Text(elig, style: figtree(15, height: 1.4)),
                    ]),
                  ),
                const SizedBox(height: 24),
              ]),
            ),
            // Students can never enrol themselves: the only action is "ask the office".
            if (!enrolled)
              Container(
                color: Colors.white,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 12, 22, 12),
                    child: AppButton(tr('ask_enrol'),
                        onPressed: () => showContactSheet(context, ref, message: tr('enrol_message', {'course': '${d['title']}'}))),
                  ),
                ),
              ),
          ]);
        },
      ),
    );
  }

  Widget _cell(String k, String v) => Expanded(
        child: Column(children: [
          Text(k, style: figtree(12, color: C.muted)),
          const SizedBox(height: 2),
          Text(v, textAlign: TextAlign.center, style: figtree(14, w: FontWeight.w700)),
        ]),
      );
}
