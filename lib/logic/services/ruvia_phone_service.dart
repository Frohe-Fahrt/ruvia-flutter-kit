import "package:flutter/foundation.dart";
import "package:url_launcher/url_launcher.dart";

/// Starts a phone call from the device.
class RuviaPhoneService {
  /// Opens the address that dials; tests replace it.
  @visibleForTesting
  static Future<bool> Function(Uri url) debugOpenLink = launchUrl;

  const RuviaPhoneService();

  /// The address that dials [phone]: its digits, with a leading `+` when it has one.
  static Uri dialUri(String phone) {
    final trimmed = phone.trim();
    final digits = trimmed.replaceAll(RegExp(r"\D"), "");
    return Uri(scheme: "tel", path: trimmed.startsWith("+") ? "+$digits" : digits);
  }

  /// Calls [phone]: false when the device started nothing.
  Future<bool> call(String phone) async {
    try {
      return await debugOpenLink(dialUri(phone));
    } catch (_) {
      // A device that cannot make calls has nothing to open the address with.
      return false;
    }
  }
}
