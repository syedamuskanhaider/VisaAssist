enum UserRole { consultant, client }

class AppUser {
  final String id;
  final String fullName;
  final String email;
  final UserRole role;
  final String phone;
  final String? specialization;
  final String? cnicNumber;
  final String? passportNumber;
  final bool isActive;
  final String? inviteToken;
  final String? inviteOtp;
  final String? password;

  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.phone,
    this.specialization,
    this.cnicNumber,
    this.passportNumber,
    this.isActive = true,
    this.inviteToken,
    this.inviteOtp,
    this.password,
  });

  AppUser copyWith({
    String? fullName,
    String? email,
    String? phone,
    String? cnicNumber,
    String? passportNumber,
    bool? isActive,
    String? password,
  }) {
    return AppUser(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      role: role,
      phone: phone ?? this.phone,
      specialization: specialization,
      cnicNumber: cnicNumber ?? this.cnicNumber,
      passportNumber: passportNumber ?? this.passportNumber,
      isActive: isActive ?? this.isActive,
      inviteToken: inviteToken,
      inviteOtp: inviteOtp,
      password: password ?? this.password,
    );
  }
}
