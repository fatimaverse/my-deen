import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class QuranProgressService {
  static const _lastSurahKey = 'quran_last_surah';
  static const _lastPageKey = 'quran_last_page';
  static const _lastReadKey = 'quran_last_read_v2';
  static const _bookmarksKey = 'quran_bookmarks';
  static const _fontSizeKey = 'quran_font_size';
  static const _arabicKey = 'quran_show_arabic';
  static const _englishKey = 'quran_show_english';
  static const _urduKey = 'quran_show_urdu';

  static final lastReadChanges = ValueNotifier<int>(0);

  Future<void> saveLastRead({
    required int surahNumber,
    required int pageNumber,
    int? pageIndex,
    int? pageCount,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final value = jsonEncode({
      'surah': surahNumber,
      'page': pageNumber,
      'pageIndex': ?pageIndex,
      'pageCount': ?pageCount,
    });
    if (prefs.get(_lastReadKey) == value) return;
    if (!await prefs.setString(_lastReadKey, value)) {
      await prefs.reload();
      throw StateError('Reading position could not be saved.');
    }
    lastReadChanges.value++;
  }

  Future<Map<String, int>?> getLastRead() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.get(_lastReadKey);
    if (saved is String) {
      try {
        if (jsonDecode(saved)
            case {'surah': final int surah, 'page': final int page} &&
                final Map<String, dynamic> data
            when _validPosition(surah, page)) {
          final index = data['pageIndex'];
          final count = data['pageCount'];
          return {
            'surah': surah,
            'page': page,
            if (index is int &&
                count is int &&
                index >= 0 &&
                index < count &&
                count <= 604) ...{
              'pageIndex': index,
              'pageCount': count,
            },
          };
        }
      } on FormatException {
        // Try the original keys when the newer record is unreadable.
      }
    }
    final surah = prefs.get(_lastSurahKey);
    final page = prefs.get(_lastPageKey);
    if (surah is int && page is int && _validPosition(surah, page)) {
      return {'surah': surah, 'page': page};
    }
    return null;
  }

  bool _validPosition(int surah, int page) =>
      surah >= 1 && surah <= 114 && page >= 1 && page <= 604;

  Set<String> _readBookmarks(SharedPreferences prefs) {
    final stored = prefs.get(_bookmarksKey);
    return stored is List ? stored.whereType<String>().toSet() : <String>{};
  }

  Future<Set<String>> getBookmarks() async =>
      _readBookmarks(await SharedPreferences.getInstance());

  Future<bool> toggleBookmark({
    required int surahNumber,
    required int ayahNumber,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final bookmarks = _readBookmarks(prefs);
    final key = '$surahNumber:$ayahNumber';
    final added = !bookmarks.remove(key);
    if (added) bookmarks.add(key);
    await _saveBookmarks(prefs, bookmarks);
    return added;
  }

  Future<void> _saveBookmarks(
    SharedPreferences prefs,
    Set<String> bookmarks,
  ) async {
    if (!await prefs.setStringList(_bookmarksKey, bookmarks.toList())) {
      await prefs.reload();
      throw StateError('Bookmark changes could not be saved.');
    }
  }

  Future<bool> isBookmarked({
    required int surahNumber,
    required int ayahNumber,
  }) async => (await getBookmarks()).contains('$surahNumber:$ayahNumber');

  Future<void> removeBookmark({
    required int surahNumber,
    required int ayahNumber,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final bookmarks = _readBookmarks(prefs);
    if (bookmarks.remove('$surahNumber:$ayahNumber')) {
      await _saveBookmarks(prefs, bookmarks);
    }
  }

  Future<void> clearAllBookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.remove(_bookmarksKey)) {
      await prefs.reload();
      throw StateError('Bookmarks could not be cleared.');
    }
  }

  Future<int> getBookmarkCount() async => (await getBookmarks()).length;

  Future<double> getQuranFontSize() async {
    final prefs = await SharedPreferences.getInstance();
    final fontSize = prefs.get(_fontSizeKey);
    return fontSize is num && fontSize.isFinite
        ? fontSize.clamp(24.0, 40.0).toDouble()
        : 28.0;
  }

  Future<void> saveQuranFontSize(double fontSize) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_fontSizeKey, fontSize.clamp(24.0, 40.0).toDouble());
  }

  Future<void> resetQuranFontSize() => saveQuranFontSize(28);

  Future<({bool arabic, bool english, bool urdu})> getVisibility() async {
    final prefs = await SharedPreferences.getInstance();
    final english = prefs.get(_englishKey) != false;
    final urdu = prefs.get(_urduKey) != false;
    return (
      arabic: prefs.get(_arabicKey) != false || (!english && !urdu),
      english: english,
      urdu: urdu,
    );
  }

  Future<void> saveVisibility({
    required bool arabic,
    required bool english,
    required bool urdu,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.setBool(_arabicKey, arabic),
      prefs.setBool(_englishKey, english),
      prefs.setBool(_urduKey, urdu),
    ]);
  }
}
