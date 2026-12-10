import "package:equatable/equatable.dart";

/// A signed-in session: the access token goes with every request until
/// [accessTokenExpiresAt]; the refresh token buys a new pair until [expiresAt].
class Session extends Equatable {
  final String accessToken;
  final DateTime accessTokenExpiresAt;
  final String refreshToken;
  final DateTime expiresAt;

  const Session({required this.accessToken, required this.accessTokenExpiresAt, required this.refreshToken, required this.expiresAt});

  static Session fromMap(Map<String, dynamic> map) {
    return Session(
      accessToken: map["accessToken"],
      accessTokenExpiresAt: DateTime.parse(map["accessTokenExpiresAt"]).toLocal(),
      refreshToken: map["refreshToken"],
      expiresAt: DateTime.parse(map["expiresAt"]).toLocal(),
    );
  }

  /// The session in the shape [fromMap] reads, for secure storage.
  Map<String, dynamic> toMap() {
    return {
      "accessToken": accessToken,
      "accessTokenExpiresAt": accessTokenExpiresAt.toUtc().toIso8601String(),
      "refreshToken": refreshToken,
      "expiresAt": expiresAt.toUtc().toIso8601String(),
    };
  }

  Session copyWith({String? accessToken, DateTime? accessTokenExpiresAt, String? refreshToken, DateTime? expiresAt}) {
    return Session(
      accessToken: accessToken ?? this.accessToken,
      accessTokenExpiresAt: accessTokenExpiresAt ?? this.accessTokenExpiresAt,
      refreshToken: refreshToken ?? this.refreshToken,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }

  @override
  List<Object?> get props => [accessToken, accessTokenExpiresAt, refreshToken, expiresAt];
}
