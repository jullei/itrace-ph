# Slot 5 hi-fi spec (from Figma "High Fidelity", extracted Dec 6 2026)
Delete this file before pushing if you don't want it in the repo.
Frame width 390. Sizes are logical px. Reuse existing widgets/theme tokens; add tokens only for colors missing below.

## Color tokens
- primary red #C03C3A; dark red #992623; red tint #FBDDDB; text #2B2321; muted text #6E6563; border #EEEDEB; card white; note box #F1EFEE
- disabled button bg #EEEDEB, text #A59D9B
- checked/error-tinted row bg #FDF1F0, border #F3C4C1
- info banner bg #E3EEFB, text #1F4E8C
- Status chip (bg / text): Submitted #FFEBD9 / #A3460A; Under Review #FEF7E1 / #8A6412; Needs More Information #E3EEFB / #1F4E8C; Verified #E4F2E7 / #2E6B3E; Resolved #DDEEF0 / #1E5E66; Rejected #FBDDDB / #992623
- Category chip: bg #FBDDDB, text #992623, 12 Bold. Status chip: 22 high, 12 Bold.
- Text styles: screen title 17-22 Bold; card title 15 Bold; body 12-13 Regular; labels 11 Bold muted; buttons 15-16 Bold.

## Bottom nav (all screens): Home, Reports, Records, Related, Access. Labels 11. Active item = Bold #C03C3A with tint pill #FBDDDB (68x52); inactive Regular #6E6563.

## 5.1 Personnel Dashboard
- Header: avatar tile 44x44 tint with initials "JR" (16 Bold #C03C3A); "Good morning," (12 muted); "Officer J. Reyes" (16 Bold); bell with red badge "3".
- Chips row: "Authorized Officer" (tint bg, #992623 12 Bold) and "Quezon City" (bg #EEEDEB, muted 12 Bold).
- Six stat tiles, 2 columns, each 175x62, gap 8: count 22 Bold + label 12 Regular, colors per status above. Order: Submitted, Under Review / Needs More Information, Verified / Resolved, Rejected. Counts come from /dashboard.
- Heading "Administrative Functions" (15 Bold). (MISSING in app today)
- Four function rows (card 357x57, white, border #EEEDEB, icon tile 36x36 tint, title 14 Bold, subtitle 12 muted):
  View & Review Reports / "Screen, verify, request info or reject"; Manage Incident Records / "Search and open stored report records"; Identify Related Incidents / "Possible connections by contact number"; Manage Evidence & Access / "Open evidence and set who can view it".
- Heading "Latest Submitted" (15 Bold) with "See All" (13 Bold #C03C3A) on the right -> reports list. (MISSING)
- Latest card = same report card as 5.2 (see below), showing the most recent Submitted report.

## 5.2 Incident Reports
- Title "Incident Reports" (22 Bold), subtitle "Review and manage submitted reports" (13 muted).
- Search field (357x43, white, border): placeholder "Reference number, Title, Reporting User, Category".
- Horizontal filter chips, 31 high: All (active: bg #FDCBC8, border #C03C3A, text #992623 Bold), Submitted, Under Review, Needs More Information, Verified, Resolved, Rejected (inactive: white, border #EEEDEB, text #2B2321 13 Regular).
- Report card (357 wide, white, border): row 1 = category chip + status chip; title 15 Bold; description 13 muted, 1 line with ellipsis; "ITP-2026-0124 · Nov 21, 2026 · Gabrielle Lim" (12 muted); footer: attachment icon + "4 files" (12 muted) left, "Review Report" (13 Bold #C03C3A) right.
- Reports tab active in nav.

## 5.3 Report Details (Submitted)
- Top bar: back arrow, centered reference number "ITP-2026-0124" (17 Bold).
- Details card (white, border): category chip + status chip; title 16 Bold; description 12; then key/value rows (13; key Regular muted left, value Bold right-aligned): Date submitted, Date and time, City (within NCR), Platform, Scammer contact no., E-wallet, Suspect name, Suspect link, Amount lost (₱). Show a row only when the report has that value.
- Reporting user card: "REPORTING USER" (11 Bold muted); avatar tile with initials; name 14 Bold; "Verified Email" pill (bg #E4F2E7, text #2E6B3E, 10 Semi Bold); "email · phone" (11 muted); note "Confidential · visible to Quezon City officers only." (11 muted; city = officer's city).
- Evidence card: "EVIDENCE (4)" (11 Bold muted), links "Manage Access" and "Review All" (13 Bold #C03C3A); four 75x40 thumbnails (#F6F1F0; PDF shows a tint tile with "PDF" label).
- Primary button "Start Review" (358x52, #C03C3A, white 16 Bold). Only action for Submitted.
- Bottom row links (13 Bold #C03C3A): "Incident History" (left), "Related Incidents (2)" (right).

## 5.3b Report Details - Under Review
Same as 5.3 except: chip "Under Review" (#FEF7E1 / #8A6412) and three actions: "Verify Report" (filled #C03C3A), "Request Additional Information" (white, border #C03C3A, text #C03C3A 15 Bold, 357x43), "Reject Report" (white, border #992623, text #992623 15 Bold, 357x43).

## 5.4 Evidence Review
- Title "Evidence Review"; subtitle "ITP-2026-0124 · Paid ₱4,800 via e-wallet for a pre-loved camera.… · 4 files" (12 muted).
- One white card holding file rows: 40x40 tint tile with extension label (PNG/JPG/PDF, 11 Bold #992623), filename 14 Bold, "PNG · Uploaded Nov 21, 2026" (12 muted), outlined "View" button (65x31, border #C03C3A, text 13 Bold #C03C3A).
- Note box (#F1EFEE, 72 high): "Accepted formats: PNG, JPG/JPEG, PDF · max 10 MB per file. Officers can view and download but cannot edit or delete evidence." (12 muted)

## 5.5 / 5.6 Verify Incident
- Title "Verify Incident". Summary card: title 15 Bold, "ITP-2026-0124 · Gabrielle Lim · 4 evidence files" (12 muted).
- Info banner (#E3EEFB, text #1F4E8C 12; bold parts "first screening"): "This is the officer's first screening. After you confirm, the report goes to QA / HR for final review before it becomes Verified." NOTE: the paper says the Admin does the second screening. Keep the paper wording ("the Admin's second screening") instead of "QA / HR" and tell me about every such conflict.
- "Verification checklist" (15 Bold); counter right "2 of 5" (11 Bold muted); "* All 5 checks required" (11, #992623).
- Five rows (357x47, 14 Regular, asterisk): Submitted information reviewed *; Evidence examined *; Details are complete *; Incident is legitimate *; Report is relevant and valid *. Unchecked = white + border #EEEDEB. Checked = tint bg #FDF1F0 + border #F3C4C1.
- Button "Verify Incident" (358x52): disabled (#EEEDEB, text #A59D9B) with helper "Complete all 5 checks to continue" (11 muted, centered); enabled when 5 of 5 (#C03C3A, white) with helper "All checks complete".
