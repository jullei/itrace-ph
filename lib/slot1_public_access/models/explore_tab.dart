/// The three tabs of the Explore page (Figma 1.6).
enum ExploreTab {
  scamAlerts('Scam Alerts'),
  safetyTips('Safety Tips'),
  about('About');

  const ExploreTab(this.label);

  final String label;
}
