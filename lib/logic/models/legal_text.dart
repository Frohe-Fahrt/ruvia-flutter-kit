import "package:equatable/equatable.dart";
import "package:ruvia_kit/logic/models/enums/legal_text_kind.dart";

/// One version of a legal text of the installation: a link to the page that holds it
/// ([url]) or the text itself ([body], paragraphs parted by a blank line). Exactly one
/// of the two is set.
class LegalText extends Equatable {
  final String id;
  final LegalTextKind kind;
  final int version;
  final String? url;
  final String? body;
  final DateTime publishedAt;

  const LegalText({required this.id, required this.kind, required this.version, this.url, this.body, required this.publishedAt});

  /// The paragraphs of [body], without the blank lines between them; none for a link.
  List<String> get paragraphs {
    return [
      for (final paragraph in (body ?? "").split(RegExp(r"\n\s*\n")))
        if (paragraph.trim().isNotEmpty) paragraph.trim(),
    ];
  }

  static LegalText fromMap(Map<String, dynamic> map) {
    return LegalText(
      id: map["id"],
      kind: LegalTextKind.fromString(map["kind"]),
      version: map["version"],
      url: map["url"],
      body: map["body"],
      publishedAt: DateTime.parse(map["publishedAt"]).toLocal(),
    );
  }

  @override
  List<Object?> get props => [id, kind, version, url, body, publishedAt];
}
