import 'dart:async';

import 'package:flutter/material.dart';

import '../models/ayah_model.dart';
import '../models/surah_model.dart';
import '../services/quran_api_service.dart';
import '../services/quran_progress_service.dart';
import '../widgets/glass_background.dart';
import '../widgets/glass_card.dart';

class SurahReaderScreen extends StatefulWidget {
  final Surah surah;
  final bool trackReading;

  /// Optional Ayah number to open directly.
  ///
  /// This is used by the Bookmarks screen.
  ///
  /// Example:
  ///
  /// SurahReaderScreen(
  ///   surah: surah,
  ///   initialAyahNumber: 255,
  /// )
  final int? initialAyahNumber;

  const SurahReaderScreen({
    super.key,
    required this.surah,
    this.initialAyahNumber,
    this.trackReading = true,
  });

  @override
  State<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends State<SurahReaderScreen> {
  final QuranApiService _quranService = QuranApiService();

  final QuranProgressService _progressService = QuranProgressService();

  PageController _pageController = PageController();
  final _initialAyahKey = GlobalKey();

  List<List<Ayah>> _pages = [];

  Set<String> _bookmarks = {};

  int _currentPage = 0;

  bool _isLoading = true;

  String? _error;

  bool _showArabic = true;

  bool _showEnglish = true;

  bool _showUrdu = true;

  // ============================================================
  // QURAN FONT SIZE
  // ============================================================

  double _arabicFontSize = 28.0;

  static const double _smallFontSize = 24.0;
  static const double _mediumFontSize = 28.0;
  static const double _largeFontSize = 32.0;
  static const double _extraLargeFontSize = 36.0;

  @override
  void initState() {
    super.initState();
    _loadQuran();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // ============================================================
  // LOAD QURAN
  // ============================================================

  Future<void> _loadQuran() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      // Quran content and reader preferences are intentionally independent.
      // A temporary platform-storage failure must not stop an otherwise valid
      // Quran API response from being shown.
      final ayahs = await _quranService.getSurahAyahs(widget.surah.number);
      final readerState = await _loadReaderState();
      final bookmarks = readerState.bookmarks;
      final fontSize = readerState.fontSize;
      final saved = readerState.lastRead;
      final visibility = readerState.visibility;

      if (!mounted) return;

      final pages = _groupIntoPages(ayahs);
      final initialAyah = widget.initialAyahNumber;
      final savedPage = saved != null && saved['surah'] == widget.surah.number
          ? saved['page']
          : null;
      final pageIndex = pages.indexWhere(
        (page) => initialAyah == null
            ? page.first.pageNumber == savedPage
            : page.any((ayah) => ayah.number == initialAyah),
      );
      final index = pageIndex < 0 ? 0 : pageIndex;
      _pageController.dispose();
      _pageController = PageController(initialPage: index, keepPage: false);
      setState(() {
        _bookmarks = bookmarks;
        _pages = pages;
        _arabicFontSize = fontSize;
        _showArabic = visibility.arabic;
        _showEnglish = visibility.english;
        _showUrdu = visibility.urdu;
        _currentPage = index;
        _isLoading = false;
        _error = null;
      });
      if (initialAyah != null && pageIndex >= 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final target = _initialAyahKey.currentContext;
          if (mounted && target != null) Scrollable.ensureVisible(target);
        });
      }
      unawaited(_saveCurrentPosition());
    } catch (error, stackTrace) {
      debugPrint('Quran load failed: $error');
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _error = 'Unable to load the Quran right now.';
      });
    }
  }

  Future<
    ({
      Set<String> bookmarks,
      double fontSize,
      Map<String, int>? lastRead,
      ({bool arabic, bool english, bool urdu}) visibility,
    })
  >
  _loadReaderState() async {
    const defaults = (arabic: true, english: true, urdu: true);
    try {
      final results = await Future.wait([
        _progressService.getBookmarks(),
        _progressService.getQuranFontSize(),
        _progressService.getLastRead(),
        _progressService.getVisibility(),
      ]);
      return (
        bookmarks: results[0] as Set<String>,
        fontSize: results[1] as double,
        lastRead: results[2] as Map<String, int>?,
        visibility: results[3] as ({bool arabic, bool english, bool urdu}),
      );
    } catch (error, stackTrace) {
      debugPrint('Quran reader preferences unavailable: $error');
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
      return (
        bookmarks: <String>{},
        fontSize: _mediumFontSize,
        lastRead: null,
        visibility: defaults,
      );
    }
  }

  // ============================================================
  // GROUP AYAHS INTO QURAN PAGES
  // ============================================================

  List<List<Ayah>> _groupIntoPages(List<Ayah> ayahs) {
    if (ayahs.isEmpty) {
      return [];
    }

    final Map<int, List<Ayah>> grouped = {};

    for (final ayah in ayahs) {
      grouped.putIfAbsent(ayah.pageNumber, () => []);

      grouped[ayah.pageNumber]!.add(ayah);
    }

    final pageNumbers = grouped.keys.toList()..sort();

    return pageNumbers.map((pageNumber) => grouped[pageNumber]!).toList();
  }

  // ============================================================
  // SAVE CURRENT READING POSITION
  // ============================================================

  Future<void> _saveCurrentPosition() async {
    if (_pages.isEmpty || _currentPage < 0 || _currentPage >= _pages.length) {
      return;
    }

    final currentPage = _pages[_currentPage];

    if (currentPage.isEmpty) {
      return;
    }

    final quranPageNumber = currentPage.first.pageNumber;

    try {
      await _progressService.saveLastRead(
        surahNumber: widget.surah.number,
        pageNumber: quranPageNumber,
        pageIndex: _currentPage,
        pageCount: _pages.length,
      );
    } catch (_) {
      _showStorageError('Could not save your reading position.');
    }
  }

  // ============================================================
  // BOOKMARKS
  // ============================================================

  Future<void> _toggleBookmark(Ayah ayah) async {
    final isBookmarked = await _progressService.toggleBookmark(
      surahNumber: widget.surah.number,
      ayahNumber: ayah.number,
    );

    if (!mounted) return;

    final key = '${widget.surah.number}:${ayah.number}';

    setState(() {
      if (isBookmarked) {
        _bookmarks = {..._bookmarks, key};
      } else {
        _bookmarks = {..._bookmarks}..remove(key);
      }
    });
  }

  void _showStorageError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _saveVisibility() async {
    try {
      await _progressService.saveVisibility(
        arabic: _showArabic,
        english: _showEnglish,
        urdu: _showUrdu,
      );
    } catch (_) {
      _showStorageError('Could not save reader preferences.');
    }
  }

  bool _isBookmarked(Ayah ayah) {
    return _bookmarks.contains('${widget.surah.number}:${ayah.number}');
  }

  // ============================================================
  // FONT SIZE
  // ============================================================

  Future<void> _changeArabicFontSize(double fontSize) async {
    final safeFontSize = fontSize.clamp(24.0, 40.0).toDouble();

    if (!mounted) return;

    setState(() {
      _arabicFontSize = safeFontSize;
    });

    await _progressService.saveQuranFontSize(safeFontSize);
  }

  String _fontSizeLabel(double fontSize) {
    if (fontSize <= _smallFontSize) {
      return 'Small';
    }

    if (fontSize <= _mediumFontSize) {
      return 'Medium';
    }

    if (fontSize <= _largeFontSize) {
      return 'Large';
    }

    return 'Extra Large';
  }

  // ============================================================
  // PAGE NAVIGATION
  // ============================================================

  void _goToPreviousPage() {
    if (_currentPage <= 0) {
      return;
    }

    _pageController.previousPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  void _goToNextPage() {
    if (_currentPage >= _pages.length - 1) {
      return;
    }

    _pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  // ============================================================
  // PAGE LABEL
  // ============================================================

  String _pageLabel() {
    if (!widget.trackReading ||
        _pages.isEmpty ||
        _currentPage < 0 ||
        _currentPage >= _pages.length ||
        _pages[_currentPage].isEmpty) {
      return 'Page 0 of 0';
    }

    final quranPage = _pages[_currentPage].first.pageNumber;

    return 'Quran Page $quranPage • '
        '${_currentPage + 1} of ${_pages.length}';
  }

  // ============================================================
  // PROGRESS CALCULATION
  // ============================================================

  double _progress() {
    if (_pages.isEmpty) {
      return 0;
    }

    final progress = (_currentPage + 1) / _pages.length;

    return progress.clamp(0.0, 1.0);
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final isDark = theme.brightness == Brightness.dark;

    final primary = theme.colorScheme.primary;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(context, isDark, primary),
              if (!_isLoading && _error == null && _pages.isNotEmpty)
                _buildProgress(isDark, primary),
              const SizedBox(height: 12),
              Expanded(child: _buildBody(context, isDark, primary)),
              if (!_isLoading && _error == null && _pages.isNotEmpty)
                _buildBottomNavigation(isDark, primary),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _buildHeader(BuildContext context, bool isDark, Color primary) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
      child: Row(
        children: [
          _GlassIconButton(
            icon: Icons.arrow_back_rounded,
            isDark: isDark,
            onTap: () {
              Navigator.pop(context);
            },
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SURAH ${widget.surah.number}',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.8,
                    color: isDark ? Colors.white38 : Colors.black38,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  widget.surah.englishName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _GlassIconButton(
            icon: Icons.tune_rounded,
            isDark: isDark,
            iconColor: primary,
            onTap: () {
              _showReaderSettings(context, isDark, primary);
            },
          ),
        ],
      ),
    );
  }

  // ============================================================
  // PROGRESS BAR
  // ============================================================

  Widget _buildProgress(bool isDark, Color primary) {
    final progress = _progress();
    final percentage = (progress * 100).round();

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _pageLabel(),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white54 : Colors.black45,
                ),
              ),
              Text(
                '$percentage%',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: isDark
                  ? Colors.white.withValues(alpha: 0.07)
                  : Colors.black.withValues(alpha: 0.05),
              valueColor: AlwaysStoppedAnimation<Color>(primary),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BODY
  // ============================================================

  Widget _buildBody(BuildContext context, bool isDark, Color primary) {
    if (_isLoading) {
      return _buildLoading(isDark, primary);
    }

    if (_error != null) {
      return _buildError(context, isDark, primary);
    }

    if (_pages.isEmpty) {
      return _buildEmpty(isDark, primary);
    }

    return PageView.builder(
      controller: _pageController,
      itemCount: _pages.length,
      physics: const BouncingScrollPhysics(),
      onPageChanged: (index) async {
        if (!mounted) return;

        setState(() {
          _currentPage = index;
        });

        await _saveCurrentPosition();
      },
      itemBuilder: (context, index) {
        return _buildQuranPage(context, _pages[index], isDark, primary);
      },
    );
  }

  // ============================================================
  // QURAN PAGE
  // ============================================================

  Widget _buildQuranPage(
    BuildContext context,
    List<Ayah> pageAyahs,
    bool isDark,
    Color primary,
  ) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
      child: GlassCard(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
        borderRadius: BorderRadius.circular(32),
        opacity: isDark ? 0.075 : 0.40,
        child: Column(
          children: [
            _buildSurahHeading(isDark, primary),
            if ((_showEnglish && pageAyahs.first.english.isEmpty) ||
                (_showUrdu && pageAyahs.first.urdu.isEmpty))
              const Text(
                'Some translations are unavailable. Arabic text is available.',
              ),
            const SizedBox(height: 12),
            ...pageAyahs.asMap().entries.map((entry) {
              final index = entry.key;
              final ayah = entry.value;

              return _buildAyah(
                ayah,
                isDark,
                primary,
                isLast: index == pageAyahs.length - 1,
              );
            }),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // SURAH HEADING
  // ============================================================

  Widget _buildSurahHeading(bool isDark, Color primary) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          Text(
            widget.surah.name,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w500,
              color: primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.surah.englishName,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white70 : Colors.black54,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${widget.surah.meaning} • '
            '${widget.surah.verses} verses',
            style: TextStyle(
              fontSize: 10,
              color: isDark ? Colors.white38 : Colors.black38,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BISMILLAH
  // ============================================================

  Widget _buildAyah(
    Ayah ayah,
    bool isDark,
    Color primary, {
    required bool isLast,
  }) {
    final bookmarked = _isBookmarked(ayah);
    final showArabic =
        _showArabic ||
        !((_showEnglish && ayah.english.isNotEmpty) ||
            (_showUrdu && ayah.urdu.isNotEmpty));

    return Padding(
      key: ayah.number == widget.initialAyahNumber ? _initialAyahKey : null,
      padding: EdgeInsets.only(bottom: isLast ? 0 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: showArabic
                    ? Text(
                        ayah.arabic,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: _arabicFontSize,
                          height: 2.0,
                          fontWeight: FontWeight.w500,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () {
                  _toggleBookmark(ayah);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: bookmarked
                        ? primary.withValues(alpha: 0.16)
                        : (isDark
                              ? Colors.white.withValues(alpha: 0.05)
                              : Colors.black.withValues(alpha: 0.04)),
                  ),
                  child: Icon(
                    bookmarked
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    size: 17,
                    color: bookmarked
                        ? primary
                        : (isDark ? Colors.white38 : Colors.black38),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildAyahNumber(ayah.number, primary),
          if (_showEnglish && ayah.english.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              ayah.english,
              textAlign: TextAlign.left,
              style: TextStyle(
                fontSize: 14,
                height: 1.65,
                color: isDark ? Colors.white70 : Colors.black54,
              ),
            ),
          ],
          if (_showUrdu && ayah.urdu.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              ayah.urdu,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 16,
                height: 1.8,
                color: isDark ? Colors.white70 : Colors.black54,
              ),
            ),
          ],
          if (!isLast) ...[
            const SizedBox(height: 20),
            Container(
              height: 1,
              color: isDark
                  ? Colors.white.withValues(alpha: 0.07)
                  : Colors.black.withValues(alpha: 0.05),
            ),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // AYAH NUMBER
  // ============================================================

  Widget _buildAyahNumber(int number, Color primary) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: primary.withValues(alpha: 0.09),
        ),
        child: Text(
          '۝ $number',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: primary,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // BOTTOM NAVIGATION
  // ============================================================

  Widget _buildBottomNavigation(bool isDark, Color primary) {
    final canGoBack = _currentPage > 0;

    final canGoForward = _currentPage < _pages.length - 1;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
      child: Row(
        children: [
          Expanded(
            child: _ReaderNavigationButton(
              icon: Icons.arrow_back_rounded,
              label: 'Previous',
              enabled: canGoBack,
              isDark: isDark,
              onTap: _goToPreviousPage,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _ReaderNavigationButton(
              icon: Icons.arrow_forward_rounded,
              label: 'Next',
              enabled: canGoForward,
              isDark: isDark,
              primary: primary,
              filled: true,
              onTap: _goToNextPage,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // LOADING
  // ============================================================

  Widget _buildLoading(bool isDark, Color primary) {
    return Center(
      child: GlassCard(
        padding: const EdgeInsets.all(30),
        borderRadius: BorderRadius.circular(28),
        opacity: isDark ? 0.07 : 0.38,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 2, color: primary),
            ),
            const SizedBox(height: 18),
            Text(
              'Opening Quran',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Loading ${widget.surah.englishName}...',
              style: TextStyle(
                fontSize: 11,
                color: isDark
                    ? Colors.white.withValues(alpha: 0.45)
                    : Colors.black45,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // ERROR
  // ============================================================

  Widget _buildError(BuildContext context, bool isDark, Color primary) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: GlassCard(
          padding: const EdgeInsets.all(28),
          borderRadius: BorderRadius.circular(28),
          opacity: isDark ? 0.07 : 0.38,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_rounded, size: 34, color: primary),
              const SizedBox(height: 14),
              Text(
                'Couldn’t load this Surah',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Please check your internet connection '
                'and try again.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: isDark ? Colors.white54 : Colors.black45,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _retryLoading,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // RETRY
  // ============================================================

  void _retryLoading() {
    setState(() {
      _isLoading = true;
      _error = null;
      _pages = [];
      _currentPage = 0;
    });

    if (_pageController.hasClients) {
      _pageController.jumpToPage(0);
    }

    _loadQuran();
  }

  // ============================================================
  // EMPTY
  // ============================================================

  Widget _buildEmpty(bool isDark, Color primary) {
    return Center(
      child: GlassCard(
        padding: const EdgeInsets.all(28),
        borderRadius: BorderRadius.circular(28),
        opacity: isDark ? 0.07 : 0.38,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.menu_book_rounded, size: 34, color: primary),
            const SizedBox(height: 14),
            Text(
              'No Quran data available.',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // READER SETTINGS
  // ============================================================

  void _showReaderSettings(BuildContext context, bool isDark, Color primary) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return GlassCard(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(30),
              ),
              opacity: isDark ? 0.16 : 0.75,
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ------------------------------------------------
                    // HEADER
                    // ------------------------------------------------

                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Reader Settings',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    // ------------------------------------------------
                    // ARABIC FONT SIZE
                    // ------------------------------------------------
                    Text(
                      'Arabic text size',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      _fontSizeLabel(_arabicFontSize),
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.white54 : Colors.black45,
                      ),
                    ),

                    const SizedBox(height: 14),

                    // ------------------------------------------------
                    // FONT SIZE PRESETS
                    // ------------------------------------------------
                    Row(
                      children: [
                        Expanded(
                          child: _FontSizeOption(
                            label: 'A',
                            sizeLabel: 'Small',
                            fontSize: 15,
                            selected: _arabicFontSize == _smallFontSize,
                            isDark: isDark,
                            primary: primary,
                            onTap: () async {
                              await _changeArabicFontSize(_smallFontSize);

                              if (context.mounted) {
                                setSheetState(() {});
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _FontSizeOption(
                            label: 'A',
                            sizeLabel: 'Medium',
                            fontSize: 18,
                            selected: _arabicFontSize == _mediumFontSize,
                            isDark: isDark,
                            primary: primary,
                            onTap: () async {
                              await _changeArabicFontSize(_mediumFontSize);

                              if (context.mounted) {
                                setSheetState(() {});
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _FontSizeOption(
                            label: 'A',
                            sizeLabel: 'Large',
                            fontSize: 21,
                            selected: _arabicFontSize == _largeFontSize,
                            isDark: isDark,
                            primary: primary,
                            onTap: () async {
                              await _changeArabicFontSize(_largeFontSize);

                              if (context.mounted) {
                                setSheetState(() {});
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _FontSizeOption(
                            label: 'A',
                            sizeLabel: 'XL',
                            fontSize: 24,
                            selected: _arabicFontSize == _extraLargeFontSize,
                            isDark: isDark,
                            primary: primary,
                            onTap: () async {
                              await _changeArabicFontSize(_extraLargeFontSize);

                              if (context.mounted) {
                                setSheetState(() {});
                              }
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // ------------------------------------------------
                    // TRANSLATIONS
                    // ------------------------------------------------
                    Text(
                      'Translations',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),

                    const SizedBox(height: 4),

                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Arabic'),
                      value: _showArabic,
                      activeThumbColor: primary,
                      onChanged: !_showEnglish && !_showUrdu
                          ? null
                          : (value) {
                              setState(() => _showArabic = value);
                              setSheetState(() {});
                              unawaited(_saveVisibility());
                            },
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('English'),
                      subtitle: Text(
                        'Saheeh International',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.45)
                              : Colors.black45,
                        ),
                      ),
                      value: _showEnglish,
                      activeThumbColor: primary,
                      onChanged: (value) {
                        setState(() {
                          _showEnglish = value;
                          if (!_showEnglish && !_showUrdu) _showArabic = true;
                        });

                        setSheetState(() {});
                        unawaited(_saveVisibility());
                      },
                    ),

                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('اردو'),
                      subtitle: Text(
                        'فتح محمد جالندھری',
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.45)
                              : Colors.black45,
                        ),
                      ),
                      value: _showUrdu,
                      activeThumbColor: primary,
                      onChanged: (value) {
                        setState(() {
                          _showUrdu = value;
                          if (!_showEnglish && !_showUrdu) _showArabic = true;
                        });

                        setSheetState(() {});
                        unawaited(_saveVisibility());
                      },
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'Arabic Uthmani text by the Tanzil Project · tanzil.net\nAvailable offline for previously opened surahs. Translations load online.',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.white38 : Colors.black38,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// ============================================================================
// FONT SIZE OPTION
// ============================================================================

class _FontSizeOption extends StatelessWidget {
  final String label;
  final String sizeLabel;
  final double fontSize;
  final bool selected;
  final bool isDark;
  final Color primary;
  final VoidCallback onTap;

  const _FontSizeOption({
    required this.label,
    required this.sizeLabel,
    required this.fontSize,
    required this.selected,
    required this.isDark,
    required this.primary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 78,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: selected
              ? primary.withValues(alpha: 0.13)
              : (isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : Colors.black.withValues(alpha: 0.035)),
          border: Border.all(
            color: selected
                ? primary.withValues(alpha: 0.45)
                : (isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.06)),
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: fontSize,
                height: 1,
                fontWeight: FontWeight.w500,
                color: selected
                    ? primary
                    : (isDark ? Colors.white70 : Colors.black54),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              sizeLabel,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: selected
                    ? primary
                    : (isDark ? Colors.white38 : Colors.black38),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// GLASS ICON BUTTON
// ============================================================================

class _GlassIconButton extends StatelessWidget {
  final IconData icon;
  final bool isDark;
  final Color? iconColor;
  final VoidCallback onTap;

  const _GlassIconButton({
    required this.icon,
    required this.isDark,
    required this.onTap,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          color: isDark
              ? Colors.white.withValues(alpha: 0.07)
              : Colors.white.withValues(alpha: 0.50),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.11)
                : Colors.white.withValues(alpha: 0.75),
          ),
        ),
        child: Icon(
          icon,
          size: 20,
          color: iconColor ?? (isDark ? Colors.white70 : Colors.black54),
        ),
      ),
    );
  }
}

// ============================================================================
// READER NAVIGATION BUTTON
// ============================================================================

class _ReaderNavigationButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final bool isDark;
  final bool filled;
  final Color? primary;
  final VoidCallback onTap;

  const _ReaderNavigationButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.isDark,
    required this.onTap,
    this.filled = false,
    this.primary,
  });

  @override
  Widget build(BuildContext context) {
    final color = primary ?? Theme.of(context).colorScheme.primary;

    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: enabled ? 1 : 0.35,
        child: Container(
          height: 50,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: filled
                ? color.withValues(alpha: 0.88)
                : (isDark
                      ? Colors.white.withValues(alpha: 0.06)
                      : Colors.white.withValues(alpha: 0.48)),
            border: Border.all(
              color: filled
                  ? color.withValues(alpha: 0.30)
                  : (isDark
                        ? Colors.white.withValues(alpha: 0.10)
                        : Colors.white.withValues(alpha: 0.70)),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (label == 'Previous')
                Icon(
                  icon,
                  size: 18,
                  color: filled
                      ? Colors.white
                      : (isDark ? Colors.white70 : Colors.black54),
                ),
              if (label == 'Previous') const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: filled
                      ? Colors.white
                      : (isDark ? Colors.white70 : Colors.black54),
                ),
              ),
              if (label == 'Next') const SizedBox(width: 7),
              if (label == 'Next') Icon(icon, size: 18, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
