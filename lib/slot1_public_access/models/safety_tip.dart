/// One public safety tip.
class SafetyTip {
  const SafetyTip({
    required this.title,
    required this.description,
    required this.iconPath,
    this.iconSize = 21.1,
  });

  final String title;
  final String description;
  final String iconPath;
  final double iconSize;
}
