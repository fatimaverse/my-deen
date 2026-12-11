import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/ayah_model.dart';
import 'quran_data.dart';

class QuranApiService {
  QuranApiService({
    this.client,
    Future<SharedPreferences> Function()? preferencesLoader,
  }) : _preferencesLoader = preferencesLoader ?? SharedPreferences.getInstance;

  static const _arabic = 'quran-uthmani';
  static const _english = 'en.sahih';
  static const _urdu = 'ur.jalandhry';
  static const _timeout = Duration(seconds: 8);

  final http.Client? client;
  final Future<SharedPreferences> Function() _preferencesLoader;

  Future<List<Ayah>> getSurahAyahs(int surahNumber) async {
    RangeError.checkValueInInterval(surahNumber, 1, QuranData.surahs.length);
    final count = QuranData.surahs[surahNumber - 1].verses;
    final cacheKey = 'quran_arabic_uthmani_v1_$surahNumber';
    final prefs = await _preferences();
    Map<String, dynamic>? arabic;
    List<dynamic>? english;
    List<dynamic>? urdu;

    try {
      final result = await _fetch(
        'surah/$surahNumber/editions/$_arabic,$_english,$_urdu',
      );
      if (result is! List<dynamic>) {
        throw const FormatException('Missing Quran editions.');
      }
      final editions = <String, Map<String, dynamic>>{
        for (final value in result.whereType<Map<String, dynamic>>())
          if (value['edition'] case {'identifier': final String identifier})
            identifier: value,
      };
      arabic = editions[_arabic];
      if (_validatedAyahs(arabic, surahNumber, count, withPages: true) ==
          null) {
        throw const FormatException('Invalid Uthmani edition.');
      }
      english = _validatedAyahs(editions[_english], surahNumber, count);
      urdu = _validatedAyahs(editions[_urdu], surahNumber, count);
    } on TimeoutException {
      arabic = _cached(prefs, cacheKey, surahNumber, count);
      if (arabic == null) rethrow;
    } on http.ClientException {
      arabic = _cached(prefs, cacheKey, surahNumber, count);
      if (arabic == null) rethrow;
    } on FormatException {
      arabic = _cached(prefs, cacheKey, surahNumber, count);
      if (arabic == null) {
        final result = await _fetch('surah/$surahNumber/$_arabic');
        if (result case final Map<String, dynamic> edition) {
          final info = edition['edition'];
          if (info is! Map<String, dynamic> || info['identifier'] != _arabic) {
            rethrow;
          }
          arabic = edition;
        }
      }
    }

    final verses = _validatedAyahs(arabic, surahNumber, count, withPages: true);
    if (verses == null) throw const FormatException('Invalid Uthmani edition.');
    if (prefs != null && _cached(prefs, cacheKey, surahNumber, count) == null) {
      try {
        await prefs.setString(
          cacheKey,
          jsonEncode({
            'source':
                'Tanzil Project (2007–2021), CC BY 3.0, https://tanzil.net',
            'number': surahNumber,
            'ayahs': [
              for (final verse in verses)
                {
                  'numberInSurah': verse['numberInSurah'],
                  'text': verse['text'],
                  'page': verse['page'],
                },
            ],
          }),
        );
      } catch (error) {
        debugPrint('Could not cache Uthmani text: ${error.runtimeType}');
      }
    }
    return [
      for (var i = 0; i < verses.length; i++)
        Ayah(
          number: i + 1,
          surahNumber: surahNumber,
          arabic: verses[i]['text'] as String,
          english: english?[i]['text'] as String? ?? '',
          urdu: urdu?[i]['text'] as String? ?? '',
          pageNumber: verses[i]['page'] as int,
        ),
    ];
  }

  Future<Object?> _fetch(String path) async {
    final uri = Uri.https('api.alquran.cloud', '/v1/$path');
    final response = await (client?.get(uri) ?? http.get(uri)).timeout(
      _timeout,
    );
    if (response.statusCode != 200) {
      throw FormatException('Quran API returned HTTP ${response.statusCode}.');
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data case {'code': 200, 'data': final Object value}) return value;
    throw const FormatException('Invalid Quran API response.');
  }

  Future<SharedPreferences?> _preferences() async {
    try {
      return await _preferencesLoader();
    } catch (error, stackTrace) {
      debugPrint('Quran cache unavailable: $error');
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
      return null;
    }
  }

  Map<String, dynamic>? _cached(
    SharedPreferences? prefs,
    String key,
    int surah,
    int count,
  ) {
    final saved = prefs?.get(key);
    if (saved is! String) return null;
    try {
      final decoded = jsonDecode(saved);
      if (decoded is Map<String, dynamic> &&
          _validatedAyahs(decoded, surah, count, withPages: true) != null) {
        return decoded;
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  List<dynamic>? _validatedAyahs(
    Map<String, dynamic>? edition,
    int surah,
    int count, {
    bool withPages = false,
  }) {
    if (edition == null || edition['number'] != surah) return null;
    final ayahs = edition['ayahs'];
    if (ayahs is! List<dynamic> || ayahs.length != count) return null;
    var lastPage = 1;
    for (var i = 0; i < ayahs.length; i++) {
      final verse = ayahs[i];
      if (verse is! Map<String, dynamic> || verse['numberInSurah'] != i + 1) {
        return null;
      }
      final text = verse['text'];
      if (text is! String || text.trim().isEmpty) return null;
      if (withPages) {
        final page = verse['page'];
        if (page is! int || page < lastPage || page > 604) return null;
        lastPage = page;
      }
    }
    return ayahs;
  }
}
