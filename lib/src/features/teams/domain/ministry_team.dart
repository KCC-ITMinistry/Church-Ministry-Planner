import 'package:equatable/equatable.dart';

class TeamMember extends Equatable {
  final String id;
  final String name;
  final String role; // e.g. "Vocalist", "Leader" (Team Role)
  final String? appRole; // e.g. "Volunteer", "Admin" (App Role)
  final String? addedBy;
  
  const TeamMember({
    required this.id,
    required this.name,
    required this.role,
    this.appRole,
    this.addedBy,
  });

  @override
  List<Object?> get props => [id, name, role, appRole, addedBy];

  TeamMember copyWith({
    String? id,
    String? name,
    String? role,
    String? appRole,
    String? addedBy,
  }) {
    return TeamMember(
      id: id ?? this.id,
      name: name ?? this.name,
      role: role ?? this.role,
      appRole: appRole ?? this.appRole,
      addedBy: addedBy ?? this.addedBy,
    );
  }
}

class MinistryTeam extends Equatable {
  final String id;
  final String name;
  final String description;
  final List<TeamMember> members;
  final List<String> roles;
  final String? addedBy;

  const MinistryTeam({
    required this.id,
    required this.name,
    required this.description,

    this.members = const [],
    this.roles = const [],
    this.addedBy,
  });

  MinistryTeam copyWith({
    String? id,
    String? name,
    String? description,
    List<TeamMember>? members,
    List<String>? roles,
    String? addedBy,
  }) {
    return MinistryTeam(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      members: members ?? this.members,
      roles: roles ?? this.roles,
      addedBy: addedBy ?? this.addedBy,
    );
  }

  @override
  List<Object?> get props => [id, name, description, members, roles, addedBy];
}
