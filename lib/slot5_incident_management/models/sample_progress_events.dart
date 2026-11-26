import 'progress_event.dart';

/// STATIC SAMPLE DATA copied from Figma 5.8, for frontend demonstration only.
///
/// Figma gives a timeline only for INC-00122, so other incidents have none.
/// Newest first, as drawn.
///
/// FIGMA INCONSISTENCY, kept as drawn: these events are dated Nov 21, 2026,
/// but 5.6 and 5.10 show INC-00122 as reported and assigned on Nov 19, 2026.
const Map<String, List<ProgressEvent>> sampleProgressEvents = {
  'INC-00122': [
    ProgressEvent(
      title: 'Investigation started',
      description: 'Requested records from the loan provider.',
      author: 'Officer J. Reyes',
      dateLabel: 'Nov 21, 2026',
      timeLabel: '10:25 AM',
    ),
    ProgressEvent(
      title: 'Assigned to personnel',
      description: 'Insp. M. Villanueva, PNP-ACG',
      author: 'Officer J. Reyes',
      dateLabel: 'Nov 21, 2026',
      timeLabel: '10:21 AM',
    ),
    ProgressEvent(
      title: 'Incident verified',
      description: 'Evidence consistent with report.',
      author: 'Officer J. Reyes',
      dateLabel: 'Nov 21, 2026',
      timeLabel: '10:17 AM',
    ),
    ProgressEvent(
      title: 'Report submitted',
      description: 'Submitted by Ana Reyes',
      author: 'Ana Reyes',
      dateLabel: 'Nov 21, 2026',
      timeLabel: '9:53 AM',
    ),
  ],
};
