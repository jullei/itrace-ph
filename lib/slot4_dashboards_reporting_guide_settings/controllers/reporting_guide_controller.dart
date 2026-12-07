import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/models/report_form_request.dart';
import '../../shared/utils/page_opener.dart';
import '../../shared/utils/reporting_tabs.dart';
import '../../shared/widgets/reporting_bottom_nav.dart';
import '../models/guide_content.dart';
import '../services/link_opener.dart';

/// The screens of the guide, in order.
enum GuideStage {
  start,
  chooseType,
  secureEvidence,
  contactBank,
  whereToReport,
  fileReport;

  /// 1 to 4 on the step screens, null before them.
  int? get stepNumber => switch (this) {
    GuideStage.start || GuideStage.chooseType => null,
    GuideStage.secureEvidence => 1,
    GuideStage.contactBank => 2,
    GuideStage.whereToReport => 3,
    GuideStage.fileReport => 4,
  };
}

/// The Reporting Guide (Final Paper 2.3.4.2): choose an incident type, then
/// four steps. Nothing here is saved or sent; leaving the guide forgets it.
class ReportingGuideController extends ChangeNotifier {
  ReportingGuideController(NavigatorState navigator, {LinkOpener? openLink})
    : _navigator = navigator,
      _pages = PageOpener(navigator),
      _tabs = ReportingTabs(navigator),
      _openLink = openLink ?? linkOpener;

  final NavigatorState _navigator;
  final PageOpener _pages;
  final ReportingTabs _tabs;
  final LinkOpener _openLink;

  GuideStage _stage = GuideStage.start;
  GuideCategory? _category;
  final Set<int> _checked = {};
  bool _contactedBank = false;
  bool _isDisposed = false;

  GuideStage get stage => _stage;

  /// The chosen incident type, or null before one is chosen.
  GuideCategory? get category => _category;

  /// Continue on the type screen stays disabled until a type is chosen.
  bool get canContinue => _category != null;

  /// Step 1 checkboxes: a personal aid only, never saved.
  bool isChecked(int item) => _checked.contains(item);
  int get checkedCount => _checked.length;

  /// Step 2's optional "I've contacted my bank or e-wallet".
  bool get contactedBank => _contactedBank;

  /// Step 3: the recommended authorities first.
  List<GuideAuthority> get authorities => _category == null
      ? GuideContent.authorities
      : GuideContent.authoritiesFor(_category!);

  bool isRecommended(GuideAuthority authority) =>
      _category?.recommended.contains(authority) ?? false;

  /// "PNP-ACG, BSP" for the summary on Step 4.
  String get recommendedSummary =>
      _category?.recommended.map((a) => a.shortName).join(', ') ?? '';

  /// "2 of 4 items" for the summary on Step 4.
  String get evidenceSummary {
    final int total = _category?.evidence.length ?? 0;
    return '$checkedCount of $total ${total == 1 ? 'item' : 'items'}';
  }

  void startGuide() => _goTo(GuideStage.chooseType);

  /// Choosing another type changes the checklist and the recommended
  /// offices; the checkboxes start empty again.
  void selectCategory(GuideCategory category) {
    if (_category == category) return;
    _category = category;
    _checked.clear();
    _notify();
  }

  /// From the type screen to Step 1.
  void continueToSteps() {
    if (!canContinue) return;
    _goTo(GuideStage.secureEvidence);
  }

  /// "Change" on a step: back to the type screen, keeping the choice.
  void changeType() => _goTo(GuideStage.chooseType);

  void toggleEvidence(int item) {
    if (!_checked.remove(item)) _checked.add(item);
    _notify();
  }

  void toggleContactedBank() {
    _contactedBank = !_contactedBank;
    _notify();
  }

  /// Next step on Steps 1 to 3.
  void next() {
    final GuideStage? following = switch (_stage) {
      GuideStage.secureEvidence => GuideStage.contactBank,
      GuideStage.contactBank => GuideStage.whereToReport,
      GuideStage.whereToReport => GuideStage.fileReport,
      _ => null,
    };
    if (following != null) _goTo(following);
  }

  /// The guide's own back: the previous screen. Returns false on the start
  /// screen, where Back leaves the guide.
  bool back() {
    final GuideStage? previous = switch (_stage) {
      GuideStage.start => null,
      GuideStage.chooseType => GuideStage.start,
      GuideStage.secureEvidence => GuideStage.chooseType,
      GuideStage.contactBank => GuideStage.secureEvidence,
      GuideStage.whereToReport => GuideStage.contactBank,
      GuideStage.fileReport => GuideStage.whereToReport,
    };
    if (previous == null) return false;
    _goTo(previous);
    return true;
  }

  /// The back arrow in the top bar.
  void backFromTopBar() {
    if (!back()) _navigator.maybePop();
  }

  /// Opens an office's website or email outside the app.
  Future<bool> openAuthority(GuideAuthority authority) =>
      _openLink(authority.link);

  /// Step 4: the report form with the chosen type already selected.
  Future<void> startReport() => _pages.open(
    AppRoutes.reportForm,
    arguments: ReportFormRequest(category: _category?.name),
  );

  void backToDashboard() => _tabs.open(ReportingTab.home);

  void selectTab(ReportingTab tab) => _tabs.open(tab);

  void _goTo(GuideStage stage) {
    _stage = stage;
    _notify();
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
