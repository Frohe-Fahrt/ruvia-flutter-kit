import "package:equatable/equatable.dart";

/// A customer of RUVIA, such as a transport authority's network.
class Tenant extends Equatable {
  final String id;
  final String name;

  const Tenant({required this.id, required this.name});

  static Tenant fromMap(Map<String, dynamic> map) {
    return Tenant(id: map["id"], name: map["name"]);
  }

  Tenant copyWith({String? id, String? name}) {
    return Tenant(id: id ?? this.id, name: name ?? this.name);
  }

  @override
  List<Object?> get props => [id, name];
}
