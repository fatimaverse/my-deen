import 'package:flutter/material.dart';

import '../screens/surah_reader_screen.dart';
import '../services/quran_data.dart';
import '../services/quran_progress_service.dart';
import 'progress_card.dart';

class HomeQuranCard extends StatefulWidget {
  const HomeQuranCard({super.key, this.onOpenQuran});

  final VoidCallback? onOpenQuran;

  @override
  State<HomeQuranCard> createState() => _HomeQuranCardState();
}

class _HomeQuranCardState extends State<HomeQuranCard> {
  final _progress = QuranProgressService();
  late Future<Map<String, int>?> _position;

  @override
  void initState() {
    super.initState();
    _position = _progress.getLastRead();
    QuranProgressService.lastReadChanges.addListener(_refresh);
  }

  void _refresh() => setState(() => _position = _progress.getLastRead());

  @override
  void dispose() {
    QuranProgressService.lastReadChanges.removeListener(_refresh);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, int>?>(
      future: _position,
      builder: (context, snapshot) {
        final saved = snapshot.data;
        final surahNumber = saved?['surah'];
        final page = saved?['page'];
        final index = saved?['pageIndex'];
        final count = saved?['pageCount'];
        final surah = surahNumber == null
            ? null
            : QuranData.surahs[surahNumber - 1];
        return ProgressCard(
          onTap: surah == null
              ? widget.onOpenQuran
              : () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => SurahReaderScreen(surah: surah),
                  ),
                ),
          icon: Icons.menu_book_rounded,
          title: 'Quran',
          value: page == null ? '—' : 'p. $page',
          subtitle: page == null ? 'Open Quran' : 'Continue reading',
          progress: index == null || count == null ? 0 : (index + 1) / count,
        );
      },
    );
  }
}
