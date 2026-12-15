import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

class Shell extends ConsumerWidget {
  const Shell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final i = ref.watch(tabProvider);
    const items = [
      (Icons.home_outlined, 'tab_home'),
      (Icons.menu_book_outlined, 'tab_courses'),
      (Icons.account_balance_wallet_outlined, 'tab_fees'),
      (Icons.person_outline, 'tab_profile'),
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(index: i, children: const <Widget>[HomePage(), CoursesPage(), FeesPage(), ProfilePage()]),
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
