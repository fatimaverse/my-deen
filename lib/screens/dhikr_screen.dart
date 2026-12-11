import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/glass_background.dart';
import '../widgets/glass_card.dart';

class DhikrScreen extends StatefulWidget {
  const DhikrScreen({super.key});

  @override
  State<DhikrScreen> createState() => _DhikrScreenState();
}

class _DhikrScreenState extends State<DhikrScreen> {
  static const _countKey = 'dhikr_count_v1';
  static const _goalKey = 'dhikr_goal_v1';
  static const _goals = [33, 99, 100, 1000];

  SharedPreferences? _prefs;
  int _count = 0;
  int _goal = 33;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final count = prefs.get(_countKey);
      final goal = prefs.get(_goalKey);
      if (!mounted) return;
      setState(() {
        _prefs = prefs;
        _count = count is int ? count.clamp(0, 999999) : 0;
        _goal = _goals.contains(goal) ? goal as int : 33;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Dhikr progress could not be loaded.');
      }
    }
  }

  Future<void> _save(String key, int value) async {
    final prefs = _prefs;
    if (prefs == null || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (!await prefs.setInt(key, value)) {
        throw StateError('Could not save dhikr progress.');
      }
      if (!mounted) return;
      setState(() {
        if (key == _countKey) {
          _count = value;
        } else {
          _goal = value;
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Dhikr progress could not be saved.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _reset() async {
    final reset = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset this count?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (mounted && reset == true) await _save(_countKey, 0);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = _prefs != null && !_saving;
    return Scaffold(
      body: GlassBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: BackButton(onPressed: () => Navigator.of(context).pop()),
              ),
              Text('Dhikr', style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 16),
              GlassCard(
                padding: const EdgeInsets.all(24),
                borderRadius: BorderRadius.circular(28),
                child: Column(
                  children: [
                    Text(
                      '$_count',
                      style: Theme.of(context).textTheme.displayMedium,
                      semanticsLabel: 'Count $_count',
                    ),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: (_count / _goal).clamp(0.0, 1.0),
                      semanticsLabel: 'Goal progress',
                    ),
                    const SizedBox(height: 20),
                    DropdownButton<int>(
                      value: _goal,
                      onChanged: enabled
                          ? (value) => _save(_goalKey, value!)
                          : null,
                      items: [
                        for (final goal in _goals)
                          DropdownMenuItem(
                            value: goal,
                            child: Text('Goal $goal'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: enabled && _count < 999999
                          ? () => _save(_countKey, _count + 1)
                          : null,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Count'),
                    ),
                    TextButton(
                      onPressed: enabled && _count > 0 ? _reset : null,
                      child: const Text('Reset count'),
                    ),
                    if (_count >= _goal) const Text('Goal reached'),
                    if (_error case final String error) Text(error),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
