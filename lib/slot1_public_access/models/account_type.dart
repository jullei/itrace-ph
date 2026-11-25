/// The two kinds of account that can log in.
enum AccountType {
  reportingUser(
    title: 'Reporting User',
    description: 'Report incidents, upload evidence, and track your reports.',
    iconPath: 'assets/icons/account_user.png',
  ),
  authorizedPersonnel(
    title: 'Authorized Personnel',
    description: 'Review, verify, and manage incident reports.',
    iconPath: 'assets/icons/account_personnel.png',
    note: 'Verified accounts only',
  );

  const AccountType({
    required this.title,
    required this.description,
    required this.iconPath,
    this.note,
  });

  final String title;
  final String description;
  final String iconPath;

  /// Short text shown in a pill, if any.
  final String? note;
}
