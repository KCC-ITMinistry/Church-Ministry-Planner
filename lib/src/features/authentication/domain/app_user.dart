import 'package:equatable/equatable.dart';

enum AppRole {
  itAdmin, // Super Admin
  admin,
  keyLeader, // Formerly Leader
  impactLeader, // New Role: Leader privs + View All Teams
  coLeader,
  volunteer,
}

class AppUser extends Equatable {
  final String uid;
  final String email;
  final String name;
  final AppRole role;
  final bool mustChangePassword;

  const AppUser({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
    this.mustChangePassword = false,
  });

  @override
  List<Object?> get props => [uid, email, name, role, mustChangePassword];

  bool get isAdmin => role == AppRole.admin || role == AppRole.itAdmin;
  bool get isITAdmin => role == AppRole.itAdmin;
  
  // "Leader Support" check - broadly includes anyone with leader-like privs
  bool get isLeader => role == AppRole.keyLeader || role == AppRole.impactLeader || role == AppRole.coLeader || isAdmin; 
  
  bool get isKeyLeader => role == AppRole.keyLeader;
  bool get isImpactLeader => role == AppRole.impactLeader;


  AppUser copyWith({
    String? uid,
    String? email,
    String? name,
    AppRole? role,
    bool? mustChangePassword,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      name: name ?? this.name,
      role: role ?? this.role,
      mustChangePassword: mustChangePassword ?? this.mustChangePassword,
    );
  }

  @override
  bool get stringify => true;
}
