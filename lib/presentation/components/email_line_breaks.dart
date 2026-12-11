/// [email] as text that wraps only before its "@": the part before it and the domain each
/// stay on one line while they fit one. Every other break point an email has, after a hyphen,
/// is closed with a word joiner, and a zero-width space opens one before the "@".
///
/// The added characters are invisible. Give the [Text] that shows the result the plain
/// email as its semantics label, so a screen reader gets the address as it was typed.
String emailBreakingOnlyBeforeAt(String email) => email.replaceAll("-", "-$_wordJoiner").replaceAll("@", "$_zeroWidthSpace@");

const String _wordJoiner = "\u2060";
const String _zeroWidthSpace = "\u200B";
