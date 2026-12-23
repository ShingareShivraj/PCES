import 'package:flutter/material.dart';

import '../model/add_lead_model.dart';

Future<LeadAssignableEmployee?> showEmployeePicker({
  required BuildContext context,
  required String title,
  required List<LeadAssignableEmployee> options,
  String? selectedId,
}) async {
  final searchController = TextEditingController();
  final selected = await showModalBottomSheet<LeadAssignableEmployee>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        expand: false,
        builder: (context, scrollController) {
          return Container(
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(22),
              ),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          FocusScope.of(context).unfocus();
                          Navigator.of(context).pop();
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: TextField(
                    controller: searchController,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: 'Search employee',
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      fillColor: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest
                          .withValues(alpha: .45),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: searchController,
                    builder: (context, value, _) {
                      final query = value.text.trim().toLowerCase();
                      final employees = options.where(
                        (employee) {
                          if (query.isEmpty) return true;
                          return employee.employeeName
                                  .toLowerCase()
                                  .contains(query) ||
                              employee.name.toLowerCase().contains(query) ||
                              (employee.department ?? '')
                                  .toLowerCase()
                                  .contains(query) ||
                              (employee.designation ?? '')
                                  .toLowerCase()
                                  .contains(query);
                        },
                      ).toList();

                      if (employees.isEmpty) {
                        return const Center(
                          child: Text('No employee found'),
                        );
                      }

                      return ListView.separated(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                        itemCount: employees.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final employee = employees[index];
                          final selectedEmployee = selectedId == employee.name;

                          return ListTile(
                            dense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            leading: CircleAvatar(
                              radius: 20,
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .primary
                                  .withValues(alpha: .10),
                              child: Text(
                                _initials(employee.displayName),
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            title: Text(
                              employee.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              employeeSubtitle(employee),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: selectedEmployee
                                ? Icon(
                                    Icons.check_circle_rounded,
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                  )
                                : const Icon(
                                    Icons.chevron_right_rounded,
                                    size: 20,
                                  ),
                            onTap: () {
                              FocusScope.of(context).unfocus();
                              Navigator.of(context).pop(employee);
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );

  await Future<void>.delayed(const Duration(milliseconds: 400));
  searchController.dispose();
  return selected;
}

String _initials(String value) {
  final parts = value
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'E';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

String employeeSubtitle(LeadAssignableEmployee employee) {
  final parts = <String>[
    if ((employee.designation ?? '').trim().isNotEmpty)
      employee.designation!.trim(),
    if ((employee.department ?? '').trim().isNotEmpty)
      employee.department!.trim(),
  ];
  return parts.isEmpty ? employee.name : parts.join(' • ');
}
