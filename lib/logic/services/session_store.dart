import "dart:convert";

import "package:flutter_secure_storage/flutter_secure_storage.dart";
import "package:ruvia_kit/logic/models/session.dart";

/// Keeps the session in the platform's secure storage: the Keychain on iOS, the
/// Keystore on Android, encrypted local storage in the browser.
class SessionStore {
  static const String _key = "ruvia_session";

  final FlutterSecureStorage storage;

  // Readable after the first unlock, so the driver app can refresh its session in the
  // background while the phone is locked; never restored onto another device.
  const SessionStore({this.storage = const FlutterSecureStorage(iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device))});

  /// The stored session, or null when there is none or it cannot be read.
  Future<Session?> read() async {
    final value = await storage.read(key: _key);
    if (value == null) return null;

    try {
      return Session.fromMap(jsonDecode(value) as Map<String, dynamic>);
    } catch (_) {
      // An unreadable value, such as one an older kit wrote, counts as no session.
      await delete();
      return null;
    }
  }

  Future<void> write(Session session) => storage.write(key: _key, value: jsonEncode(session.toMap()));

  Future<void> delete() => storage.delete(key: _key);
}
