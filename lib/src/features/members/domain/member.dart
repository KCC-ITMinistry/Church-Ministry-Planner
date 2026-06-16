import 'package:equatable/equatable.dart';
import '../../authentication/domain/app_user.dart';

class Member extends Equatable {
  final String id;
  final String name;
  final String email;
  final AppRole role;
  // We can add more aggregated stats here later if needed, e.g., teamCount
  
  const Member({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  @override
  List<Object?> get props => [id, name, email, role];
  
  Member copyWith({
    String? id,
    String? name,
    String? email,
    AppRole? role,
  }) {
    return Member(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
    );
  }
}
