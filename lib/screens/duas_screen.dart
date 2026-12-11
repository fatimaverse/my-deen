import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/quran_data.dart';
import '../widgets/glass_background.dart';
import '../widgets/glass_card.dart';
import 'surah_reader_screen.dart';

typedef _Dua = ({String title, String category, int surah, int ayah});

// Each reference opens the exact verse in the Uthmani Quran reader.
const _duas = <_Dua>[
  (
    title: 'Good in this life and the Hereafter',
    category: 'Daily',
    surah: 2,
    ayah: 201,
  ),
  (
    title: 'Forgiveness for parents and believers',
    category: 'Forgiveness',
    surah: 14,
    ayah: 41,
  ),
  (title: 'Increase in knowledge', category: 'Daily', surah: 20, ayah: 114),
  (title: 'Relief from adversity', category: 'Hardship', surah: 21, ayah: 83),
  (title: 'Blessings for family', category: 'Family', surah: 25, ayah: 74),
];

class DuasScreen extends StatefulWidget {
  const DuasScreen({super.key});

  @override
  State<DuasScreen> createState() => _DuasScreenState();
}

class _DuasScreenState extends State<DuasScreen> {
  static const _key = 'dua_favorites_v1';
  SharedPreferences? _prefs;
  Set<String> _favorites = {};
  String _query = '';
  String? _category;
  bool _onlyFavorites = false;
  bool _saving = false;

  String _reference(_Dua dua) => '${dua.surah}:${dua.ayah}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.get(_key);
      if (!mounted) return;
      setState(() {
        _prefs = prefs;
        _favorites = raw is List ? raw.whereType<String>().toSet() : {};
      });
    } catch (_) {
      _showError('Favorites could not be loaded.');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggle(String reference) async {
    final prefs = _prefs;
    if (prefs == null || _saving) return;
    setState(() => _saving = true);
    final next = {..._favorites};
    if (!next.remove(reference)) next.add(reference);
    try {
      if (!await prefs.setStringList(_key, next.toList())) {
        throw StateError('Could not save favorite.');
      }
      if (mounted) setState(() => _favorites = next);
    } catch (_) {
      _showError('Favorite could not be saved.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _duas.where((dua) {
      final reference = _reference(dua);
      return (_category == null || dua.category == _category) &&
          (!_onlyFavorites || _favorites.contains(reference)) &&
          '${dua.title} ${dua.category} $reference'.toLowerCase().contains(
            _query,
          );
    });
    return GlassBackground(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 108),
          children: [
            Text('Duas', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 6),
            const Text('Supplications from the Quran'),
            const SizedBox(height: 20),
            TextField(
              decoration: const InputDecoration(
                labelText: 'Search Duas',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (value) =>
                  setState(() => _query = value.trim().toLowerCase()),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                FilterChip(
                  label: const Text('Favorites'),
                  selected: _onlyFavorites,
                  onSelected: (value) => setState(() => _onlyFavorites = value),
                ),
                for (final category in _duas.map((dua) => dua.category).toSet())
                  ChoiceChip(
                    label: Text(category),
                    selected: _category == category,
                    onSelected: (value) =>
                        setState(() => _category = value ? category : null),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (filtered.isEmpty) const Text('No Duas match these filters.'),
            for (final dua in filtered)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  child: ListTile(
                    title: Text(dua.title),
                    subtitle: Text(
                      'Quran ${_reference(dua)} · ${dua.category}',
                    ),
                    onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => SurahReaderScreen(
                          surah: QuranData.surahs[dua.surah - 1],
                          initialAyahNumber: dua.ayah,
                          trackReading: false,
                        ),
                      ),
                    ),
                    trailing: IconButton(
                      tooltip: _favorites.contains(_reference(dua))
                          ? 'Remove favorite'
                          : 'Add favorite',
                      icon: Icon(
                        _favorites.contains(_reference(dua))
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                      ),
                      onPressed: _prefs == null || _saving
                          ? null
                          : () => _toggle(_reference(dua)),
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
