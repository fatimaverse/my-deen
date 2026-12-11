import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:my_deen/services/quran_api_service.dart';
import 'package:my_deen/services/quran_progress_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, Object> fixtureEdition(String identifier, {int count = 7}) => {
  'edition': {'identifier': identifier},
  'number': 1,
  'ayahs': [
    for (var index = 1; index <= count; index++)
      {'numberInSurah': index, 'page': 1, 'text': '$identifier fixture $index'},
  ],
};

http.Response fixtureResponse(Object data) => http.Response.bytes(
  utf8.encode(jsonEncode({'code': 200, 'data': data})),
  200,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('uses edition identifiers and caches only Uthmani text', () async {
    final service = QuranApiService(
      client: MockClient(
        (_) async => fixtureResponse([
          fixtureEdition('ur.jalandhry'),
          fixtureEdition('quran-uthmani'),
          fixtureEdition('en.sahih'),
        ]),
      ),
    );
    final online = await service.getSurahAyahs(1);
    expect(online.length, 7);
    expect(online.first.english, 'en.sahih fixture 1');
    expect(online.last.urdu, 'ur.jalandhry fixture 7');

    final offline = QuranApiService(
      client: MockClient((_) async {
        throw http.ClientException('offline');
      }),
    );
    final cached = await offline.getSurahAyahs(1);
    expect(
      cached.map((ayah) => ayah.arabic),
      online.map((ayah) => ayah.arabic),
    );
    expect(
      cached.every((ayah) => ayah.english.isEmpty && ayah.urdu.isEmpty),
      isTrue,
    );
  });

  test(
    'rejects malformed Quran responses instead of returning partial data',
    () async {
      final service = QuranApiService(
        client: MockClient((_) async => fixtureResponse({'unexpected': true})),
      );

      await expectLater(
        service.getSurahAyahs(1),
        throwsA(isA<FormatException>()),
      );
    },
  );

  test(
    'loads verified Quran content when the preferences channel is unavailable',
    () async {
      final service = QuranApiService(
        client: MockClient(
          (_) async => fixtureResponse([
            fixtureEdition('quran-uthmani'),
            fixtureEdition('en.sahih'),
            fixtureEdition('ur.jalandhry'),
          ]),
        ),
        preferencesLoader: () async =>
            throw StateError('SharedPreferences channel unavailable'),
      );

      final ayahs = await service.getSurahAyahs(1);
      expect(ayahs, hasLength(7));
      expect(ayahs.first.arabic, 'quran-uthmani fixture 1');
    },
  );

  test('rejects an incomplete translation without truncating Arabic or substituting editions', () async {
    final service = QuranApiService(
      client: MockClient(
        (_) async => fixtureResponse([
          fixtureEdition('quran-uthmani'),
          fixtureEdition('en.sahih', count: 6),
          fixtureEdition('en.pickthall'),
          fixtureEdition('ur.jalandhry'),
        ]),
      ),
    );
    final ayahs = await service.getSurahAyahs(1);
    expect(ayahs.length, 7);
    expect(ayahs.every((ayah) => ayah.english.isEmpty), isTrue);
    expect(ayahs.last.urdu, 'ur.jalandhry fixture 7');
  });

  test(
    'reads old progress and bookmarks and writes an atomic new position',
    () async {
      SharedPreferences.setMockInitialValues({
        'quran_last_surah': 2,
        'quran_last_page': 8,
        'quran_bookmarks': ['2:5'],
        'quran_font_size': 32.0,
      });
      final service = QuranProgressService();
      expect(await service.getLastRead(), {'surah': 2, 'page': 8});
      expect(await service.getBookmarks(), {'2:5'});
      expect(await service.getQuranFontSize(), 32);
      expect(
        await service.toggleBookmark(surahNumber: 1, ayahNumber: 1),
        isTrue,
      );
      await service.removeBookmark(surahNumber: 2, ayahNumber: 5);
      expect(await service.getBookmarks(), {'1:1'});
      await service.saveLastRead(
        surahNumber: 3,
        pageNumber: 50,
        pageIndex: 0,
        pageCount: 27,
      );
      expect(await service.getLastRead(), {
        'surah': 3,
        'page': 50,
        'pageIndex': 0,
        'pageCount': 27,
      });
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.get('quran_last_surah'), 2);
      expect(prefs.get('quran_last_page'), 8);
    },
  );

  test(
    'translation visibility persists and corrupt progress falls back',
    () async {
      SharedPreferences.setMockInitialValues({
        'quran_last_read_v2': '{bad',
        'quran_last_surah': 'bad',
      });
      final service = QuranProgressService();
      expect(await service.getLastRead(), isNull);
      await service.saveVisibility(arabic: false, english: true, urdu: false);
      expect(await QuranProgressService().getVisibility(), (
        arabic: false,
        english: true,
        urdu: false,
      ));
    },
  );
}
