import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/format.dart';
import '../../core/state.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/secure_screen.dart';
import 'payment_detail_page.dart';
import 'submit_payment_page.dart';

Future<void> openSubmitPayment(BuildContext context, WidgetRef ref, {Map<String, dynamic>? resubmit, String? enrollmentUuid}) async {
  final ok = await Navigator.of(context)
      .push<bool>(MaterialPageRoute(builder: (_) => SubmitPaymentPage(resubmitOf: resubmit, enrollmentUuid: enrollmentUuid)));
  if (ok == true) {
    ref.invalidate(feesProvider);
    ref.invalidate(paymentsProvider);
    ref.invalidate(enrollmentsProvider);
    if (context.mounted) toast(context, tr('sent_for_approval'));
  }
}

class FeesPage extends ConsumerWidget {
  const FeesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fees = ref.watch(feesProvider);
    return SecureScreen(
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(feesProvider);
          ref.invalidate(enrollmentsProvider);
          await ref.read(feesProvider.future).catchError((_) => <Map<String, dynamic>>[]);
        },
        child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
          ScreenTitle(tr('fees')),
          fees.when(
            skipLoadingOnReload: true,
            loading: () => const Column(children: [Skeleton(height: 140), Skeleton(height: 72)]),
            error: (e, _) => ErrorState(e, () => ref.invalidate(feesProvider)),
            data: (l) => l.isEmpty ? EmptyState(tr('no_payments')) : Column(children: [for (final c in l) _course(context, ref, c)]),
          ),
        ]),
      ),
    );
  }

  Widget _course(BuildContext context, WidgetRef ref, Map<String, dynamic> c) {
    final fee = c['fee'] is Map ? Map<String, dynamic>.from(c['fee'] as Map) : <String, dynamic>{};
    final title = c['course'] is Map ? '${(c['course'] as Map)['title']}' : '';
    final payments = (c['payments'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.fromLTRB(22, 14, 22, 10), child: Text(title, style: spectral(21))),
      _balanceCard(context, ref, '${c['enrollment_uuid']}', fee),
      Padding(padding: const EdgeInsets.fromLTRB(22, 18, 22, 8), child: Text(tr('your_payments'), style: spectral(18))),
      if (payments.isEmpty) EmptyState(tr('no_payments')) else for (final p in payments) _row(context, ref, p),
    ]);
  }

  Widget _balanceCard(BuildContext context, WidgetRef ref, String enrollmentUuid, Map<String, dynamic> fee) {
    final cur = '${fee['currency'] ?? ''}';
    final notSet = fee['agreed'] == null || fee['status'] == 'not_set';
    final paid = num.tryParse('${fee['paid']}') ?? 0;
    final agreed = num.tryParse('${fee['agreed']}') ?? 0;
    final pending = num.tryParse('${fee['pending']}') ?? 0;
    final outstanding = num.tryParse('${fee['outstanding']}') ?? 0;
    final balance = num.tryParse('${fee['balance']}') ?? 0;
    final fullyPaid = !notSet && (fee['status'] == 'paid' || (agreed > 0 && balance <= 0));
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 22),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: C.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (notSet) ...[
          Text(tr('fee_not_set'), style: spectral(22, w: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(tr('fee_not_set_hint'), style: figtree(14, color: C.muted)),
        ] else ...[
          Row(children: [
            Expanded(child: Text(fullyPaid ? tr('fee_paid') : tr('balance_to_pay'), style: figtree(13, color: C.muted))),
            _feeChip(fullyPaid ? 'paid' : '${fee['status']}'),
          ]),
          Text(fullyPaid ? tr('fee_paid') : money(fee['balance'], cur),
              style: spectral(40, w: FontWeight.w700, color: fullyPaid ? C.green : C.ink)),
          const SizedBox(height: 8),
          ProgressBar(agreed > 0 ? paid / agreed : 0),
          const SizedBox(height: 8),
          Text(tr('paid_total', {'paid': money(paid, cur), 'total': money(agreed, cur)}), style: figtree(13, color: C.muted)),
          if (pending > 0) Text(tr('pending_amount', {'amount': money(pending, cur)}), style: figtree(13, color: C.pendingFg)),
          if (!fullyPaid && outstanding > 0) ...[
            const SizedBox(height: 16),
            AppButton(tr('submit_payment'), onPressed: () => openSubmitPayment(context, ref, enrollmentUuid: enrollmentUuid)),
          ],
        ],
      ]),
    );
  }

  Widget _feeChip(String status) {
    final (text, bg, fg) = switch (status) {
      'paid' => (tr('fee_paid'), C.greenSoft, C.green),
      'partial' => (tr('fee_partial'), C.pendingBg, C.pendingFg),
      _ => (tr('fee_unpaid'), C.redSoft, C.red),
    };
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(text, style: figtree(12, w: FontWeight.w700, color: fg)),
    );
  }

  Widget _row(BuildContext context, WidgetRef ref, Map<String, dynamic> p) {
    final status = '${p['status']}';
    return InkWell(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PaymentDetailPage('${p['uuid']}'))),
      child: Container(
        margin: const EdgeInsets.fromLTRB(22, 0, 22, 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(money(p['amount'], '${p['currency']}'), style: figtree(16, w: FontWeight.w700)),
                  if (p['is_partial'] == true) ...[const SizedBox(width: 8), PartialTag()],
                ]),
                Text('${fmtDate(p['paid_on'])} · ${methodLabel('${p['method']}')}', style: figtree(13, color: C.muted)),
              ]),
            ),
            StatusChip(status),
          ]),
          if (status == 'rejected') ...[
            if ('${p['rejection_reason'] ?? ''}'.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('${p['rejection_reason']}', style: figtree(13, w: FontWeight.w600, color: C.red)),
            ],
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(44, 44)),
                onPressed: () => openSubmitPayment(context, ref, resubmit: p),
                child: Text(tr('submit_again'), style: figtree(14, w: FontWeight.w700, color: C.blue)),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

class PartialTag extends StatelessWidget {
  const PartialTag({super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: C.pendingBg, borderRadius: BorderRadius.circular(999)),
        child: Text(tr('partial'), style: figtree(11, w: FontWeight.w700, color: C.pendingFg)),
      );
}
