import 'package:flutter/material.dart';

import '../models/ayah_model.dart';
import '../models/surah_model.dart';
import '../services/quran_api_service.dart';
import '../services/quran_data.dart';
import '../services/quran_progress_service.dart';
import '../widgets/glass_background.dart';
import '../widgets/glass_card.dart';
import 'surah_reader_screen.dart';

class BookmarksScreen extends StatefulWidget {
  const BookmarksScreen({super.key});

  @override
  State<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends State<BookmarksScreen> {
  final QuranProgressService _progressService = QuranProgressService();

  final QuranApiService _quranService = QuranApiService();

  bool _isLoading = true;

  String? _errorMessage;

  List<_BookmarkItem> _bookmarks = [];

  @override
  void initState() {
    super.initState();
    _loadBookmarks();
  }

  Future<void> _loadBookmarks() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final bookmarkKeys = await _progressService.getBookmarks();

      if (bookmarkKeys.isEmpty) {
        if (!mounted) return;

        setState(() {
          _bookmarks = [];
          _isLoading = false;
        });

        return;
      }

      final parsedBookmarks = <MapEntry<int, int>>[];

      for (final key in bookmarkKeys) {
        final parts = key.split(':');

        if (parts.length != 2) {
          continue;
        }

        final surahNumber = int.tryParse(parts[0]);
        final ayahNumber = int.tryParse(parts[1]);

        if (surahNumber == null ||
            surahNumber < 1 ||
            surahNumber > QuranData.surahs.length ||
            ayahNumber == null ||
            ayahNumber < 1 ||
            ayahNumber > QuranData.surahs[surahNumber - 1].verses) {
          continue;
        }

        parsedBookmarks.add(MapEntry(surahNumber, ayahNumber));
      }

      final uniqueSurahNumbers = parsedBookmarks
          .map((entry) => entry.key)
          .toSet();

      final ayahsBySurah = <int, List<Ayah>>{};

      for (final surahNumber in uniqueSurahNumbers) {
        final ayahs = await _quranService.getSurahAyahs(surahNumber);

        ayahsBySurah[surahNumber] = ayahs;
      }

      final loadedBookmarks = <_BookmarkItem>[];

      for (final bookmark in parsedBookmarks) {
        final surahNumber = bookmark.key;
        final ayahNumber = bookmark.value;

        final surah = QuranData.surahs.firstWhere(
          (item) => item.number == surahNumber,
        );

        final ayahs = ayahsBySurah[surahNumber] ?? [];

        Ayah? matchingAyah;

        for (final ayah in ayahs) {
          if (ayah.number == ayahNumber) {
            matchingAyah = ayah;
            break;
          }
        }

        if (matchingAyah == null) {
          continue;
        }

        loadedBookmarks.add(_BookmarkItem(surah: surah, ayah: matchingAyah));
      }

      loadedBookmarks.sort((a, b) {
        final surahComparison = a.surah.number.compareTo(b.surah.number);

        if (surahComparison != 0) {
          return surahComparison;
        }

        return a.ayah.number.compareTo(b.ayah.number);
      });

      if (!mounted) return;

      setState(() {
        _bookmarks = loadedBookmarks;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'Unable to load bookmarks right now.';
      });
    }
  }

  Future<void> _removeBookmark(_BookmarkItem item) async {
    await _progressService.removeBookmark(
      surahNumber: item.surah.number,
      ayahNumber: item.ayah.number,
    );

    if (!mounted) return;

    setState(() {
      _bookmarks.removeWhere(
        (bookmark) =>
            bookmark.surah.number == item.surah.number &&
            bookmark.ayah.number == item.ayah.number,
      );
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Bookmark removed'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _clearAllBookmarks() async {
    if (_bookmarks.isEmpty) {
      return;
    }

    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF202020),
          title: const Text(
            'Clear all bookmarks?',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
          content: const Text(
            'This will remove all saved Quran bookmarks.',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: const Text(
                'Clear All',
                style: TextStyle(color: Colors.redAccent),
              ),
            ),
          ],
        );
      },
    );

    if (shouldClear != true) {
      return;
    }

    await _progressService.clearAllBookmarks();

    if (!mounted) return;

    setState(() {
      _bookmarks = [];
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('All bookmarks cleared'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openBookmark(_BookmarkItem item) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SurahReaderScreen(
          surah: item.surah,
          initialAyahNumber: item.ayah.number,
        ),
      ),
    );

    await _loadBookmarks();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: const Text(
          'Bookmarks',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
        actions: [
          if (_bookmarks.isNotEmpty)
            IconButton(
              tooltip: 'Clear all',
              icon: const Icon(Icons.delete_sweep_rounded, color: Colors.white),
              onPressed: _clearAllBookmarks,
            ),
        ],
      ),
      body: GlassBackground(child: SafeArea(child: _buildBody())),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return _buildErrorState();
    }

    if (_bookmarks.isEmpty) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      onRefresh: _loadBookmarks,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        itemCount: _bookmarks.length,
        itemBuilder: (context, index) {
          return _buildBookmarkCard(_bookmarks[index]);
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.10),
                border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
              ),
              child: const Icon(
                Icons.bookmark_border_rounded,
                size: 38,
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'No bookmarks yet',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'While reading the Quran, tap the bookmark icon on any Ayah to save it here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.65),
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 50,
              color: Colors.white70,
            ),
            const SizedBox(height: 16),
            const Text(
              'Something went wrong',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'Unable to load bookmarks.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.65)),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loadBookmarks,
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookmarkCard(_BookmarkItem item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GlassCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.10),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '${item.ayah.number}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.surah.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${item.surah.englishName} • Ayah ${item.ayah.number}',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.60),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Remove bookmark',
                  onPressed: () {
                    _removeBookmark(item);
                  },
                  icon: const Icon(Icons.bookmark_rounded, color: Colors.white),
                ),
              ],
            ),

            const SizedBox(height: 20),

            Text(
              item.ayah.arabic,
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 27,
                height: 1.9,
                fontWeight: FontWeight.w500,
              ),
            ),

            if (item.ayah.english.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                item.ayah.english,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.78),
                  fontSize: 14,
                  height: 1.6,
                ),
              ),
            ],

            if (item.ayah.urdu.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                item.ayah.urdu,
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontSize: 15,
                  height: 1.8,
                ),
              ),
            ],

            const SizedBox(height: 18),

            Divider(color: Colors.white.withValues(alpha: 0.10), height: 1),

            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  _openBookmark(item);
                },
                icon: const Icon(Icons.menu_book_rounded, size: 18),
                label: const Text('Open in Quran'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.20)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookmarkItem {
  final Surah surah;
  final Ayah ayah;

  const _BookmarkItem({required this.surah, required this.ayah});
}
