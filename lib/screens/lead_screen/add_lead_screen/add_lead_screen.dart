import 'package:flutter/material.dart';
import 'package:geolocation/screens/lead_screen/add_lead_screen/add_lead_viewmodel.dart';
import 'package:geolocation/widgets/full_screen_loader.dart';
import 'package:geolocation/widgets/text_button.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:stacked/stacked.dart';

import '../../../model/add_lead_model.dart';
import '../../../widgets/customtextfield.dart';
import '../../../widgets/drop_down.dart';

class AddLeadScreen extends StatefulWidget {
  final String leadId;
  const AddLeadScreen({super.key, required this.leadId});

  @override
  State<AddLeadScreen> createState() => _AddLeadScreenState();
}

class _AddLeadScreenState extends State<AddLeadScreen> {
  Future<void> _showEmployeePicker(
      BuildContext context,
      AddLeadViewModel model,
      ) async {
    if (model.isLoadingEmployees) return;

    if (model.assignableEmployees.isEmpty) {
      if (model.employeeLoadError != null) {
        await model.loadAssignableEmployees();
      }
      if (!context.mounted || model.assignableEmployees.isEmpty) return;
    }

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
                            'Assign Lead',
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
                            .withOpacity(.45),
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
                        final employees = model.assignableEmployees.where(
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
                            final selectedEmployee =
                                model.selectedAssignee?.name == employee.name;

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
                                    .withOpacity(.10),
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
                                _employeeSubtitle(employee),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: selectedEmployee
                                  ? Icon(
                                Icons.check_circle_rounded,
                                color: Theme.of(context)
                                    .colorScheme
                                    .primary,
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

    if (selected != null && mounted) {
      model.selectAssignee(selected);
    }

// Allow the bottom-sheet closing animation to finish before disposal.
    await Future<void>.delayed(const Duration(milliseconds: 400));
    searchController.dispose();
  }

  static String _initials(String value) {
    final parts = value
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'E';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  static String _employeeSubtitle(LeadAssignableEmployee employee) {
    final parts = <String>[
      if ((employee.designation ?? '').trim().isNotEmpty)
        employee.designation!.trim(),
      if ((employee.department ?? '').trim().isNotEmpty)
        employee.department!.trim(),
    ];
    return parts.isEmpty ? employee.name : parts.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ViewModelBuilder<AddLeadViewModel>.reactive(
      viewModelBuilder: () => AddLeadViewModel(),
      onViewModelReady: (model) => model.initialise(context, widget.leadId),
      builder: (context, model, child) => Scaffold(
        appBar: AppBar(
          title: Text(
            model.isEdit ? model.leadData.name.toString() : 'Create Lead',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
        body: fullScreenLoader(
          loader: model.isBusy,
          context: context,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: model.formKey,
              child: Column(
                children: [
                  _SectionCard(
                    title: "Basic Info",
                    child: Column(
                      children: [
                        CustomSmallTextFormField(
                          prefixIcon: Icons.person,
                          controller: model.firstnameController,
                          labelText: 'Person Name',
                          hintText: 'Person name',
                          onChanged: model.setFirstName,
                          validator: model.validateFirstName,
                        ),
                        const SizedBox(height: 12),
                        CustomSmallTextFormField(
                          prefixIcon: Icons.factory_outlined,
                          controller: model.companyNameController,
                          labelText: 'Organisation Name',
                          hintText: 'Enter the organisation',
                          onChanged: model.setCompany,
                          validator: model.validateCompany,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: CustomDropdownButton2(
                                prefixIcon: Icons.factory_sharp,
                                labelText: 'Category',
                                value: model.leadData.industry,
                                items: model.industryTypes,
                                hintText: 'industry',
                                onChanged: model.setIndustry,
                              ),
                            ),
                            // const SizedBox(width: 5),
                            // Expanded(
                            //   child: CustomDropdownButton2(
                            //     prefixIcon: Icons.type_specimen,
                            //     labelText: 'Lead Type',
                            //     value: model.leadData.marketSegment,
                            //     items: model.types,
                            //     hintText: 'type',
                            //     onChanged: model.setLeadType,
                            //   ),
                            // ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  if (!model.isEdit) ...[
                    _SectionCard(
                      title: 'Assignment',
                      child: _EmployeeAssignmentField(
                        model: model,
                        onTap: () => _showEmployeePicker(context, model),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  _SectionCard(
                    title: "Contact",
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: CustomSmallTextFormField(
                                prefixIcon: Icons.phone,
                                controller: model.mobileNumberController,
                                labelText: 'Mobile Number',
                                hintText: 'mobile number',
                                onChanged: model.setMobile,
                                validator: model.validateMobile,
                                length: 10,
                                keyboardtype: TextInputType.phone,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        CustomSmallTextFormField(
                          prefixIcon: EvaIcons.email_outline,
                          controller: model.emailController,
                          labelText: 'Email Address',
                          hintText: 'Enter your email',
                          onChanged: model.setEmail,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  _SectionCard(
                    title: "Address Details",
                    child: Column(
                      children: [
                        CustomDropdownButton2(
                          labelText: 'Territory',
                          value: model.leadData.territory,
                          prefixIcon: Icons.location_on,
                          items: model.territories,
                          hintText: 'select territory',
                          onChanged: model.setTerritory,
                        ),
                        // const SizedBox(height: 12),
                        // CustomSmallTextFormField(
                        //   prefixIcon: Icons.shopify_outlined,
                        //   controller: model.gstinController,
                        //   labelText: 'GST IN',
                        //   hintText: 'GST IN',
                        //   onChanged: model.setGstin,
                        // ),
                        const SizedBox(height: 12),
                        CustomSmallTextFormField(
                          prefixIcon: Icons.note,
                          controller: model.addressController,
                          labelText: 'Address',
                          hintText: 'Address',
                          onChanged: model.setAddress,
                          validator: model.validateAddress,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: CustomSmallTextFormField(
                                prefixIcon: Icons.location_on,
                                controller: model.cityController,
                                labelText: 'City',
                                hintText: 'Enter the City',
                                onChanged: model.setCity,
                                validator: model.validateCity,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: CustomDropdownButton2(
                                labelText: 'State',
                                value: model.leadData.state,
                                items: model.states,
                                hintText: 'select state',
                                onChanged: model.setState,
                                searchController: model.stateController,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        CustomSmallTextFormField(
                          prefixIcon: Icons.location_on_outlined,
                          controller: model.pincodeController,
                          labelText: 'Pincode',
                          hintText: 'pincode',
                          onChanged: model.setPincode,
                          validator: model.validatePincode,
                          length: 6,
                          keyboardtype: TextInputType.number,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  _SectionCard(
                    title: "Lead Source",
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: CustomDropdownButton2(
                                labelText: 'Source',
                                value: model.leadData.source,
                                items: model.leadSources,
                                hintText: 'select source',
                                onChanged: model.setSource,
                              ),
                            ),
                            const SizedBox(width: 12),
                            if ((model.leadData.source ?? "")
                                .trim()
                                .toLowerCase() ==
                                "existing customer")
                              Expanded(
                                child: CustomDropdownButton2(
                                  labelText: 'From Customer',
                                  value: model.leadData.customer,
                                  items: model.customers,
                                  hintText: 'select customer',
                                  onChanged: model.setCustomer,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  _SectionCard(
                    title: "Description",
                    child: CustomSmallTextFormField(
                      lineLength: 3,
                      prefixIcon: Icons.description_outlined,
                      controller: model.lastnameController,
                      labelText: 'Description',
                      hintText: 'Description',
                      onChanged: model.setLastName,
                      validator: model.validateLastName,
                    ),
                  ),

                  const SizedBox(height: 18),

                  /// ACTIONS
                  Row(
                    children: [
                      Expanded(
                        child: CTextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          text: 'Cancel',
                          buttonColor: Colors.red.shade500,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: CTextButton(
                          onPressed: () => model.onSavePressed(context),
                          text: model.isEdit ? 'Update Lead' : 'Create Lead',
                          buttonColor: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  /// OPTIONAL NOTE / UI polish
                  Text(
                    "Tip: Fill basic details first, then contact & address.",
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmployeeAssignmentField extends StatelessWidget {
  final AddLeadViewModel model;
  final VoidCallback onTap;

  const _EmployeeAssignmentField({
    required this.model,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    if (model.isLoadingEmployees) {
      return Container(
        height: 54,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest.withOpacity(.35),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 17,
              height: 17,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 10),
            Text('Loading employees...'),
          ],
        ),
      );
    }

    if (model.employeeLoadError != null) {
      return _AssignmentMessage(
        icon: Icons.error_outline_rounded,
        message: model.employeeLoadError!,
        action: 'Retry',
        onPressed: model.loadAssignableEmployees,
      );
    }

    if (model.assignableEmployees.isEmpty) {
      return const _AssignmentMessage(
        icon: Icons.people_outline_rounded,
        message: 'No other active employee is available',
      );
    }

    final employee = model.selectedAssignee;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: employee == null
              ? colors.surfaceContainerHighest.withOpacity(.30)
              : colors.primary.withOpacity(.07),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: employee == null
                ? colors.outlineVariant
                : colors.primary.withOpacity(.35),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: colors.primary.withOpacity(.11),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                employee == null
                    ? Icons.person_add_alt_1_rounded
                    : Icons.person_rounded,
                color: colors.primary,
                size: 21,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    employee?.displayName ?? 'Assign to employee',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    employee == null
                        ? 'Optional • Select one employee'
                        : _AddLeadScreenState._employeeSubtitle(employee),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (employee != null)
              IconButton(
                tooltip: 'Remove assignment',
                visualDensity: VisualDensity.compact,
                onPressed: model.clearAssignee,
                icon: const Icon(Icons.close_rounded, size: 19),
              )
            else
              const Icon(Icons.expand_more_rounded),
          ],
        ),
      ),
    );
  }
}

class _AssignmentMessage extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? action;
  final VoidCallback? onPressed;

  const _AssignmentMessage({
    required this.icon,
    required this.message,
    this.action,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 9),
        Expanded(
          child: Text(message, style: const TextStyle(fontSize: 12.5)),
        ),
        if (action != null)
          TextButton(onPressed: onPressed, child: Text(action!)),
      ],
    );
  }
}

/// ✅ Reusable Section Card
class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final border = Colors.black.withOpacity(0.10);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
