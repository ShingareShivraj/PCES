class AddVisitModel {
  String? name;
  String? owner;
  String? modifiedBy;
  int? docstatus;
  int? idx;
  String? visitTo;
  String? visitor;
  String? visitorsName;
  String? time;
  String? date;
  double? duration;
  String? attachmentUrl;
  String? description;
  String? visitInLatitude;
  String? visitInAddress;
  String? visitInLongitude;
  String? visitInTime;
  String? visitOutLongitude;
  String? visitOutLatitude;
  String? visitOutAddress;
  String? visitOutTime;
  String? employee;
  String? user;
  String? status;
  String? complaintStatus;
  String? commissioningReportId;
  Map<String, dynamic>? complaint;

  AddVisitModel({
    this.name,
    this.owner,
    this.modifiedBy,
    this.docstatus,
    this.idx,
    this.visitTo,
    this.visitor,
    this.visitorsName,
    this.time,
    this.date,
    this.duration,
    this.attachmentUrl,
    this.description,
    this.visitInLatitude,
    this.visitInAddress,
    this.visitInLongitude,
    this.visitInTime,
    this.visitOutLongitude,
    this.visitOutLatitude,
    this.visitOutAddress,
    this.visitOutTime,
    this.employee,
    this.user,
    this.status,
    this.complaintStatus,
  });

  AddVisitModel.fromJson(Map<String, dynamic> json) {
    name = json['name'];
    owner = json['owner'];
    modifiedBy = json['modified_by'];
    docstatus = toInt(json['docstatus']);
    idx = toInt(json['idx']);
    visitTo = json['visit_to'];
    visitor = json['visitor'];
    visitorsName = json['visitors_name'];
    time = json['time'];
    date = json['date'];
    duration = toDouble(json['duration']);
    attachmentUrl = json['attachment_url'];
    description = json['description'];
    visitInLatitude = json['visit_in_latitude']?.toString();
    visitInAddress = json['visit_in_address'];
    visitInLongitude = json['visit_in_longitude']?.toString();
    visitInTime = json['visit_in_time'];
    visitOutLongitude = json['visit_out_longitude']?.toString();
    visitOutLatitude = json['visit_out_latitude']?.toString();
    visitOutAddress = json['visit_out_address'];
    visitOutTime = json['visit_out_time'];
    employee = json['employee'];
    user = json['user'];
    status = json['status'];
    complaintStatus = json['complaint_status'];
    final complaintData = json['complaint'];
    if (complaintData is Map) {
      complaint = Map<String, dynamic>.from(complaintData);
    }
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};

    data['name'] = name;
    data['owner'] = owner;
    data['modified_by'] = modifiedBy;
    data['docstatus'] = docstatus;
    data['idx'] = idx;
    data['visit_to'] = visitTo;
    data['visitor'] = visitor;
    data['visitors_name'] = visitorsName;
    data['time'] = time;
    data['date'] = date;
    data['duration'] = duration;
    data['attachment_url'] = attachmentUrl;
    data['description'] = description;
    data['visit_in_latitude'] = visitInLatitude;
    data['visit_in_address'] = visitInAddress;
    data['visit_in_longitude'] = visitInLongitude;
    data['visit_in_time'] = visitInTime;
    data['visit_out_longitude'] = visitOutLongitude;
    data['visit_out_latitude'] = visitOutLatitude;
    data['visit_out_address'] = visitOutAddress;
    data['visit_out_time'] = visitOutTime;
    data['employee'] = employee;
    data['user'] = user;
    data['status'] = status;

    if (complaintStatus != null && complaintStatus!.trim().isNotEmpty) {
      data['complaint_status'] = complaintStatus!.trim();
    }

    if (commissioningReportId != null) {
      data['commissioning_report_id'] = commissioningReportId;
    }
    return data;
  }
}

double? toDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

int? toInt(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}
