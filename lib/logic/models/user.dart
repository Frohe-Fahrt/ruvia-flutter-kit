import "package:equatable/equatable.dart";
import "package:ruvia_kit/logic/models/enums/platform_role.dart";
import "package:ruvia_kit/logic/models/membership.dart";

/// Who is signed in.
class User extends Equatable {
  final String id;
  final String email;
  final String? name;
  final PlatformRole? platformRole;

  /// The memberships that give rights now, each with its organisation and tenant.
  final List<Membership> memberships;

  const User({required this.id, required this.email, this.name, this.platformRole, this.memberships = const []});

  static User fromMap(Map<String, dynamic> map) {
    return User(
      id: map["id"],
      email: map["email"],
      name: map["name"],
      platformRole: map["platformRole"] == null ? null : PlatformRole.fromString(map["platformRole"]),
      memberships: map["memberships"] == null ? [] : [for (var membership in map["memberships"]) Membership.fromMap(membership)],
    );
  }

  User copyWith({String? id, String? email, String? name, PlatformRole? platformRole, List<Membership>? memberships}) {
    return User(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      platformRole: platformRole ?? this.platformRole,
      memberships: memberships ?? this.memberships,
    );
  }

  @override
  List<Object?> get props => [id, email, name, platformRole, memberships];
}
