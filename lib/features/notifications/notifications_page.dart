import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/format.dart';
import '../../core/state.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../fees/payment_detail_page.dart';

class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key});
  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  // Remember which were unread when the screen opened, so the dots stay visible while reading.
  Set<String> unreadAtOpen = {};

  @override
  void initState() {
    super.initState();
    _markRead();
  }

  Future<void> _markRead() async {
    try {
      final list = await ref.read(notificationsProvider.future);
      if (!mounted) return;
      setState(() => unreadAtOpen = {for (final n in list) if (n['read'] == false) '${n['id']}'});
      await ref.read(apiProvider).post('/notifications/read-all');
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final n = ref.watch(notificationsProvider);
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          BackHeader(tr('notifications')),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(notificationsProvider);
                await ref.read(notificationsProvider.future).catchError((_) => <Map<String, dynamic>>[]);
              },
              child: n.when(
                loading: () => ListView(children: const [Skeleton(height: 72), Skeleton(height: 72)]),
                error: (e, _) => ListView(children: [ErrorState(e, () => ref.invalidate(notificationsProvider))]),
                data: (l) => l.isEmpty
                    ? ListView(children: [EmptyState(tr('nothing_new'))])
                    : ListView.builder(
                        itemCount: l.length,
                        itemBuilder: (_, i) {
                          final x = l[i];
                          final unread = unreadAtOpen.contains('${x['id']}');
                          final pay = x['payment_uuid'];
                          return InkWell(
                            onTap: pay == null
                                ? null
                                : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PaymentDetailPage('$pay'))),
                            child: Container(
                              margin: const EdgeInsets.fromLTRB(22, 0, 22, 10),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.line)),
                              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 6, right: 10),
                                  child: Container(width: 9, height: 9, decoration: BoxDecoration(color: unread ? C.red : Colors.transparent, shape: BoxShape.circle)),
                                ),
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text('${x['title']}', style: figtree(15, w: FontWeight.w700)),
                                    if ('${x['body'] ?? ''}'.isNotEmpty) Text('${x['body']}', style: figtree(14, color: C.muted)),
                                    const SizedBox(height: 4),
                                    Text(relativeTime(x['created_at']), style: figtree(12, color: C.placeholder)),
                                  ]),
                                ),
                              ]),
                            ),
                          );
                        },
                      ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
