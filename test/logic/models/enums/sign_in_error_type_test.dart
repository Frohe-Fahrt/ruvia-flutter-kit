import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../../helpers/screen_test_harness.dart";

void main() {
  Future<String> messageOf(WidgetTester tester, SignInErrorType errorType, {int? retryAfter}) async {
    late String message;
    await pumpLocalizedScreen(
      tester,
      Builder(
        builder: (context) {
          message = errorType.getMessage(context, retryAfter: retryAfter);
          return const SizedBox.shrink();
        },
      ),
      locale: const Locale("en"),
    );
    return message;
  }

  group("getMessage", () {
    testWidgets("names each error", (tester) async {
      expect(await messageOf(tester, SignInErrorType.invalidEmail), "Please enter your full email address.");
      expect(await messageOf(tester, SignInErrorType.invalidCode), "This code does not match. Please enter the code from the latest email.");
      expect(await messageOf(tester, SignInErrorType.emailNotSent), "We could not send the email just now. Please try again in a moment.");
      expect(await messageOf(tester, SignInErrorType.noConnection), "No connection. Please check your internet and try again.");
    });

    testWidgets("rounds the wait up to whole minutes", (tester) async {
      expect(await messageOf(tester, SignInErrorType.tooManyRequests, retryAfter: 90), "You can ask for a new code in 2 minutes.");
    });

    testWidgets("says at least one minute", (tester) async {
      expect(await messageOf(tester, SignInErrorType.tooManyRequests, retryAfter: 10), "You can ask for a new code in 1 minute.");
      expect(await messageOf(tester, SignInErrorType.tooManyRequests, retryAfter: 0), "You can ask for a new code in 1 minute.");
      expect(await messageOf(tester, SignInErrorType.tooManyRequests), "You can ask for a new code in 1 minute.");
    });

    testWidgets("says at most an hour, the window the limit counts in", (tester) async {
      expect(await messageOf(tester, SignInErrorType.tooManyRequests, retryAfter: 4000), "You can ask for a new code in 60 minutes.");
    });
  });
}
