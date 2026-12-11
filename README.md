# My Deen

My Deen is a Flutter app for daily prayer, Quran reading, and Islamic practice. Home, Prayer, Quran, Duas, and More use the existing glass navigation, cards, and light and dark themes.

## Running the project

Run these commands from `my_deen` using Flutter with Dart 3.13.2 or newer.

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --release
flutter build windows --release
```

The Android release configuration currently uses the development signing key and the sample application ID. Configure release signing and confirm the production application ID before distributing an APK or app bundle. Keep the existing application ID and signing identity for an in-place update that preserves installed app data.

## Prayer

Open **Prayer → location icon** or **More → Prayer settings**. Choose a city, use foreground device location, or enter coordinates. Preset cities carry their own IANA time zones. Manual coordinates can use an IANA zone or the device zone. Device location is refreshed on launch or resume when already permitted, and the last saved coordinates work offline.

The initial method is Muslim World League and the initial Asr selection is Standard. Karachi (18° Fajr and 18° Isha), ISNA, and Egyptian methods are also available. The Asr setting and minute adjustments apply independently of the city. Calculated times can differ from mosque timetables.

Adhan Dart calculates the five prayers and sunrise locally. IANA time-zone data handles DST for fixed cities. Sunrise appears in the schedule without counting toward the five daily completions or reminders. The countdown looks ahead to the next day’s Fajr and updates on resume. Completion is manual and keyed to the date at the selected prayer location.

The deterministic Karachi test uses 24.86° N, 67.01° E on 7 November 2026 with the Karachi method and Hanafi Asr. It allows two minutes for rounding and method offsets against [AlAdhan’s reference](https://api.aladhan.com/v1/timings/07-11-2026?latitude=24.86&longitude=67.01&method=1&school=1&timezonestring=Asia%2FKarachi). A separate test covers the New York spring DST transition.

## Quran, Duas, and More

- Al Quran Cloud supplies the Uthmani Arabic edition, Saheeh International English, and Fateh Muhammad Jalandhry Urdu. Each response is checked by edition, Surah, verse count, and ayah order. Arabic for previously opened Surahs is cached on device. English and Urdu require a connection.
- Arabic Uthmani text is from the [Tanzil Project](https://tanzil.net), copyright © 2007–2021 under CC BY 3.0 with verbatim-use terms. See [Tanzil’s text license](https://tanzil.net/docs/text_license) and [Al Quran Cloud’s API documentation](https://alquran.cloud/api). Confirm translation rights for the intended distribution before release.
- The starter Duas collection contains five references from the Quran with category, search, and favorite controls. It opens the verse in the existing reader.
- More includes a persistent Dhikr counter and goal, a Qibla bearing clockwise from true north, a calculated Umm al-Qura date with a ±2-day adjustment, and theme settings. The Qibla diagram has a fixed north reference. The Hijri date can differ from local moon sighting.
- Quran audio playback and full app-language switching are outside the current implementation.

## Android reminders

More → **Prayer reminders** enables each prayer independently. My Deen schedules seven days on Android, refreshes when the app opens or resumes and when the prayer schedule changes, and restores pending alarms after a reboot. Android can delay notifications under its battery and idle policies. A reminder uses the device’s notification sound. Reopen the app at least weekly to extend the schedule. Windows displays the prayer timetable and countdown with an Android-only reminder explanation.

## Storage

Prayer history retains the original `prayer_completed_<year>-<month>-<day>_<prayer>` keys. Quran bookmarks and font size retain their existing keys. The reader reads old last-Surah and last-page keys, then saves new positions as a single record in `quran_last_read_v2`. Existing keys are kept.

The new direct dependencies are `adhan_dart` for offline prayer times and Qibla bearing, `geolocator` for foreground location, `timezone` for IANA time zones, and `hijri_core` for the Umm al-Qura calendar. Android reminders use the Android alarm and notification APIs through a Flutter method channel.

## Verification

- Dependency resolution and static analysis passed. All 18 Flutter tests passed.
- Android release built at `build/app/outputs/flutter-apk/app-release.apk`. The APK declares minSdk 24 and targetSdk 36. A clean install succeeded on a Samsung Galaxy A30s running Android 11 (API 30). USB disconnected during launch, so the on-device launch, GPS and reminder delivery still need verification.
- Windows x64 release built at `build/windows/x64/runner/Release/my_deen.exe`. Keep the DLLs and `data` directory alongside the executable.

The main implementations are in [PrayerController](lib/services/prayer_controller.dart), [PrayerService](lib/services/prayer_service.dart), [QuranApiService](lib/services/quran_api_service.dart), [QuranProgressService](lib/services/quran_progress_service.dart), [PrayerReminders](lib/services/prayer_reminders.dart), and the [Android reminder receiver](android/app/src/main/kotlin/com/example/my_deen/PrayerReminderReceiver.kt).

## Physical-device checks

- On Android 11, install an update over the earlier app with the same signing identity. Confirm saved prayers, bookmarks, and Quran progress survive.
- Grant and deny location, disable location services, then choose a manual city. Reopen offline and confirm the saved schedule still works.
- Change Asr method and a minute adjustment. Confirm Home and Prayer agree, and verify the Fajr rollover after Isha and midnight.
- Open a Surah online, save a bookmark, then reopen it in airplane mode. Check Arabic, translation status, and the saved position.
- Enable one Android reminder near its scheduled time. Test with the screen off, after reboot, and on Android 13 or newer with permission denied and granted.
- Resize the Windows app and check keyboard navigation, both themes, and the Android-only reminder explanation.
