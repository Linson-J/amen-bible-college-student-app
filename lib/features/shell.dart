import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/state.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'courses/courses_page.dart';
import 'fees/fees_page.dart';
import 'home/home_page.dart';
import 'profile/profile_page.dart';

class TabNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void set(int i) => state = i;
}

final tabProvider = NotifierProvider<TabNotifier, int>(TabNotifier.new);

class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});
  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> with WidgetsBindingObserver {
  // Tabs are built on first visit, then kept alive (fast start, no rebuild on switch).
  final _visited = <int>{0};
  DateTime _lastSync = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// A newly assigned course or an approved payment is only learned by fetching (no push yet),
  /// so re-fetch fees and courses when the app returns to the front. Cached data stays on screen meanwhile.
  void _sync({Duration minAge = const Duration(seconds: 30)}) {
    if (DateTime.now().difference(_lastSync) < minAge) return;
    _lastSync = DateTime.now();
    ref.invalidate(feesProvider);
    ref.invalidate(enrollmentsProvider);
    ref.invalidate(notificationsProvider);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _sync();
  }

  @override
  Widget build(BuildContext context) {
    final i = ref.watch(tabProvider);
    ref.listen(tabProvider, (_, n) {
      _visited.add(n);
      if (n == 2) _sync(minAge: const Duration(seconds: 10)); // opening Fees
    });
    _visited.add(i);
    const items = [
      (Icons.home_outlined, 'tab_home'),
      (Icons.menu_book_outlined, 'tab_courses'),
      (Icons.account_balance_wallet_outlined, 'tab_fees'),
      (Icons.person_outline, 'tab_profile'),
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(index: i, children: [
          const HomePage(),
          if (_visited.contains(1)) const CoursesPage() else const SizedBox.shrink(),
          if (_visited.contains(2)) const FeesPage() else const SizedBox.shrink(),
          if (_visited.contains(3)) const ProfilePage() else const SizedBox.shrink(),
        ]),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: C.line))),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(children: [
              for (var n = 0; n < items.length; n++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: n == i,
                    label: tr(items[n].$2),
                    child: InkWell(
                      onTap: () => ref.read(tabProvider.notifier).set(n),
                      child: Stack(alignment: Alignment.topCenter, children: [
                        if (n == i) const Positioned(top: 0, child: Ribbon()),
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Icon(items[n].$1, size: 24, color: n == i ? C.blue : C.muted),
                            const SizedBox(height: 2),
                            Text(tr(items[n].$2),
                                style: figtree(12, w: n == i ? FontWeight.w700 : FontWeight.w500, color: n == i ? C.blue : C.muted)),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}
