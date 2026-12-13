import "package:equatable/equatable.dart";
import "package:ruvia_kit/logic/models/enums/role.dart";

/// Who is signed in.
class User extends Equatable {
  final String id;

  /// Where sign-in codes go. A driver who signs in with a username and a password may
  /// have none.
  final String? email;
  final String? name;

  /// What a driver signs in with, together with the password the control centre gave.
  /// Users who sign in only by email have none.
  final String? username;

  /// What the user may do now. Empty for a passenger.
  final List<Role> roles;

  const User({required this.id, this.email, this.name, this.username, this.roles = const []});

  static User fromMap(Map<String, dynamic> map) {
    return User(
      id: map["id"],
      email: map["email"],
      name: map["name"],
      username: map["username"],
      roles: map["roles"] == null ? [] : [for (var role in map["roles"]) Role.fromString(role)],
    );
  }

  User copyWith({String? id, String? email, String? name, String? username, List<Role>? roles}) {
    return User(id: id ?? this.id, email: email ?? this.email, name: name ?? this.name, username: username ?? this.username, roles: roles ?? this.roles);
  }

  @override
  List<Object?> get props => [id, email, name, username, roles];
}
