/// True when the app was started with SLOT5_API_URL (one URL covers Slots 3,
/// 5 and 6). Then Slot 6 reads and writes live data; otherwise the Sample
/// sources keep the screens working offline.
const bool slot6IsLive = bool.hasEnvironment('SLOT5_API_URL');
