import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/services/link_opener.dart';
import 'package:itraceph/slot5_incident_management/models/evidence_file.dart';
import 'package:itraceph/slot5_incident_management/services/evidence_link_source.dart';
import 'package:itraceph/slot5_incident_management/services/slot5_json.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/evidence_preview_sheet.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/evidence_zoom_view.dart';

class _FakeLinks implements EvidenceLinkSource {
  _FakeLinks(this.result);
  final Uri? result;
  @override
  Future<Uri?> link(EvidenceFile file) async => result;
}

Future<void> _pump(WidgetTester tester, EvidenceFile file) => tester.pumpWidget(
  MaterialApp(home: Scaffold(body: EvidencePreviewSheet(file: file))),
);

void main() {
  final LinkOpener savedOpener = linkOpener;
  final EvidenceLinkSource savedSource = evidenceLinkSource;
  tearDown(() {
    linkOpener = savedOpener;
    evidenceLinkSource = savedSource;
  });

  test('details keeps the storage key of each evidence row', () {
    final d = Slot5Json.details({
      'report': {'reference_no': 'ITP-1'},
      'evidence': [
        {'file_name': 'a.jpg', 'file_type': 'JPG', 'storage_key': 'u/1.jpg'},
        {'file_name': 'b.pdf', 'file_type': 'PDF'},
      ],
    });
    expect(d.evidenceFiles[0].storageKey, 'u/1.jpg');
    expect(d.evidenceFiles[1].storageKey, isNull);
  });

  testWidgets('a sample file keeps the demo preview', (tester) async {
    await _pump(
      tester,
      const EvidenceFile(name: 'a.png', type: 'PNG', uploadedLabel: 'x'),
    );
    expect(find.text('Evidence preview'), findsOneWidget);
    expect(find.textContaining('Demo only'), findsOneWidget);
  });

  testWidgets('a real file enables Download and opens the link', (tester) async {
    final Uri url = Uri.parse('https://example.test/signed');
    evidenceLinkSource = _FakeLinks(url);
    Uri? opened;
    linkOpener = (Uri l) async {
      opened = l;
      return true;
    };
    await _pump(
      tester,
      const EvidenceFile(
        name: 'r.pdf',
        type: 'PDF',
        uploadedLabel: 'x',
        storageKey: 'u/1.pdf',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Demo only'), findsNothing);
    expect(find.text('PDF file'), findsOneWidget);
    await tester.tap(find.text('Download'));
    await tester.pump();
    expect(opened, url);
  });

  testWidgets('tapping a photo opens the zoom view; a PDF has none', (
    tester,
  ) async {
    evidenceLinkSource = _FakeLinks(Uri.parse('https://example.test/signed'));
    await _pump(
      tester,
      const EvidenceFile(
        name: 'r.jpg',
        type: 'JPG',
        uploadedLabel: 'x',
        storageKey: 'u/1.jpg',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tap the photo to zoom'), findsOneWidget);

    await tester.tap(find.text('Tap the photo to zoom'));
    await tester.pumpAndSettle();
    expect(find.byType(EvidenceZoomView), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);

    // The X returns to the preview (a full-screen page shows a close button).
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(find.byType(EvidenceZoomView), findsNothing);
    expect(find.text('Download'), findsOneWidget);

    await _pump(
      tester,
      const EvidenceFile(
        name: 'r.pdf',
        type: 'PDF',
        uploadedLabel: 'x',
        storageKey: 'u/2.pdf',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tap the photo to zoom'), findsNothing);
  });

  testWidgets('a file that cannot be opened says so', (tester) async {
    evidenceLinkSource = _FakeLinks(null);
    await _pump(
      tester,
      const EvidenceFile(
        name: 'r.jpg',
        type: 'JPG',
        uploadedLabel: 'x',
        storageKey: 'u/1.jpg',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("This file can't be opened."), findsOneWidget);
  });
}
