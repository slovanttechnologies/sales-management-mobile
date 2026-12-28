class UserModel {
  final int id;
  final String name;
  final String username;
  final String email;
  final String role;
  final List<String> permissions;

  const UserModel({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    required this.role,
    this.permissions = const [],
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final rawPerms = json['permissions'];
    return UserModel(
      id: _toInt(json['id']),
      name: json['name']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString() ?? 'employee',
      permissions: rawPerms is List
          ? rawPerms.map((e) => e.toString()).toList()
          : const [],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'username': username,
        'email': email,
        'role': role,
        'permissions': permissions,
      };
}

class EmployeeModel {
  final int id;
  final String employeeCode;
  final String firstName;
  final String lastName;
  final String fullName;
  final String email;
  final String phone;
  final String? alternatePhone;
  final String? address;
  final String? city;
  final String? state;
  final String? postalCode;
  final String? department;
  final String? designation;
  final String? branch;
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final String? profileImage;

  const EmployeeModel({
    required this.id,
    required this.employeeCode,
    required this.firstName,
    required this.lastName,
    required this.fullName,
    required this.email,
    required this.phone,
    this.alternatePhone,
    this.address,
    this.city,
    this.state,
    this.postalCode,
    this.department,
    this.designation,
    this.branch,
    this.emergencyContactName,
    this.emergencyContactPhone,
    this.profileImage,
  });

  factory EmployeeModel.fromJson(Map<String, dynamic> json) {
    final first = (json['firstName'] ?? json['first_name'] ?? '').toString();
    final last = (json['lastName'] ?? json['last_name'] ?? '').toString();
    final full = (json['fullName'] ?? json['name'] ?? '$first $last').toString().trim();

    return EmployeeModel(
      id: _toInt(json['id']),
      employeeCode:
          (json['employeeCode'] ?? json['employee_code'] ?? '').toString(),
      firstName: first,
      lastName: last,
      fullName: full,
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      alternatePhone:
          (json['alternatePhone'] ?? json['alternate_phone'])?.toString(),
      address: json['address']?.toString(),
      city: json['city']?.toString(),
      state: json['state']?.toString(),
      postalCode: (json['postalCode'] ?? json['postal_code'])?.toString(),
      department: json['department'] is Map
          ? json['department']['name']?.toString()
          : json['department']?.toString(),
      designation: json['designation'] is Map
          ? json['designation']['name']?.toString()
          : json['designation']?.toString(),
      branch: json['branch'] is Map
          ? json['branch']['name']?.toString()
          : json['branch']?.toString(),
      emergencyContactName: (json['emergencyContactName'] ??
              json['emergency_contact_name'])
          ?.toString(),
      emergencyContactPhone: (json['emergencyContactPhone'] ??
              json['emergency_contact_phone'])
          ?.toString(),
      profileImage: (json['profileImage'] ??
              json['profile_image'] ??
              json['avatarUrl'] ??
              json['avatar_url'])
          ?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'employeeCode': employeeCode,
        'firstName': firstName,
        'lastName': lastName,
        'fullName': fullName,
        'email': email,
        'phone': phone,
        'alternatePhone': alternatePhone,
        'address': address,
        'city': city,
        'state': state,
        'postalCode': postalCode,
        'department': department,
        'designation': designation,
        'branch': branch,
        'emergencyContactName': emergencyContactName,
        'emergencyContactPhone': emergencyContactPhone,
        'profileImage': profileImage,
      };
}

int _toInt(dynamic val) {
  if (val is int) return val;
  if (val is num) return val.toInt();
  return int.tryParse(val?.toString() ?? '') ?? 0;
}
