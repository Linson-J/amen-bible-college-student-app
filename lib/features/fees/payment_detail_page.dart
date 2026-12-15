import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/format.dart';
import '../../core/state.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/secure_screen.dart';
import 'fees_page.dart';

String routeLabel(String r) => switch (r) {
      'country_admin' => tr('route_country_admin'),
      'pastor' => tr('route_pastor'),
      _ => tr('route_account'),
    };

String methodLabel(String m) => switch (m) {
      'cash' => tr('m_cash'),
      'twint' => tr('m_twint'),
      'upi' => tr('m_upi'),
      'other' => tr('m_other'),
      _ => tr('m_bank_transfer'),
    };

class PaymentDetailPage extends ConsumerWidget {
  final String uuid;
  const PaymentDetailPage(this.uuid, {super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(paymentProvider(uuid));
    return SecureScreen(
      child: Scaffold(
        body: SafeArea(
          child: Column(children: [
            BackHeader(tr('payment')),
            Expanded(
              child: p.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => ErrorState(e, () => ref.invalidate(paymentProvider(uuid))),
                data: (d) {
                  final status = '${d['status']}';
                  final proofs = (d['proofs'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
                  return ListView(padding: const EdgeInsets.fromLTRB(22, 4, 22, 24), children: [
                    Row(children: [
                      Expanded(child: Text(money(d['amount'], '${d['currency']}'), style: spectral(34, w: FontWeight.w700))),
                      StatusChip(status),
                    ]),
                    if (d['is_partial'] == true) const Padding(padding: EdgeInsets.only(top: 8), child: Align(alignment: Alignment.centerLeft, child: PartialTag())),
                    if (status == 'rejected' && '${d['rejection_reason'] ?? ''}'.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(top: 12),
                        padding: const EdgeInsets.all(12),
                        width: double.infinity,
                        decoration: BoxDecoration(color: C.redSoft, borderRadius: BorderRadius.circular(12)),
                        child: Text('${tr('reason')}: ${d['rejection_reason']}', style: figtree(14, w: FontWeight.w600, color: C.red)),
                      ),
                    const SizedBox(height: 12),
                    if (d['course'] is Map) KeyValueRow(tr('course'), '${(d['course'] as Map)['title']}'),
                    KeyValueRow(tr('paid_on'), fmtDate(d['paid_on'])),
                    KeyValueRow(tr('payment_id'), '${d['reference'] ?? '–'}'),
                    KeyValueRow(tr('route'), routeLabel('${d['route']}')),
                    if ('${d['pastor_name'] ?? ''}'.isNotEmpty) KeyValueRow(tr('pastor_name'), '${d['pastor_name']}'),
                    KeyValueRow(tr('method'), methodLabel('${d['method']}')),
                    if ('${d['upi_id'] ?? ''}'.isNotEmpty) KeyValueRow(tr('upi_id'), '${d['upi_id']}'),
                    if ('${d['bank_name'] ?? ''}'.isNotEmpty) KeyValueRow(tr('bank_name'), '${d['bank_name']}'),
                    if ('${d['account_holder'] ?? ''}'.isNotEmpty) KeyValueRow(tr('account_holder'), '${d['account_holder']}'),
                    if ('${d['account_last4'] ?? ''}'.isNotEmpty) KeyValueRow(tr('account_last4'), '••••${d['account_last4']}'),
                    if ('${d['note'] ?? ''}'.isNotEmpty) KeyValueRow(tr('note').replaceAll(' (optional)', ''), '${d['note']}'),
                    if (proofs.isNotEmpty) ...[
                      Padding(padding: const EdgeInsets.only(top: 20, bottom: 8), child: Text(tr('screenshots'), style: spectral(20))),
                      for (final pr in proofs) _Proof(uuid, pr),
                    ],
                    if (status == 'rejected') ...[
                      const SizedBox(height: 20),
                      AppButton(tr('submit_again'), onPressed: () => openSubmitPayment(context, ref, resubmit: d)),
                    ],
                  ]);
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Signed URL lives 5 minutes; held in memory only, never written to disk by us.
class _Proof extends ConsumerStatefulWidget {
  final String paymentUuid;
  final Map<String, dynamic> proof;
  const _Proof(this.paymentUuid, this.proof);
  @override
  ConsumerState<_Proof> createState() => _ProofState();
}

class _ProofState extends ConsumerState<_Proof> {
  late Future<String> url = _load();

  Future<String> _load() async {
    final r = await ref.read(apiProvider).get('/payments/${widget.paymentUuid}/proofs/${widget.proof['uuid']}');
    return '${(r['data'] ?? r)['url']}';
  }

  @override
  Widget build(BuildContext context) {
    final isPdf = '${widget.proof['mime']}'.contains('pdf');
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      constraints: const BoxConstraints(minHeight: 80),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: C.line)),
      clipBehavior: Clip.antiAlias,
      child: isPdf
          ? ListTile(leading: const Icon(Icons.picture_as_pdf_outlined, color: C.blue), title: Text('PDF', style: figtree(15)))
          : FutureBuilder<String>(
              future: url,
              builder: (_, s) {
                if (s.hasError) {
                  return ErrorState(s.error!, () => setState(() => url = _load()));
                }
                if (!s.hasData) return const SizedBox(height: 120, child: Center(child: CircularProgressIndicator()));
                return Image.network(s.data!, fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const SizedBox(height: 80, child: Center(child: Icon(Icons.broken_image_outlined, color: C.muted))));
              },
            ),
    );
  }
}
