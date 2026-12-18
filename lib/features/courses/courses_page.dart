import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/env.dart';
import '../../core/format.dart';
import '../../core/state.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import 'course_detail_page.dart';

class CoursesPage extends ConsumerStatefulWidget {
  const CoursesPage({super.key});
  @override
  ConsumerState<CoursesPage> createState() => _CoursesPageState();
}

class _CoursesPageState extends ConsumerState<CoursesPage> {
  int tab = 0;

  void open(String uuid) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CourseDetailPage(uuid)));

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(coursesProvider);
    final mine = ref.watch(enrollmentsProvider);
    final state = tab == 0 ? all : mine;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ScreenTitle(tr('courses'), subtitle: Env.accreditation),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22),
        child: SegmentedTabs([tr('all_programs'), tr('my_courses')], tab, (i) => setState(() => tab = i)),
      ),
      const SizedBox(height: 12),
      Expanded(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(coursesProvider);
            ref.invalidate(enrollmentsProvider);
            await (tab == 0 ? ref.read(coursesProvider.future) : ref.read(enrollmentsProvider.future)).catchError((_) => <Map<String, dynamic>>[]);
          },
          child: state.when(
            skipLoadingOnReload: true,
            loading: () => ListView(children: const [Skeleton(), Skeleton(), Skeleton()]),
            error: (e, _) => ListView(children: [ErrorState(e, () => ref.invalidate(tab == 0 ? coursesProvider : enrollmentsProvider))]),
            data: (list) => list.isEmpty
                ? ListView(children: [EmptyState(tr('no_courses'))])
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 20),
                    itemCount: list.length,
                    itemBuilder: (_, i) => tab == 0 ? _program(list[i]) : _enrolment(list[i]),
                  ),
          ),
        ),
      ),
    ]);
  }

  Widget _program(Map<String, dynamic> c) {
    final enrolled = c['is_enrolled'] == true;
    return _row(
      ribbon: enrolled,
      title: '${c['title']}',
      sub: '${c['duration_label'] ?? ''}',
      status: enrolled ? tr('enrolled') : tr('view_program'),
      onTap: () => open('${c['uuid']}'),
    );
  }

  Widget _enrolment(Map<String, dynamic> e) {
    final course = Map<String, dynamic>.from(e['course'] as Map);
    final status = switch ('${e['status']}') {
      'completed' => tr('completed'),
      'withdrawn' => tr('withdrawn'),
      _ => tr('enrolled'),
    };
    return _row(
      ribbon: e['status'] == 'active',
      title: '${course['title']}',
      sub: '${fmtDate(e['start_date'])} → ${fmtDate(e['expected_end_date'])}',
      status: status,
      onTap: () => open('${course['uuid']}'),
    );
  }

  Widget _row({required bool ribbon, required String title, required String sub, required String status, required VoidCallback onTap}) =>
      InkWell(
        onTap: onTap,
        child: Stack(children: [
          Container(
            margin: const EdgeInsets.fromLTRB(22, 0, 22, 10),
            padding: EdgeInsets.fromLTRB(ribbon ? 30 : 16, 14, 8, 14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: C.line)),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: spectral(19)),
                  if (sub.isNotEmpty) Text(sub, style: figtree(13, color: C.muted)),
                  const SizedBox(height: 4),
                  Text(status, style: figtree(14, w: FontWeight.w700, color: C.blue)),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded, color: C.muted),
            ]),
          ),
          if (ribbon) const Positioned(top: 0, left: 36, child: Ribbon()),
        ]),
      );
}
