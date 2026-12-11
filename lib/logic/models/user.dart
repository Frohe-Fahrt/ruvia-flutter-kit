import "package:equatable/equatable.dart";
import "package:ruvia_kit/logic/models/enums/role.dart";

/// Who is signed in.
class User extends Equatable {
  final String id;
  final String email;
  final String? name;

  /// What the user may do now. Empty for a passenger.
  final List<Role> roles;

  const User({required this.id, required this.email, this.name, this.roles = const []});

  static User fromMap(Map<String, dynamic> map) {
    return User(
      id: map["id"],
      email: map["email"],
      name: map["name"],
      roles: map["roles"] == null ? [] : [for (var role in map["roles"]) Role.fromString(role)],
    );
  }

  User copyWith({String? id, String? email, String? name, List<Role>? roles}) {
    return User(id: id ?? this.id, email: email ?? this.email, name: name ?? this.name, roles: roles ?? this.roles);
  }

  @override
  List<Object?> get props => [id, email, name, roles];
}
