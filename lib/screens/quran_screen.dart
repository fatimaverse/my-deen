// ignore_for_file: unused_field

import 'package:flutter/material.dart';

import '../models/ayah_model.dart';
import '../models/surah_model.dart';
import '../services/quran_api_service.dart';
import '../services/quran_data.dart';
import '../services/quran_progress_service.dart';
import '../widgets/glass_background.dart';
import '../widgets/glass_card.dart';
import 'bookmarks_screen.dart';
import 'surah_reader_screen.dart';

class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  final QuranProgressService _progressService = QuranProgressService();

  final QuranApiService _quranService = QuranApiService();

  String searchQuery = '';

  Map<String, int>? _lastRead;

  bool _loadingLastRead = true;

  bool _loadingProgress = false;
  int _progressRequest = 0;

  bool _loadingBookmarks = true;

  double? _lastReadProgress;

  int? _totalSurahPages;

  int _bookmarkCount = 0;

  // ------------------------------------------------------------
  // FILTERED SURAHS
  // ------------------------------------------------------------

  List<Surah> get filteredSurahs {
    if (searchQuery.trim().isEmpty) {
      return QuranData.surahs;
    }

    final query = searchQuery.toLowerCase().trim();

    return QuranData.surahs.where((surah) {
      return surah.englishName.toLowerCase().contains(query) ||
          surah.meaning.toLowerCase().contains(query) ||
          surah.number.toString() == query;
    }).toList();
  }

  // ------------------------------------------------------------
  // LAST READ SURAH
  // ------------------------------------------------------------

  Surah? get _lastReadSurah {
    if (_lastRead == null) {
      return null;
    }

    final surahNumber = _lastRead!['surah'];

    if (surahNumber == null) {
      return null;
    }

    for (final surah in QuranData.surahs) {
      if (surah.number == surahNumber) {
        return surah;
      }
    }

    return null;
  }

  // ------------------------------------------------------------
  // LAST READ PAGE
  // ------------------------------------------------------------

  int? get _lastReadPage {
    return _lastRead?['page'];
  }

  // ------------------------------------------------------------
  // INIT
  // ------------------------------------------------------------

  @override
  void initState() {
    super.initState();

    QuranProgressService.lastReadChanges.addListener(_onReadingPositionChanged);
    _onReadingPositionChanged();
    _refreshBookmarkCount();
  }

  // ------------------------------------------------------------
  // REFRESH BOOKMARK COUNT
  // ------------------------------------------------------------

  Future<void> _refreshBookmarkCount() async {
    try {
      final count = await _progressService.getBookmarkCount();

      if (!mounted) {
        return;
      }

      setState(() {
        _bookmarkCount = count;
        _loadingBookmarks = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _bookmarkCount = 0;
        _loadingBookmarks = false;
      });
    }
  }

  // ------------------------------------------------------------
  // OPEN BOOKMARKS
  // ------------------------------------------------------------

  Future<void> _openBookmarks() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const BookmarksScreen()),
    );

    if (!mounted) {
      return;
    }

    await _refreshBookmarkCount();
  }

  // ------------------------------------------------------------
  // REFRESH READING PROGRESS
  // ------------------------------------------------------------

  @override
  void dispose() {
    QuranProgressService.lastReadChanges.removeListener(
      _onReadingPositionChanged,
    );
    super.dispose();
  }

  void _onReadingPositionChanged() {
    _refreshReadingProgress();
  }

  Future<void> _refreshReadingProgress() async {
    final request = ++_progressRequest;
    Map<String, int>? lastRead;
    try {
      lastRead = await _progressService.getLastRead();
    } catch (error) {
      debugPrint('Unable to load last reading position: ${error.runtimeType}');
    }

    if (!mounted || request != _progressRequest) {
      return;
    }

    setState(() {
      _lastRead = lastRead;
      _loadingLastRead = false;
      _loadingProgress = false;
      _lastReadProgress = null;
      _totalSurahPages = null;
    });

    final index = lastRead?['pageIndex'];
    final count = lastRead?['pageCount'];
    if (index != null && count != null) {
      setState(() {
        _loadingProgress = false;
        _lastReadProgress = (index + 1) / count;
        _totalSurahPages = count;
      });
    } else if (lastRead != null) {
      await _calculateLastReadProgress(request);
    }
  }

  // ------------------------------------------------------------
  // CALCULATE READING PROGRESS
  // ------------------------------------------------------------

  Future<void> _calculateLastReadProgress(int request) async {
    final surah = _lastReadSurah;
    final savedPage = _lastReadPage;

    if (surah == null || savedPage == null) {
      return;
    }

    if (mounted) {
      setState(() {
        _loadingProgress = true;
      });
    }

    try {
      final ayahs = await _quranService.getSurahAyahs(surah.number);

      if (!mounted || request != _progressRequest) {
        return;
      }

      final pages = _groupIntoPages(ayahs);

      if (pages.isEmpty) {
        setState(() {
          _loadingProgress = false;
          _lastReadProgress = null;
          _totalSurahPages = null;
        });

        return;
      }

      final currentPageIndex = pages.indexWhere((page) {
        return page.any((ayah) => ayah.pageNumber == savedPage);
      });

      if (currentPageIndex == -1) {
        setState(() {
          _loadingProgress = false;
          _lastReadProgress = null;
          _totalSurahPages = pages.length;
        });

        return;
      }

      final progress = (currentPageIndex + 1) / pages.length;

      setState(() {
        _loadingProgress = false;
        _lastReadProgress = progress.clamp(0.0, 1.0);
        _totalSurahPages = pages.length;
      });
    } catch (_) {
      if (!mounted || request != _progressRequest) {
        return;
      }

      setState(() {
        _loadingProgress = false;
        _lastReadProgress = null;
        _totalSurahPages = null;
      });
    }
  }

  // ------------------------------------------------------------
  // GROUP AYAHS BY PAGE
  // ------------------------------------------------------------

  List<List<Ayah>> _groupIntoPages(List<Ayah> ayahs) {
    if (ayahs.isEmpty) {
      return [];
    }

    final Map<int, List<Ayah>> grouped = {};

    for (final ayah in ayahs) {
      grouped.putIfAbsent(ayah.pageNumber, () => []);

      grouped[ayah.pageNumber]!.add(ayah);
    }

    final pages = grouped.values.toList();

    // Keep Quran pages in their actual order.
    pages.sort((a, b) => a.first.pageNumber.compareTo(b.first.pageNumber));

    return pages;
  }

  // ------------------------------------------------------------
  // OPEN SURAH
  // ------------------------------------------------------------

  Future<void> _openSurah(Surah surah) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => SurahReaderScreen(surah: surah)),
    );

    if (!mounted) {
      return;
    }

    await _refreshReadingProgress();
    await _refreshBookmarkCount();
  }

  // ------------------------------------------------------------
  // OPEN LAST READ
  // ------------------------------------------------------------

  Future<void> _openLastRead() async {
    final surah = _lastReadSurah;

    if (surah == null) {
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => SurahReaderScreen(surah: surah)),
    );

    if (!mounted) {
      return;
    }

    await _refreshReadingProgress();
    await _refreshBookmarkCount();
  }

  // ------------------------------------------------------------
  // BUILD
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final isDark = theme.brightness == Brightness.dark;

    final primary = theme.colorScheme.primary;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassBackground(
        child: SafeArea(
          child: ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 125),
            itemCount: filteredSurahs.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                // ------------------------------------------------
                // HEADER
                // ------------------------------------------------

                Text(
                  'QURAN',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2.2,
                    color: isDark ? Colors.white38 : Colors.black38,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Read & reflect.',
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1.8,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  'Take a moment with the words of Allah.',
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? Colors.white54 : Colors.black45,
                  ),
                ),

                const SizedBox(height: 24),

                // ------------------------------------------------
                // SEARCH
                // ------------------------------------------------
                GlassCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 3,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  opacity: isDark ? 0.055 : 0.34,
                  child: Row(
                    children: [
                      Icon(
                        Icons.search_rounded,
                        size: 20,
                        color: isDark ? Colors.white54 : Colors.black45,
                      ),

                      const SizedBox(width: 10),

                      Expanded(
                        child: TextField(
                          onChanged: (value) {
                            setState(() {
                              searchQuery = value;
                            });
                          },
                          decoration: InputDecoration(
                            hintText: 'Search Surah',
                            hintStyle: TextStyle(
                              fontSize: 13,
                              color: isDark ? Colors.white38 : Colors.black38,
                            ),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // ------------------------------------------------
                // BOOKMARKS CARD
                // ------------------------------------------------
                _buildBookmarksCard(isDark, primary),

                const SizedBox(height: 24),

                // ------------------------------------------------
                // CONTINUE READING
                // ------------------------------------------------
                _buildContinueReadingCard(isDark, primary),

                const SizedBox(height: 32),

                // ------------------------------------------------
                // SURAH SECTION
                // ------------------------------------------------
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Surahs',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.5,
                      ),
                    ),

                    Text(
                      '${filteredSurahs.length} shown',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: primary,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                    // ------------------------------------------------
                    // SURAH LIST
                    // ------------------------------------------------
                    if (filteredSurahs.isEmpty)
                  GlassCard(
                    padding: const EdgeInsets.all(24),
                    borderRadius: BorderRadius.circular(24),
                    opacity: isDark ? 0.045 : 0.30,
                    child: Center(
                      child: Column(
                        children: [
                          Icon(
                            Icons.search_off_rounded,
                            size: 32,
                            color: primary,
                          ),

                          const SizedBox(height: 10),

                          Text(
                            'No Surah found',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white70 : Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  ],
                );
              }

              final surah = filteredSurahs[index - 1];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _SurahTile(
                  surah: surah,
                  primary: primary,
                  isDark: isDark,
                  onTap: () => _openSurah(surah),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // BOOKMARKS CARD
  // ------------------------------------------------------------

  Widget _buildBookmarksCard(bool isDark, Color primary) {
    return GestureDetector(
      onTap: _openBookmarks,
      child: GlassCard(
        padding: const EdgeInsets.all(20),
        borderRadius: BorderRadius.circular(28),
        opacity: isDark ? 0.075 : 0.40,
        child: Row(
          children: [
            // Bookmark icon
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: primary.withValues(alpha: 0.12),
              ),
              child: Icon(Icons.bookmark_rounded, color: primary, size: 24),
            ),

            const SizedBox(width: 14),

            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'BOOKMARKS',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.8,
                      color: isDark ? Colors.white38 : Colors.black38,
                    ),
                  ),

                  const SizedBox(height: 5),

                  const Text(
                    'Saved verses',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),

                  const SizedBox(height: 3),

                  Text(
                    _loadingBookmarks
                        ? 'Loading bookmarks...'
                        : _bookmarkCount == 0
                        ? 'Save verses while reading'
                        : '$_bookmarkCount '
                              '${_bookmarkCount == 1 ? 'verse' : 'verses'} saved',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.white54 : Colors.black45,
                    ),
                  ),
                ],
              ),
            ),

            // Arrow
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: isDark ? 0.06 : 0.25),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: isDark ? Colors.white60 : Colors.black45,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // CONTINUE READING CARD
  // ------------------------------------------------------------

  Widget _buildContinueReadingCard(bool isDark, Color primary) {
    // ----------------------------------------------------------
    // LOADING LAST READ
    // ----------------------------------------------------------

    if (_loadingLastRead) {
      return GlassCard(
        padding: const EdgeInsets.all(24),
        borderRadius: BorderRadius.circular(32),
        opacity: isDark ? 0.075 : 0.40,
        child: const SizedBox(
          height: 105,
          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
      );
    }

    final surah = _lastReadSurah;
    final pageNumber = _lastReadPage;

    // ----------------------------------------------------------
    // NO READING HISTORY
    // ----------------------------------------------------------

    if (surah == null || pageNumber == null) {
      return GlassCard(
        padding: const EdgeInsets.all(24),
        borderRadius: BorderRadius.circular(32),
        opacity: isDark ? 0.075 : 0.40,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: primary.withValues(alpha: 0.12),
                  ),
                  child: Icon(Icons.menu_book_rounded, color: primary),
                ),

                const SizedBox(width: 13),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'START READING',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.8,
                          color: isDark ? Colors.white38 : Colors.black38,
                        ),
                      ),

                      const SizedBox(height: 4),

                      const Text(
                        'Begin your Quran journey',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            Text(
              'Open a Surah below to start reading.',
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.white54 : Colors.black45,
              ),
            ),
          ],
        ),
      );
    }

    // ----------------------------------------------------------
    // CALCULATING PROGRESS
    // ----------------------------------------------------------

    if (_loadingProgress) {
      return GlassCard(
        padding: const EdgeInsets.all(24),
        borderRadius: BorderRadius.circular(32),
        opacity: isDark ? 0.075 : 0.40,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: primary.withValues(alpha: 0.12),
                  ),
                  child: Icon(Icons.menu_book_rounded, color: primary),
                ),

                const SizedBox(width: 13),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CONTINUE READING',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.8,
                          color: isDark ? Colors.white38 : Colors.black38,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        surah.englishName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            const LinearProgressIndicator(minHeight: 5),

            const SizedBox(height: 12),

            Text(
              'Calculating reading progress...',
              style: TextStyle(
                fontSize: 11,
                color: isDark ? Colors.white54 : Colors.black45,
              ),
            ),
          ],
        ),
      );
    }

    // ----------------------------------------------------------
    // ACTUAL PROGRESS
    // ----------------------------------------------------------

    final progress = _lastReadProgress ?? 0.0;

    final percentage = (progress * 100).round();

    return GestureDetector(
      onTap: _openLastRead,
      child: GlassCard(
        padding: const EdgeInsets.all(24),
        borderRadius: BorderRadius.circular(32),
        opacity: isDark ? 0.075 : 0.40,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: primary.withValues(alpha: 0.12),
                  ),
                  child: Icon(Icons.menu_book_rounded, color: primary),
                ),

                const SizedBox(width: 13),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CONTINUE READING',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.8,
                          color: isDark ? Colors.white38 : Colors.black38,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        surah.englishName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

                Icon(Icons.arrow_forward_rounded, size: 20, color: primary),
              ],
            ),

            const SizedBox(height: 22),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Quran Page $pageNumber',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white54 : Colors.black45,
                  ),
                ),

                Text(
                  '$percentage%',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: primary,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                backgroundColor: isDark
                    ? Colors.white.withValues(alpha: 0.07)
                    : Colors.black.withValues(alpha: 0.05),
                valueColor: AlwaysStoppedAnimation<Color>(primary),
              ),
            ),

            const SizedBox(height: 14),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$percentage% through ${surah.englishName}',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.white54 : Colors.black45,
                  ),
                ),

                Text(
                  'Continue',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// SURAH TILE
// ─────────────────────────────────────────

class _SurahTile extends StatelessWidget {
  final Surah surah;
  final Color primary;
  final bool isDark;
  final VoidCallback onTap;

  const _SurahTile({
    required this.surah,
    required this.primary,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: GlassCard(
        padding: const EdgeInsets.all(15),
        borderRadius: BorderRadius.circular(22),
        opacity: isDark ? 0.045 : 0.30,
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: primary.withValues(alpha: 0.09),
              ),
              child: Center(
                child: Text(
                  '${surah.number}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: primary,
                  ),
                ),
              ),
            ),

            const SizedBox(width: 13),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    surah.englishName,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 3),

                  Text(
                    '${surah.meaning} • '
                    '${surah.verses} verses',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.white38 : Colors.black38,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            Text(
              surah.name,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w500,
                color: primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
