import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/state.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/contact_sheet.dart';
import '../../widgets/secure_screen.dart';
import 'payment_detail_page.dart';

const _routes = ['account', 'country_admin', 'pastor'];
const _currencies = ['CHF', 'EUR', 'INR'];
const _methods = ['cash', 'upi', 'bank_transfer'];
const _maxBytes = 5 * 1024 * 1024;
const _okExt = {'jpg', 'jpeg', 'png', 'webp', 'pdf'};

class SubmitPaymentPage extends ConsumerStatefulWidget {
  /// Set when re-submitting a rejected payment.
  final Map<String, dynamic>? resubmitOf;
  /// Course picked on the Fees screen.
  final String? enrollmentUuid;
  const SubmitPaymentPage({super.key, this.resubmitOf, this.enrollmentUuid});
  @override
  ConsumerState<SubmitPaymentPage> createState() => _SubmitPaymentPageState();
}

class _SubmitPaymentPageState extends ConsumerState<SubmitPaymentPage> {
  // One key per opened form, reused on retries: a double tap creates only one payment.
  final idemKey = const Uuid().v4();
  final amount = TextEditingController();
  final paidOn = TextEditingController();
  final reference = TextEditingController();
  final note = TextEditingController();
  final pastor = TextEditingController();
  final upiId = TextEditingController();
  final bankName = TextEditingController();
  final holder = TextEditingController();
  final last4 = TextEditingController();
  String route = 'account';
  String method = 'upi';
  String currency = 'EUR';
  String? enrollmentUuid;
  DateTime? date;
  final files = <XFile>[];
  Map<String, String> errors = {};
  bool busy = false;
  double progress = 0;
  CancelToken? cancel;
  bool _primed = false;

  @override
  void initState() {
    super.initState();
    final r = widget.resubmitOf;
    if (r != null) {
      route = _routes.contains('${r['route']}') ? '${r['route']}' : 'account';
      method = _methods.contains('${r['method']}') ? '${r['method']}' : 'upi';
      enrollmentUuid = r['course'] is Map ? '${(r['course'] as Map)['uuid']}' : null;
      upiId.text = '${r['upi_id'] ?? ''}';
      bankName.text = '${r['bank_name'] ?? ''}';
      holder.text = '${r['account_holder'] ?? ''}';
      last4.text = '${r['account_last4'] ?? ''}';
      note.text = '${r['note'] ?? ''}';
      if (_currencies.contains('${r['currency']}')) currency = '${r['currency']}';
      amount.text = '${r['amount'] ?? ''}';
      reference.text = '${r['reference'] ?? ''}';
      pastor.text = '${r['pastor_name'] ?? ''}';
    }
  }

  /// Fee position of the chosen course (server-computed).
  Map<String, dynamic>? _fee(List<Map<String, dynamic>> payable) {
    for (final e in payable) {
      if ('${e['uuid']}' == enrollmentUuid && e['fee'] is Map) return Map<String, dynamic>.from(e['fee'] as Map);
    }
    return null;
  }

  num _outstanding(Map<String, dynamic>? fee) => num.tryParse('${fee?['outstanding']}') ?? 0;

  /// Fill defaults once the enrolments have loaded.
  void _prime(List<Map<String, dynamic>> payable) {
    if (_primed || payable.isEmpty) return;
    _primed = true;
    final wanted = widget.enrollmentUuid ?? enrollmentUuid;
    enrollmentUuid = payable.any((e) => '${e['uuid']}' == wanted) ? wanted : '${payable.first['uuid']}';
    _applyFee(payable, prefill: widget.resubmitOf == null);
  }

  void _applyFee(List<Map<String, dynamic>> payable, {bool prefill = true}) {
    final fee = _fee(payable);
    if (fee == null) return;
    if (_currencies.contains('${fee['currency']}')) currency = '${fee['currency']}';
    final o = _outstanding(fee);
    if (prefill && o > 0) amount.text = o.toStringAsFixed(2);
  }

  Future<void> pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: date ?? now,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now,
    );
    if (d != null) {
      setState(() {
        date = d;
        paidOn.text = DateFormat('d MMM yyyy').format(d);
      });
    }
  }

  Future<void> addFiles() async {
    final room = 3 - files.length;
    if (room <= 0) {
      toast(context, tr('v_files_max'));
      return;
    }
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.photo_library_outlined), title: const Text('Photo library'), onTap: () => Navigator.pop(c, ImageSource.gallery)),
          ListTile(leading: const Icon(Icons.photo_camera_outlined), title: const Text('Camera'), onTap: () => Navigator.pop(c, ImageSource.camera)),
        ]),
      ),
    );
    if (source == null) return;
    final picker = ImagePicker();
    // Re-encoded as JPEG 85, resized to ≤ 2000 px: this also drops EXIF metadata.
    final picked = source == ImageSource.camera
        ? [?await picker.pickImage(source: source, maxWidth: 2000, maxHeight: 2000, imageQuality: 85)]
        : await picker.pickMultiImage(maxWidth: 2000, maxHeight: 2000, imageQuality: 85, limit: room);
    String? err;
    for (final f in picked.take(room)) {
      final ext = f.name.split('.').last.toLowerCase();
      if (!_okExt.contains(ext)) {
        err = tr('v_file_type');
      } else if (await f.length() > _maxBytes) {
        err = tr('v_file_size');
      } else {
        files.add(f);
      }
    }
    setState(() {
      if (err != null) {
        errors['proofs'] = err;
      } else {
        errors.remove('proofs');
      }
    });
  }

  bool validate(List<Map<String, dynamic>> active) {
    final e = <String, String>{};
    final amt = double.tryParse(amount.text.replaceAll(',', '.'));
    final fee = _fee(active);
    if (amt == null || amt <= 0 || amt > 100000 || !RegExp(r'^\d+([.,]\d{1,2})?$').hasMatch(amount.text.trim())) {
      e['amount'] = tr('v_amount');
    } else if (fee != null && amt > _outstanding(fee)) {
      e['amount'] = tr('v_exceeds', {'max': money(fee['outstanding'], '${fee['currency']}')});
    }
    if (date == null) {
      e['paid_on'] = tr('v_date');
    }
    final ref = reference.text.trim();
    if (method == 'bank_transfer' && ref.isNotEmpty && (ref.length > 100 || !RegExp(r'^[A-Za-z0-9\-_/ ]+$').hasMatch(ref))) {
      e['reference'] = tr('v_reference');
    }
    if (method == 'cash' && note.text.trim().isEmpty) e['note'] = tr('v_required');
    if (method == 'upi' && !RegExp(r'^[\w.\-]{2,}@[A-Za-z0-9.\-]{2,}$').hasMatch(upiId.text.trim())) e['upi_id'] = tr('v_upi');
    if (method == 'bank_transfer') {
      if (bankName.text.trim().isEmpty) e['bank_name'] = tr('v_required');
      if (holder.text.trim().isEmpty) e['account_holder'] = tr('v_required');
      if (last4.text.isNotEmpty && !RegExp(r'^\d{4}$').hasMatch(last4.text)) e['account_last4'] = tr('v_last4');
    }
    if (route == 'pastor' && pastor.text.trim().isEmpty) e['pastor_name'] = tr('v_required');
    if (method != 'cash' && files.isEmpty) e['proofs'] = tr('v_proof');
    if (active.length > 1 && enrollmentUuid == null) e['enrollment_uuid'] = tr('v_required');
    setState(() => errors = e);
    return e.isEmpty;
  }

  Future<void> submit(List<Map<String, dynamic>> active) async {
    if (!validate(active)) return;
    setState(() {
      busy = true;
      progress = 0;
    });
    cancel = CancelToken();
    try {
      final form = FormData.fromMap({
        'route': route,
        if (route == 'pastor') 'pastor_name': pastor.text.trim(),
        if (enrollmentUuid != null) 'enrollment_uuid': enrollmentUuid,
        'amount': amount.text.trim().replaceAll(',', '.'),
        'currency': currency,
        'method': method,
        'paid_on': DateFormat('yyyy-MM-dd').format(date!),
        if (method == 'bank_transfer' && reference.text.trim().isNotEmpty) 'reference': reference.text.trim(),
        if (method == 'cash') 'note': note.text.trim(),
        if (method == 'upi') 'upi_id': upiId.text.trim(),
        if (method == 'bank_transfer') ...{
          'bank_name': bankName.text.trim(),
          'account_holder': holder.text.trim(),
          if (last4.text.isNotEmpty) 'account_last4': last4.text,
        },
        if (widget.resubmitOf != null) 'resubmission_of_uuid': widget.resubmitOf!['uuid'],
      });
      for (final f in method == 'cash' ? <XFile>[] : files) {
        form.files.add(MapEntry('proofs[]', await MultipartFile.fromFile(f.path, filename: f.name)));
      }
      await ref.read(apiProvider).upload('/payments', form,
          idempotencyKey: idemKey,
          cancel: cancel,
          onProgress: (s, t) => setState(() => progress = t > 0 ? s / t : 0));
      if (mounted) Navigator.of(context).pop(true);
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.code == 'duplicate_request') {
        Navigator.of(context).pop(true); // already sent
        return;
      }
      // Keep the typed values; only field errors / a toast change.
      setState(() {
        busy = false;
        errors = {for (final k in e.errors.keys) k.replaceAll(RegExp(r'\.\d+$'), ''): e.field(k) ?? ''};
      });
      if (e.code == 'amount_exceeds_balance' && !errors.containsKey('amount')) errors['amount'] = e.message;
      if (e.errors.isEmpty && e.code != 'amount_exceeds_balance') toast(context, e.code == 'too_many_requests' ? tr('err_payments_limit') : e.friendly);
    } on DioException catch (e) {
      if (mounted) setState(() => busy = false);
      if (e.type != DioExceptionType.cancel && mounted) toast(context, tr('err_network'));
    }
  }

  Widget _dropdown<T>(String label, T value, List<T> items, String Function(T) text, ValueChanged<T?> onChanged, {String? error}) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: figtree(13, w: FontWeight.w600)),
          const SizedBox(height: 6),
          DropdownButtonFormField<T>(
            initialValue: value,
            isExpanded: true,
            decoration: InputDecoration(errorText: error),
            style: figtree(15),
            items: [for (final i in items) DropdownMenuItem(value: i, child: Text(text(i)))],
            onChanged: busy ? null : onChanged,
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final enr = ref.watch(enrollmentsProvider).value ?? [];
    // Only active courses with an agreed fee and something left to pay can receive a payment.
    final active = enr
        .where((e) => e['status'] == 'active' && e['fee'] is Map && (e['fee'] as Map)['agreed'] != null && _outstanding(Map<String, dynamic>.from(e['fee'] as Map)) > 0)
        .toList();
    if (enr.isNotEmpty) _prime(active);
    final fee = _fee(active);
    final after = fee == null ? null : _outstanding(fee) - (double.tryParse(amount.text.replaceAll(',', '.')) ?? 0);
    final me = ref.watch(meProvider).value;
    final contact = ref.watch(contactProvider).value;
    final acct = contact?['payment_account'];
    final code = '${me?['student_code'] ?? ''}';

    return SecureScreen(
      child: Scaffold(
        body: SafeArea(
          child: Column(children: [
            BackHeader(tr('submit_payment')),
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(22, 0, 22, 24), children: [
                Text(tr('payment_intro'), style: figtree(14, color: C.muted, height: 1.4)),
                const SizedBox(height: 14),
                if (acct is Map)
                  Container(
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.line)),
                    child: Column(children: [
                      if ('${acct['name'] ?? ''}'.isNotEmpty) CopyRow(tr('pay_to'), '${acct['name']}'),
                      if ('${acct['iban'] ?? ''}'.isNotEmpty) CopyRow(tr('iban'), '${acct['iban']}'),
                      if (code.isNotEmpty) CopyRow(tr('reference'), code),
                    ]),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: InkWell(
                      onTap: () => showContactSheet(context, ref),
                      child: Text(tr('ask_account'), style: figtree(14, w: FontWeight.w700, color: C.blue)),
                    ),
                  ),
                _dropdown<String>(tr('route'), route, _routes, routeLabel, (v) => setState(() {
                      route = v ?? 'account';
                    })),
                if (route == 'pastor') AppField(tr('pastor_name'), pastor, error: errors['pastor_name'], formatters: [LengthLimitingTextInputFormatter(150)]),
                if (active.length > 1)
                  _dropdown<String>(tr('course'), enrollmentUuid ?? '${active.first['uuid']}', [for (final a in active) '${a['uuid']}'],
                      (u) => '${(active.firstWhere((a) => '${a['uuid']}' == u)['course'] as Map)['title']}',
                      (v) => setState(() {
                            enrollmentUuid = v;
                            _applyFee(active);
                          }),
                      error: errors['enrollment_uuid']),
                if (active.isEmpty && enr.isNotEmpty)
                  Padding(padding: const EdgeInsets.only(bottom: 14), child: Text(tr('no_payable_course'), style: figtree(14, color: C.red))),
                AppField('${tr('amount')} (${symbolOnly(currency)})', amount,
                    keyboard: const TextInputType.numberWithOptions(decimal: true), error: errors['amount'], onChanged: (_) => setState(() {})),
                if (after != null && after >= 0 && errors['amount'] == null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Text(tr('balance_after', {'amount': money(after, currency)}), style: figtree(13, color: C.muted)),
                  ),
                _dropdown<String>(tr('method'), method == 'cash' ? 'cash' : 'online', ['cash', 'online'],
                    (m) => m == 'cash' ? tr('m_cash') : tr('m_online'), (v) => setState(() => method = v == 'cash' ? 'cash' : (method == 'cash' ? 'upi' : method))),
                if (method != 'cash')
                  _dropdown<String>(tr('online_how'), method, ['upi', 'bank_transfer'], methodLabel, (v) => setState(() => method = v ?? method)),
                AppField(tr('date_paid'), paidOn, readOnly: true, onTap: pickDate, error: errors['paid_on'], suffix: const Icon(Icons.calendar_today_outlined, size: 20)),
                if (method == 'cash')
                  AppField(tr('cash_note'), note, maxLines: 2, error: errors['note'], formatters: [LengthLimitingTextInputFormatter(500)]),
                if (method == 'upi')
                  AppField(tr('upi_id'), upiId, hint: tr('upi_hint'), error: errors['upi_id'], keyboard: TextInputType.emailAddress, formatters: [LengthLimitingTextInputFormatter(100)]),
                if (method == 'bank_transfer') ...[
                  AppField(tr('bank_name'), bankName, error: errors['bank_name'], formatters: [LengthLimitingTextInputFormatter(100)]),
                  AppField(tr('account_holder'), holder, error: errors['account_holder'], formatters: [LengthLimitingTextInputFormatter(150)]),
                  AppField(tr('account_last4'), last4,
                      error: errors['account_last4'], keyboard: TextInputType.number, formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)]),
                  AppField(tr('txn_id'), reference, error: errors['reference'], formatters: [LengthLimitingTextInputFormatter(100)]),
                ],
                if (method != 'cash') _uploadBox(),
                if (errors['proofs'] != null)
                  Padding(padding: const EdgeInsets.only(top: 6), child: Text(errors['proofs']!, style: figtree(13, color: C.red))),
                if (busy) ...[
                  const SizedBox(height: 14),
                  Row(children: [
                    Expanded(child: ProgressBar(progress, color: C.blue)),
                    TextButton(onPressed: () => cancel?.cancel(), child: Text(tr('cancel'), style: figtree(14, color: C.red))),
                  ]),
                ],
                const SizedBox(height: 16),
                AppButton(tr('submit_approval'), loading: busy, onPressed: () => submit(active)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  String symbolOnly(String c) => switch (c) { 'EUR' => '€', 'INR' => '₹', _ => c };

  Widget _uploadBox() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InkWell(
          onTap: busy ? null : addFiles,
          borderRadius: BorderRadius.circular(14),
          child: CustomPaint(
            painter: _DashedBorder(),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 22),
              decoration: BoxDecoration(color: C.uploadFill, borderRadius: BorderRadius.circular(14)),
              child: Column(children: [
                const Icon(Icons.add_photo_alternate_outlined, color: C.blue, size: 30),
                const SizedBox(height: 6),
                Text(tr('add_screenshot'), style: figtree(15, w: FontWeight.w700, color: C.blue)),
                Text(tr('screenshot_hint'),
                    textAlign: TextAlign.center, style: figtree(12, color: C.muted)),
              ]),
            ),
          ),
        ),
        for (var i = 0; i < files.length; i++)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(File(files[i].path), width: 44, height: 44, fit: BoxFit.cover)),
            title: Text(files[i].name, overflow: TextOverflow.ellipsis, style: figtree(14)),
            trailing: IconButton(
              tooltip: 'Remove',
              icon: const Icon(Icons.close_rounded),
              onPressed: busy ? null : () => setState(() => files.removeAt(i)),
            ),
          ),
      ]);
}

class _DashedBorder extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = C.uploadBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14)));
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 6), paint);
        d += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
