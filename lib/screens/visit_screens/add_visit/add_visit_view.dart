import 'package:flutter/material.dart';
import 'package:geolocation/widgets/drop_down.dart';
import 'package:geolocation/widgets/full_screen_loader.dart';
import 'package:geolocation/widgets/text_button.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:stacked/stacked.dart';

import '../../../widgets/customtextfield.dart';
import 'add_visit_viewmodel.dart';

class AddVisitScreen extends StatefulWidget {
  final String VisitId;
  final String? complaintId;

  const AddVisitScreen({
    super.key,
    required this.VisitId,
    this.complaintId,
  });

  @override
  State<AddVisitScreen> createState() => _AddVisitScreenState();
}

class _AddVisitScreenState extends State<AddVisitScreen> {
  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<AddVisitViewModel>.reactive(
      viewModelBuilder: () => AddVisitViewModel(),
      onViewModelReady: (model) => model.initialise(
        context,
        widget.VisitId,
        complaintId: widget.complaintId,
      ),
      builder: (context, model, child) => PopScope(
        canPop: !model.isBusy,
        child: Scaffold(
          appBar: AppBar(
            titleSpacing: 0,
            title: Row(
              children: [
                const Icon(Icons.location_on_outlined),
                const SizedBox(width: 8),
                Text(
                  model.isVisitOutCompleted
                      ? "Completed Visit"
                      : model.isVisitInCompleted
                          ? "Resume Visit"
                          : "Create Visit",
                  style: const TextStyle(fontSize: 18),
                ),
              ],
            ),
          ),
          body: model.loadError != null && !model.isBusy
              ? Center(
                  child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(model.loadError!),
                    TextButton(
                      onPressed: () => model.initialise(context, widget.VisitId,
                          complaintId: widget.complaintId),
                      child: const Text('Retry'),
                    ),
                  ],
                ))
              : fullScreenLoader(
                  context: context,
                  loader: model.isBusy,
                  child: AbsorbPointer(
                    absorbing: model.isBusy,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          // ================= VISIT TYPE =================
                          _sectionCard(
                            icon: Icons.group,
                            title: "Visit Type",
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (model.referenceLocked ||
                                    model.isVisitInCompleted)
                                  Text(model.visitType ?? '')
                                else
                                  CustomDropdownButton2(
                                    value: model.visitType,
                                    items: const [
                                      "Customer",
                                      "Lead",
                                      "Complaint",
                                    ],
                                    hintText: "Select Visit Type",
                                    labelText: "Visit Type *",
                                    onChanged: model.setVisitType,
                                  ),
                                if (model.visitType == null)
                                  const Padding(
                                    padding: EdgeInsets.only(top: 6),
                                    child: Text(
                                      "Visit Type is required",
                                      style: TextStyle(
                                          color: Colors.red, fontSize: 12),
                                    ),
                                  ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),

                          // ================= PARTY =================
                          if (model.visitType != null)
                            _sectionCard(
                              icon: Icons.person_outline,
                              title: "${model.visitType} Details",
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (model.referenceLocked ||
                                      model.isVisitInCompleted)
                                    ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(model.selectedParty ?? ''),
                                      subtitle: model.isComplaintVisit &&
                                              model.visitData.visitorsName !=
                                                  null
                                          ? Text(model.visitData.visitorsName!)
                                          : null,
                                    )
                                  else
                                    CustomDropdownButton2(
                                      value: model.selectedParty,
                                      items: model.filteredParties,
                                      hintText: "Select ${model.visitType}",
                                      labelText: "${model.visitType} *",
                                      onChanged: model.setParty,
                                    ),
                                  if (model.selectedParty == null)
                                    const Padding(
                                      padding: EdgeInsets.only(top: 6),
                                      child: Text(
                                        "Please select party",
                                        style: TextStyle(
                                            color: Colors.red, fontSize: 12),
                                      ),
                                    ),
                                  if (model.isComplaintVisit &&
                                      model.selectedPartyDetails != null) ...[
                                    const SizedBox(height: 12),
                                    _complaintDetails(
                                      model.selectedPartyDetails!,
                                    ),
                                  ],
                                ],
                              ),
                            ),

                          const SizedBox(height: 16),

                          // ================= DATE & TIME =================
                          if (model.selectedParty != null)
                            _sectionCard(
                              icon: Icons.access_time,
                              title: "Current Time",
                              child: Text(
                                model.formatTime(),
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),

                          const SizedBox(height: 16),

                          // ================= MAP =================
                          if (model.currentLatLng != null)
                            _sectionCard(
                              icon: Icons.map_outlined,
                              title: "Location",
                              child: _mapPreview(model.currentLatLng!),
                            ),

                          const SizedBox(height: 20),

                          // ================= CHECK IN =================
                          if (!model.isVisitInCompleted)
                            CTextButton(
                              text: "Start Visit",
                              buttonColor: Colors.green,
                              onPressed: () {
                                if (model.visitType == null ||
                                    model.selectedParty == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                          "Please select Visit Type and Party"),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                  return;
                                }
                                model.saveVisitStep(true, context);
                              },
                            ),

                          // ================= AFTER CHECK IN =================
                          if (model.isVisitInCompleted &&
                              !model.isVisitOutCompleted) ...[
                            const SizedBox(height: 16),
                            _sectionCard(
                              icon: Icons.description_outlined,
                              title: "Visit Description",
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CustomSmallTextFormField(
                                    lineLength: 3,
                                    controller: model.descriptionController,
                                    labelText: "Description *",
                                    hintText: "Enter Description",
                                    onChanged: model.setDescription,
                                  ),
                                  if (model.descriptionController.text.isEmpty)
                                    const Padding(
                                      padding: EdgeInsets.only(top: 6),
                                      child: Text(
                                        "Description is required",
                                        style: TextStyle(
                                            color: Colors.red, fontSize: 12),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (model.isComplaintVisit) ...[
                              const SizedBox(height: 16),
                              _sectionCard(
                                icon: Icons.rule_folder_outlined,
                                title: "Complaint Status",
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    CustomDropdownButton2(
                                      value: AddVisitViewModel
                                              .complaintStatusOptions
                                              .contains(
                                        model.selectedComplaintStatus,
                                      )
                                          ? model.selectedComplaintStatus
                                          : null,
                                      items: AddVisitViewModel
                                          .complaintStatusOptions,
                                      hintText: "Select Complaint Status",
                                      labelText: "Complaint Status *",
                                      onChanged: model.setComplaintStatus,
                                    ),
                                    if (model.selectedComplaintStatus == null)
                                      const Padding(
                                        padding: EdgeInsets.only(top: 6),
                                        child: Text(
                                          "Complaint status is required",
                                          style: TextStyle(
                                            color: Colors.red,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 20),
                            CTextButton(
                              text: "Complete Visit",
                              buttonColor: Colors.redAccent,
                              onPressed: () {
                                FocusScope.of(context).unfocus();

                                if (model.descriptionController.text
                                    .trim()
                                    .isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        "Please enter visit description",
                                      ),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                  return;
                                }

                                if (model.isComplaintVisit &&
                                    (model.selectedComplaintStatus == null ||
                                        !AddVisitViewModel
                                            .complaintStatusOptions
                                            .contains(
                                          model.selectedComplaintStatus,
                                        ))) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        "Please select complaint status",
                                      ),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                  return;
                                }

                                model.saveVisitStep(false, context);
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _complaintDetails(PartyDetails complaint) {
    Widget detailRow(
      IconData icon,
      String label,
      String? value,
    ) {
      final cleanValue = value?.trim();

      if (cleanValue == null || cleanValue.isEmpty) {
        return const SizedBox.shrink();
      }

      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              size: 17,
              color: Colors.blueAccent,
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 82,
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Expanded(
              child: Text(
                cleanValue,
                style: const TextStyle(
                  color: Colors.black87,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFD7E3FF),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.report_problem_outlined,
                size: 18,
                color: Colors.blueAccent,
              ),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  "Complaint Information",
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (complaint.complaintStatus != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2EAFF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    complaint.complaintStatus!,
                    style: const TextStyle(
                      color: Color(0xFF1B5FE0),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          detailRow(
            Icons.inventory_2_outlined,
            "Product",
            complaint.product,
          ),
          detailRow(
            Icons.numbers_outlined,
            "Serial No",
            complaint.serialNo,
          ),
          detailRow(
            Icons.verified_user_outlined,
            "Warranty",
            complaint.warrantyType,
          ),
          detailRow(
            Icons.event_outlined,
            "Visit Date",
            complaint.scheduledVisitDate,
          ),
          detailRow(
            Icons.notes_outlined,
            "Complaint",
            complaint.description,
          ),
        ],
      ),
    );
  }

  // ================= MAP =================
  Widget _mapPreview(LatLng latlng) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 200,
        child: GoogleMap(
          initialCameraPosition: CameraPosition(target: latlng, zoom: 15),
          markers: {
            Marker(markerId: const MarkerId("current"), position: latlng),
          },
          zoomControlsEnabled: false,
          myLocationButtonEnabled: false,
        ),
      ),
    );
  }

  // ================= SECTION CARD =================
  Widget _sectionCard({
    required IconData icon,
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Colors.blueAccent),
              const SizedBox(width: 8),
              Text(
                title,
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
