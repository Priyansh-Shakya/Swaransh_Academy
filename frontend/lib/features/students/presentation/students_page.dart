import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:swaransh_academy/Core/auth/auth_notifier.dart';
import 'package:swaransh_academy/Core/enums/form_fields.dart';
import 'package:swaransh_academy/Core/service/image_cache_service.dart';
import 'package:swaransh_academy/features/students/data/students_notifier.dart';
import 'package:swaransh_academy/features/students/domain/student.dart';
import 'package:swaransh_academy/features/students/helper.dart';

import '../../../../Core/auth/user_role.dart';
import '../../../../Core/theme/app_colors.dart';
import '../../../../Core/theme/app_spacing.dart';
import '../../../../Core/theme/app_typography.dart';
import '../../navigation/presentation/app_shell.dart';
import '../widgets/student_basic_sheet.dart';
import '../widgets/student_list_tile.dart';

class StudentsPage extends ConsumerStatefulWidget {
  const StudentsPage({super.key});

  @override
  ConsumerState<StudentsPage> createState() => _StudentsPageState();
}

class _StudentsPageState extends ConsumerState<StudentsPage> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String? _filterDept;
  String? _filterBatch;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  //* puts birthday students on top.
  List<Student> _filtered(List<Student> all) {
    final filtered = all.where((s) {
      final q = _searchQuery.toLowerCase();
      final matchesSearch =
          q.isEmpty ||
          s.name.toLowerCase().contains(q) ||
          s.subjects.any(
            (subject) => subject.subjectName.toLowerCase().contains(q),
          );
      final matchesDept = _filterDept == null || s.department == _filterDept;
      final matchesBatch =
          _filterBatch == null ||
          s.subjects.any((subject) => subject.batch == _filterBatch);
      return matchesSearch && matchesDept && matchesBatch;
    }).toList();

    // Sort birthday students to the top
    filtered.sort((a, b) {
      final aBday = hasBirthday(a);
      final bBday = hasBirthday(b);

      if (aBday && !bBday) return -1; // a comes first
      if (!aBday && bBday) return 1; // b comes first
      return 0; // retain relative order
    });

    return filtered;
  }

  void _onTap(BuildContext context, Student student, UserRole role) {
    debugPrint("Student ID: ${student.id}");
    debugPrint("Navigating to Students Details...\n${student.toJson()}");
    if (role == UserRole.admin) {
      context.push('/students/${student.id}');
    } else {
      StudentBasicSheet.show(context, student);
    }
  }

  Future<void> _refreshStudents() async {
    final students =
        ref.read(studentsProvider).valueOrNull ?? const <Student>[];
    await ImageCacheService.evictAll(
      students.map((student) => student.imageUrl),
    );
    await ref.read(studentsProvider.notifier).refreshList();
  }

  @override
  Widget build(BuildContext context) {
    final studentsAsync = ref.watch(studentsProvider);
    final role = ref.watch(currentRoleProvider);
    final isAdmin = role == UserRole.admin;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Students'),
        centerTitle: true,
        actions: isAdmin
            ? [
                IconButton(
                  icon: const Icon(Icons.person_add_outlined),
                  tooltip: 'Add Student',
                  onPressed: () => context.push('/students/new'),
                ),
              ]
            : null,
      ),
      body: Column(
        children: [
          if (isAdmin)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                0,
              ),
              child: Column(
                children: [
                  TextField(
                    controller: _searchCtrl,
                    decoration: InputDecoration(
                      hintText: 'Search by name or subject...',
                      prefixIcon: const Icon(
                        Icons.search,
                        color: AppColors.textSecondary,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                    ),
                    onChanged: (v) => setState(() => _searchQuery = v),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Center(
                    child: SizedBox(
                      height: 34,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ..._deptFilters(),
                            const SizedBox(width: AppSpacing.xs),
                            ..._batchFilters(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: studentsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.gold),
              ),
              error: (e, _) {
                return RefreshIndicator(
                  color: AppColors.gold,
                  backgroundColor: AppColors.ivory,
                  onRefresh: _refreshStudents,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.7,
                        child: Center(
                          child: Text(
                            e.toString().contains('No Student Found')
                                ? 'No Student Found'
                                : 'Could not load students: $e',
                            style: AppTypography.bodyMedium,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },

              data: (students) {
                final filtered = _filtered(students);
                final isWide =
                    MediaQuery.sizeOf(context).width >= kRailBreakpoint;

                if (filtered.isEmpty) {
                  return RefreshIndicator(
                    color: AppColors.gold,
                    backgroundColor: AppColors.ivory,
                    onRefresh: _refreshStudents,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: MediaQuery.of(context).size.height * 0.7,
                          child: Center(
                            child: Text(
                              students.isEmpty
                                  ? 'No students yet'
                                  : 'No results',
                              style: AppTypography.bodyMedium,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                if (isWide) {
                  return RefreshIndicator(
                    color: AppColors.gold,
                    backgroundColor: AppColors.ivory,
                    onRefresh: _refreshStudents,
                    child: GridView.builder(
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      padding: const EdgeInsets.all(AppSpacing.md),
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 480,
                            mainAxisSpacing: AppSpacing.md,
                            crossAxisSpacing: AppSpacing.md,
                            childAspectRatio: 2.3,
                          ),
                      itemCount: filtered.length,
                      itemBuilder: (context, i) {
                        final student = filtered[i];
                        final isBirthday = hasBirthday(student);

                        return StudentListTile(
                          student: student,
                          isBirthday: isBirthday,
                          onTap: () => _onTap(context, student, role),
                        );
                      },
                    ),
                  );
                }

                return RefreshIndicator(
                  color: AppColors.gold,
                  backgroundColor: AppColors.ivory,
                  onRefresh: _refreshStudents,
                  child: ListView.separated(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, i) {
                      final student = filtered[i];
                      final isBirthday = hasBirthday(student);

                      return StudentListTile(
                        student: student,
                        isBirthday: isBirthday,
                        onTap: () => _onTap(context, student, role),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _deptFilters() {
    return AppOptions.department.map((option) {
      final selected = _filterDept == option.value;
      final color = AppColors.departmentColor(option.value);

      return Padding(
        padding: const EdgeInsets.only(right: AppSpacing.xs),
        child: FilterChip(
          label: Text(option.label),
          selected: selected,
          selectedColor: color.withOpacity(0.18),
          labelStyle: AppTypography.caption.copyWith(
            color: selected ? color : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
          onSelected: (_) {
            setState(() {
              _filterDept = selected ? null : option.value;
            });
          },
          showCheckmark: false,
        ),
      );
    }).toList();
  }

  List<Widget> _batchFilters() {
    return AppOptions.batch.map((option) {
      final selected = _filterBatch == option.value;

      return Padding(
        padding: const EdgeInsets.only(right: AppSpacing.xs),
        child: FilterChip(
          label: Text(option.label),
          selected: selected,
          selectedColor: AppColors.navy.withOpacity(0.12),
          labelStyle: AppTypography.caption.copyWith(
            color: selected ? AppColors.navy : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
          onSelected: (_) {
            setState(() {
              _filterBatch = selected ? null : option.value;
            });
          },
          showCheckmark: false,
        ),
      );
    }).toList();
  }
}
