import "package:equatable/equatable.dart";
import "package:ruvia_kit/logic/models/enums/organisation_kind.dart";

/// An authority or an operator within a tenant.
class Organisation extends Equatable {
  final String id;
  final String name;
  final OrganisationKind kind;

  const Organisation({required this.id, required this.name, required this.kind});

  static Organisation fromMap(Map<String, dynamic> map) {
    return Organisation(id: map["id"], name: map["name"], kind: OrganisationKind.fromString(map["kind"]));
  }

  Organisation copyWith({String? id, String? name, OrganisationKind? kind}) {
    return Organisation(id: id ?? this.id, name: name ?? this.name, kind: kind ?? this.kind);
  }

  @override
  List<Object?> get props => [id, name, kind];
}
