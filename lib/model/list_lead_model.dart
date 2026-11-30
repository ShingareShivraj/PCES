class ListLeadModel {
  final String name;
  final String? owner;
  final String? customLocationAddress;
  final String? leadName;
  final String? status;
  final String? companyName;
  final String? territory;
  final String? creation;
  final String? modified;
  final String? leadOwner;
  final String? mobileNo;
  final String? emailId;
  final String? image;

  final bool isCreatedByMe;
  final bool isAssignedToMe;
  final String leadAccessType;

  final String? assignmentTodo;
  final String? assignmentStatus;
  final String? assignedToUser;
  final String? assignedEmployee;
  final String? assignedEmployeeName;
  final String? assignedBy;
  final String? assignmentDate;

  const ListLeadModel({
    required this.name,
    this.owner,
    this.customLocationAddress,
    this.leadName,
    this.status,
    this.companyName,
    this.territory,
    this.creation,
    this.modified,
    this.leadOwner,
    this.mobileNo,
    this.emailId,
    this.image,
    this.isCreatedByMe = false,
    this.isAssignedToMe = false,
    this.leadAccessType = 'created',
    this.assignmentTodo,
    this.assignmentStatus,
    this.assignedToUser,
    this.assignedEmployee,
    this.assignedEmployeeName,
    this.assignedBy,
    this.assignmentDate,
  });

  factory ListLeadModel.fromJson(Map<String, dynamic> json) {
    return ListLeadModel(
      name: json['name']?.toString() ?? '',
      owner: json['owner']?.toString(),
      customLocationAddress:
      json['custom_location_address']?.toString(),
      leadName: json['lead_name']?.toString(),
      status: json['status']?.toString(),
      companyName: json['company_name']?.toString(),
      territory: json['territory']?.toString(),
      creation: json['creation']?.toString(),
      modified: json['modified']?.toString(),
      leadOwner: json['lead_owner']?.toString(),

      // Backend returns mobile_no, not contact_mobile.
      mobileNo: json['mobile_no']?.toString(),
      emailId: json['email_id']?.toString(),
      image: json['image']?.toString(),

      isCreatedByMe: _asBool(json['is_created_by_me']),
      isAssignedToMe: _asBool(json['is_assigned_to_me']),
      leadAccessType:
      json['lead_access_type']?.toString() ?? 'created',

      assignmentTodo: json['assignment_todo']?.toString(),
      assignmentStatus: json['assignment_status']?.toString(),
      assignedToUser: json['assigned_to']?.toString(),
      assignedEmployee: json['assigned_employee']?.toString(),
      assignedEmployeeName:
      json['assigned_employee_name']?.toString(),
      assignedBy: json['assigned_by']?.toString(),
      assignmentDate: json['assignment_date']?.toString(),
    );
  }

  static bool _asBool(dynamic value) {
    return value == true ||
        value == 1 ||
        value?.toString().toLowerCase() == 'true';
  }

  bool get isOnlyAssignedToMe {
    return isAssignedToMe && !isCreatedByMe;
  }

  bool get shouldHighlight {
    return isOnlyAssignedToMe;
  }

  String get displayName {
    final lead = leadName?.trim() ?? '';
    if (lead.isNotEmpty) return lead;

    final company = companyName?.trim() ?? '';
    if (company.isNotEmpty) return company;

    return name;
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'owner': owner,
      'custom_location_address': customLocationAddress,
      'lead_name': leadName,
      'status': status,
      'company_name': companyName,
      'territory': territory,
      'creation': creation,
      'modified': modified,
      'lead_owner': leadOwner,
      'mobile_no': mobileNo,
      'email_id': emailId,
      'image': image,
      'is_created_by_me': isCreatedByMe,
      'is_assigned_to_me': isAssignedToMe,
      'lead_access_type': leadAccessType,
      'assignment_todo': assignmentTodo,
      'assignment_status': assignmentStatus,
      'assigned_to': assignedToUser,
      'assigned_employee': assignedEmployee,
      'assigned_employee_name': assignedEmployeeName,
      'assigned_by': assignedBy,
      'assignment_date': assignmentDate,
    };
  }
}

class LeadListResult {
  final List<ListLeadModel> leads;
  final int total;
  final int page;
  final int pageLength;
  final bool hasMore;
  final int createdCount;
  final int assignedCount;

  const LeadListResult({
    required this.leads,
    required this.total,
    required this.page,
    required this.pageLength,
    required this.hasMore,
    required this.createdCount,
    required this.assignedCount,
  });

  factory LeadListResult.empty() {
    return const LeadListResult(
      leads: [],
      total: 0,
      page: 1,
      pageLength: 20,
      hasMore: false,
      createdCount: 0,
      assignedCount: 0,
    );
  }

  factory LeadListResult.fromJson(Map<String, dynamic> json) {
    final rawLeads = json['leads'];

    return LeadListResult(
      leads: rawLeads is List
          ? rawLeads
          .whereType<Map>()
          .map(
            (item) => ListLeadModel.fromJson(
          Map<String, dynamic>.from(item),
        ),
      )
          .toList()
          : [],
      total: _asInt(json['total']),
      page: _asInt(json['page'], fallback: 1),
      pageLength: _asInt(json['page_length'], fallback: 20),
      hasMore: json['has_more'] == true ||
          json['has_more'] == 1,
      createdCount: _asInt(json['created_count']),
      assignedCount: _asInt(json['assigned_count']),
    );
  }

  static int _asInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}