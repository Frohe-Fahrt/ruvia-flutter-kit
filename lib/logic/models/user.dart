import "package:equatable/equatable.dart";

/// Who is signed in.
class User extends Equatable {
  final String id;
  final String email;
  final String? name;

  const User({required this.id, required this.email, this.name});

  static User fromMap(Map<String, dynamic> map) {
    return User(id: map["id"], email: map["email"], name: map["name"]);
  }

  User copyWith({String? id, String? email, String? name}) {
    return User(id: id ?? this.id, email: email ?? this.email, name: name ?? this.name);
  }

  @override
  List<Object?> get props => [id, email, name];
}
