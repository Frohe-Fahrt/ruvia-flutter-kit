import "package:equatable/equatable.dart";

/// A signed-in session: the access token goes with every request until
/// [accessTokenExpiresAt]; the refresh token buys a new pair until [expiresAt].
class Session extends Equatable {
  final String accessToken;
  final DateTime accessTokenExpiresAt;
  final String refreshToken;
  final DateTime expiresAt;

  /// Names the sign-in the session comes from: `GraphqlService.startSession` gives a
  /// session one, and its refreshes keep it. Tabs of one browser share the stored
  /// session; by it a tab tells a refresh of its own sign-in from another sign-in. The
  /// API knows nothing of it. Null in a session straight from the API, and in one stored
  /// by a kit before 0.57.2 until `GraphqlService.restoreSession` gives it one.
  final String? signInId;

  const Session({required this.accessToken, required this.accessTokenExpiresAt, required this.refreshToken, required this.expiresAt, this.signInId});

  static Session fromMap(Map<String, dynamic> map) {
    return Session(
      accessToken: map["accessToken"],
      accessTokenExpiresAt: DateTime.parse(map["accessTokenExpiresAt"]).toLocal(),
      refreshToken: map["refreshToken"],
      expiresAt: DateTime.parse(map["expiresAt"]).toLocal(),
      signInId: map["signInId"] as String?,
    );
  }

  /// The session in the shape [fromMap] reads, for secure storage.
  Map<String, dynamic> toMap() {
    return {
      "accessToken": accessToken,
      "accessTokenExpiresAt": accessTokenExpiresAt.toUtc().toIso8601String(),
      "refreshToken": refreshToken,
      "expiresAt": expiresAt.toUtc().toIso8601String(),
      if (signInId != null) "signInId": signInId,
    };
  }

  Session copyWith({String? accessToken, DateTime? accessTokenExpiresAt, String? refreshToken, DateTime? expiresAt, String? signInId}) {
    return Session(
      accessToken: accessToken ?? this.accessToken,
      accessTokenExpiresAt: accessTokenExpiresAt ?? this.accessTokenExpiresAt,
      refreshToken: refreshToken ?? this.refreshToken,
      expiresAt: expiresAt ?? this.expiresAt,
      signInId: signInId ?? this.signInId,
    );
  }

  @override
  List<Object?> get props => [accessToken, accessTokenExpiresAt, refreshToken, expiresAt, signInId];
}
