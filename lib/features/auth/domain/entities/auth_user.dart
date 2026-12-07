abstract class AuthRoles {
  static const String mitra = 'mitra';
  static const String mahasiswa = 'mahasiswa';
}

class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.nim,
    this.profilePicture,
    this.location,
    this.address,
    this.industry,
    this.description,
    this.phone,
    this.website,
    this.isProfileCompleted,
    this.cv,
    this.portfolioUrl,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String email;
  final String role;
  final String? nim;
  final String? profilePicture;
  final String? location;
  final String? address;
  final String? industry;
  final String? description;
  final String? phone;
  final String? website;
  final bool? isProfileCompleted;
  final String? cv;
  final String? portfolioUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isAdmin => role.toLowerCase().trim() == 'admin';

  bool get isMitra => role == AuthRoles.mitra;
  bool get needsMitraOnboarding => isMitra && isProfileCompleted == false;
  bool get isMahasiswa => role == AuthRoles.mahasiswa;
  bool get canUseMobile => isMitra || isMahasiswa;

  AuthUser copyWith({
    String? id,
    String? name,
    String? email,
    String? role,
    String? nim,
    String? profilePicture,
    String? location,
    String? address,
    String? industry,
    String? description,
    String? phone,
    String? website,
    bool? isProfileCompleted,
    String? cv,
    String? portfolioUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AuthUser(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      nim: nim ?? this.nim,
      profilePicture: profilePicture ?? this.profilePicture,
      location: location ?? this.location,
      address: address ?? this.address,
      industry: industry ?? this.industry,
      description: description ?? this.description,
      phone: phone ?? this.phone,
      website: website ?? this.website,
      isProfileCompleted: isProfileCompleted ?? this.isProfileCompleted,
      cv: cv ?? this.cv,
      portfolioUrl: portfolioUrl ?? this.portfolioUrl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthUser &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          email == other.email &&
          role == other.role &&
          nim == other.nim &&
          profilePicture == other.profilePicture &&
          location == other.location &&
          address == other.address &&
          industry == other.industry &&
          description == other.description &&
          phone == other.phone &&
          website == other.website &&
          isProfileCompleted == other.isProfileCompleted &&
          cv == other.cv &&
          portfolioUrl == other.portfolioUrl;

  @override
  int get hashCode =>
      id.hashCode ^
      name.hashCode ^
      email.hashCode ^
      role.hashCode ^
      (nim?.hashCode ?? 0) ^
      (profilePicture?.hashCode ?? 0) ^
      (location?.hashCode ?? 0) ^
      (address?.hashCode ?? 0) ^
      (industry?.hashCode ?? 0) ^
      (description?.hashCode ?? 0) ^
      (phone?.hashCode ?? 0) ^
      (website?.hashCode ?? 0) ^
      (isProfileCompleted?.hashCode ?? 0) ^
      (cv?.hashCode ?? 0) ^
      (portfolioUrl?.hashCode ?? 0);
}
