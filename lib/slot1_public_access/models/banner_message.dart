/// The three banner colors in Figma: danger (pink), warning (cream) and info
/// (blue).
enum BannerKind { danger, warning, info }

/// A message shown in a banner above a form.
class BannerMessage {
  const BannerMessage(this.kind, this.text);

  const BannerMessage.danger(this.text) : kind = BannerKind.danger;
  const BannerMessage.warning(this.text) : kind = BannerKind.warning;
  const BannerMessage.info(this.text) : kind = BannerKind.info;

  final BannerKind kind;
  final String text;
}
