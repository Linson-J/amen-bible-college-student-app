import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/format.dart';
import '../../core/state.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/contact_sheet.dart';
import '../courses/course_detail_page.dart';
import '../notifications/notifications_page.dart';
import '../shell.dart';

final versesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final raw = await rootBundle.loadString('assets/verses.json');
  return (jsonDecode(raw) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
});

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider).value;
    final enr = ref.watch(enrollmentsProvider);
    final ann = ref.watch(announcementsProvider);
    final notes = ref.watch(notificationsProvider).value ?? [];
    final unread = notes.any((n) => n['read'] == false);
    final verse = ref.watch(versesProvider).value;
    final active = (enr.value ?? []).where((e) => e['status'] == 'active').toList();
    final current = active.isNotEmpty ? active.first : ((enr.value ?? []).isNotEmpty ? enr.value!.first : null);

    Future<void> refresh() async {
      ref.invalidate(meProvider);
      ref.invalidate(enrollmentsProvider);
      ref.invalidate(feesProvider);
      ref.invalidate(announcementsProvider);
      ref.invalidate(notificationsProvider);
      await ref.read(enrollmentsProvider.future).catchError((_) => <Map<String, dynamic>>[]);
    }

    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 14, 8),
          child: Row(children: [
            const Logo(44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('vanakkam'), style: figtree(13, color: C.muted)),
                Text(firstWord(me?['name'] as String?), style: figtree(18, w: FontWeight.w700)),
              ]),
            ),
            IconButton(
              tooltip: tr('notifications'),
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsPage())),
              icon: Stack(clipBehavior: Clip.none, children: [
                const Icon(Icons.notifications_none_rounded, size: 28),
                if (unread)
                  Positioned(
                    right: 1,
                    top: 1,
                    child: Container(width: 10, height: 10, decoration: BoxDecoration(color: C.red, shape: BoxShape.circle, border: Border.all(color: C.bg, width: 1.5))),
                  ),
              ]),
            ),
          ]),
        ),
        if (verse != null && verse.isNotEmpty) _verse(verse[(DateTime.now().difference(DateTime(DateTime.now().year)).inDays) % verse.length]),
        enr.when(
          skipLoadingOnReload: true,
          loading: () => const Skeleton(height: 140),
          error: (e, _) => ErrorState(e, () => ref.invalidate(enrollmentsProvider)),
          data: (_) => current == null ? _noEnrolment(context, ref) : _courseCard(context, current),
        ),
        _feeBanner(ref, current),
        Padding(padding: const EdgeInsets.fromLTRB(22, 22, 22, 8), child: Text(tr('coming_up'), style: spectral(21))),
        ann.when(
          skipLoadingOnReload: true,
          loading: () => const Skeleton(height: 80),
          error: (e, _) => ErrorState(e, () => ref.invalidate(announcementsProvider)),
          data: (l) => l.isEmpty
              ? const EmptyState('')
              : Column(children: [for (final a in l.take(2)) _announcement(context, a)]),
        ),
        if ((ann.value ?? []).isEmpty && !ann.isLoading && !ann.hasError)
          Padding(padding: const EdgeInsets.only(bottom: 8), child: Center(child: Text(tr('nothing_new'), style: spectral(17, color: C.muted)))),
      ]),
    );
  }

  Widget _verse(Map<String, dynamic> v) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('“${v['text']}”', style: spectral(22, w: FontWeight.w500, color: C.blue, style: FontStyle.italic, height: 1.35)),
          const SizedBox(height: 6),
          Text('${v['ref']}, ${v['version']}', style: figtree(13, color: C.muted)),
        ]),
      );

  Widget _noEnrolment(BuildContext context, WidgetRef ref) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22),
        child: _card(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr('no_enrolment'), style: spectral(19)),
            const SizedBox(height: 14),
            AppButton(tr('contact_office'), onPressed: () => showContactSheet(context, ref)),
          ]),
        ),
      );

  Widget _courseCard(BuildContext context, Map<String, dynamic> e) {
    final course = Map<String, dynamic>.from(e['course'] as Map);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Stack(clipBehavior: Clip.none, children: [
        _card(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr('continue_course'), style: figtree(13, color: C.muted)),
            const SizedBox(height: 4),
            Padding(padding: const EdgeInsets.only(right: 20), child: Text('${course['title']}', style: spectral(21))),
            const SizedBox(height: 4),
            Text(tr('started_ends', {'a': fmtDate(e['start_date']), 'b': fmtDate(e['expected_end_date'])}), style: figtree(13, color: C.muted)),
            const SizedBox(height: 16),
            AppButton(tr('view_course'),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CourseDetailPage('${course['uuid']}')))),
          ]),
        ),
        const Positioned(top: -1, right: 18, child: Ribbon()),
      ]),
    );
  }

  Widget _feeBanner(WidgetRef ref, Map<String, dynamic>? e) {
    // `fee` comes with every enrolment. Hidden when the fee is unset (balance null) or fully paid (0.00).
    final fee = e?['fee'];
    if (fee is! Map) return const SizedBox.shrink();
    final balance = num.tryParse('${fee['balance']}') ?? 0;
    if (balance <= 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: C.pendingBg, borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          Expanded(child: Text(tr('fees_due', {'amount': money(fee['balance'], '${fee['currency']}')}), style: figtree(15, w: FontWeight.w700, color: C.dueText))),
          TextButton(
            onPressed: () => ref.read(tabProvider.notifier).set(2),
            child: Text(tr('pay_fees'), style: figtree(14, w: FontWeight.w700, color: C.blue)),
          ),
        ]),
      ),
    );
  }

  Widget _announcement(BuildContext context, Map<String, dynamic> a) {
    final d = parseDate(a['published_at']);
    return InkWell(
      onTap: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (_) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${a['title']}', style: spectral(22)),
              const SizedBox(height: 4),
              Text(fmtDate(a['published_at']), style: figtree(13, color: C.muted)),
              const SizedBox(height: 12),
              Flexible(child: SingleChildScrollView(child: Text('${a['body'] ?? ''}', style: figtree(15, height: 1.45)))),
            ]),
          ),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.fromLTRB(22, 0, 22, 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.line)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 48,
            child: Column(children: [
              Text(d == null ? '' : '${d.day}', style: spectral(26, w: FontWeight.w700, color: C.red)),
              Text(d == null ? '' : DateFormat('MMM').format(d), style: figtree(12, w: FontWeight.w600, color: C.muted)),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${a['title']}', style: figtree(16, w: FontWeight.w700)),
              const SizedBox(height: 2),
              Text('${a['body'] ?? ''}', maxLines: 2, overflow: TextOverflow.ellipsis, style: figtree(14, color: C.muted)),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _card({required Widget child}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: C.line)),
        child: child,
      );
}
