import "package:equatable/equatable.dart";
import "package:ruvia_kit/logic/models/enums/role.dart";
import "package:ruvia_kit/logic/models/organisation.dart";
import "package:ruvia_kit/logic/models/tenant.dart";

/// A user's role in one organisation.
class Membership extends Equatable {
  final String id;
  final Role role;
  final Organisation organisation;
  final Tenant tenant;

  const Membership({required this.id, required this.role, required this.organisation, required this.tenant});

  static Membership fromMap(Map<String, dynamic> map) {
    return Membership(
      id: map["id"],
      role: Role.fromString(map["role"]),
      organisation: Organisation.fromMap(map["organisation"]),
      tenant: Tenant.fromMap(map["tenant"]),
    );
  }

  Membership copyWith({String? id, Role? role, Organisation? organisation, Tenant? tenant}) {
    return Membership(id: id ?? this.id, role: role ?? this.role, organisation: organisation ?? this.organisation, tenant: tenant ?? this.tenant);
  }

  @override
  List<Object?> get props => [id, role, organisation, tenant];
}
