class VisitListModel {
  String? name;
  String? customerName;
  String? date;
  String? time;
  String? visitType;

  String? visitTo;
  String? visitor;

  VisitListModel({
    this.name,
    this.customerName,
    this.date,
    this.time,
    this.visitType,
    this.visitTo,
    this.visitor,
  });

  VisitListModel.fromJson(Map<String, dynamic> json) {
    name = json['name'];
    customerName = json['customer_name'];
    date = json['date'];
    time = json['time'];
    visitType = json['visit_type'];

    visitTo = json['visit_to'];
    visitor = json['visitor'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = Map<String, dynamic>();

    data['name'] = name;
    data['customer_name'] = customerName;
    data['date'] = date;
    data['time'] = time;
    data['visit_type'] = visitType;

    data['visit_to'] = visitTo;
    data['visitor'] = visitor;

    return data;
  }
}