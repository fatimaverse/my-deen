import 'package:flutter/material.dart';

import '../models/prayer_model.dart';
import '../services/device_prayer_location.dart';
import '../services/prayer_controller.dart';
import '../services/prayer_service.dart';

class PrayerSettingsDialog extends StatefulWidget {
  const PrayerSettingsDialog({super.key, required this.controller});

  final PrayerController controller;

  @override
  State<PrayerSettingsDialog> createState() => _PrayerSettingsDialogState();
}

class _PrayerSettingsDialogState extends State<PrayerSettingsDialog> {
  final _form = GlobalKey<FormState>();
  final _adjustments = <Prayer, int>{};
  late PrayerMethod _method;
  late bool _hanafi;
  late PrayerLocation? _location;
  late TextEditingController _latitude;
  late TextEditingController _longitude;
  late TextEditingController _zone;
  bool _custom = false;
  bool _locating = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final settings = widget.controller.settings;
    _method = settings.method;
    _hanafi = settings.hanafi;
    _location = settings.location;
    _custom = _location?.label == 'Manual coordinates';
    _adjustments.addAll(settings.adjustments);
    _latitude = TextEditingController(text: _location?.latitude.toString());
    _longitude = TextEditingController(text: _location?.longitude.toString());
    _zone = TextEditingController(text: _location?.zone);
  }

  @override
  void dispose() {
    _latitude.dispose();
    _longitude.dispose();
    _zone.dispose();
    super.dispose();
  }

  Future<void> _detect() async {
    setState(() {
      _locating = true;
      _error = null;
    });
    try {
      final location = await detectPrayerLocation();
      if (!mounted) return;
      setState(() {
        _location = location;
        _custom = false;
      });
    } on PrayerLocationException catch (exception) {
      if (mounted) setState(() => _error = exception.message);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final location = _custom
        ? PrayerLocation(
            'Manual coordinates',
            double.parse(_latitude.text.trim()),
            double.parse(_longitude.text.trim()),
            _zone.text.trim().isEmpty ? null : _zone.text.trim(),
          )
        : _location;
    if (location == null) {
      setState(() => _error = 'Choose a location to calculate prayer times.');
      return;
    }
    _form.currentState!.save();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.controller.saveSettings(
        PrayerSettings(
          location: location,
          method: _method,
          hanafi: _hanafi,
          adjustments: Map.unmodifiable(_adjustments),
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not save prayer settings. Try again.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _coordinateField(
    String label,
    TextEditingController controller,
    int limit,
  ) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(
        signed: true,
        decimal: true,
      ),
      decoration: InputDecoration(labelText: label),
      validator: (value) {
        final number = double.tryParse(value?.trim() ?? '');
        if (number == null ||
            !number.isFinite ||
            number.abs() > limit ||
            (limit == 90 && number.abs() == 90)) {
          return 'Enter a valid ${label.toLowerCase()}.';
        }
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = _locating || _saving;
    final selectedCity = PrayerLocation.cities
        .where((city) => city.label == _location?.label)
        .firstOrNull;
    return AlertDialog(
      title: const Text('Prayer settings'),
      scrollable: true,
      content: SizedBox(
        width: 360,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                key: ValueKey((selectedCity?.label, _custom, _location?.label)),
                initialValue: _custom ? 'custom' : selectedCity?.label,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Location'),
                hint: Text(_location?.label ?? 'Choose a city'),
                items: [
                  for (final city in PrayerLocation.cities)
                    DropdownMenuItem(
                      value: city.label,
                      child: Text(city.label),
                    ),
                  const DropdownMenuItem(
                    value: 'custom',
                    child: Text('Enter coordinates'),
                  ),
                ],
                onChanged: busy
                    ? null
                    : (value) {
                        setState(() {
                          _error = null;
                          _custom = value == 'custom';
                          if (!_custom) {
                            _location = PrayerLocation.cities.firstWhere(
                              (city) => city.label == value,
                            );
                          }
                        });
                      },
              ),
              if (_custom) ...[
                _coordinateField('Latitude', _latitude, 90),
                _coordinateField('Longitude', _longitude, 180),
                TextFormField(
                  controller: _zone,
                  decoration: const InputDecoration(
                    labelText: 'Time zone (optional)',
                    hintText: 'Asia/Karachi',
                    helperText: 'Leave blank to use the device time zone.',
                  ),
                  autocorrect: false,
                  validator: (value) {
                    final zone = value?.trim() ?? '';
                    return zone.isEmpty || PrayerLocation.validZone(zone)
                        ? null
                        : 'Enter an IANA time zone, such as Asia/Karachi.';
                  },
                ),
              ],
              TextButton.icon(
                onPressed: busy ? null : _detect,
                icon: const Icon(Icons.my_location_rounded),
                label: Text(
                  _locating ? 'Finding location…' : 'Use device location',
                ),
              ),
              if (!_custom && _location?.zone == null && _location != null)
                const Text('Uses the device time zone.'),
              DropdownButtonFormField<PrayerMethod>(
                initialValue: _method,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Calculation method',
                ),
                items: [
                  for (final method in PrayerMethod.values)
                    DropdownMenuItem(
                      value: method,
                      child: Text(
                        method.label,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: busy
                    ? null
                    : (value) => setState(() => _method = value!),
              ),
              DropdownButtonFormField<bool>(
                initialValue: _hanafi,
                decoration: const InputDecoration(labelText: 'Asr method'),
                items: const [
                  DropdownMenuItem(value: false, child: Text('Standard')),
                  DropdownMenuItem(value: true, child: Text('Hanafi')),
                ],
                onChanged: busy
                    ? null
                    : (value) => setState(() => _hanafi = value!),
              ),
              ExpansionTile(
                title: const Text('Minute adjustments'),
                maintainState: true,
                children: [
                  for (final prayer in Prayer.values)
                    TextFormField(
                      initialValue: (_adjustments[prayer] ?? 0).toString(),
                      decoration: InputDecoration(labelText: prayer.label),
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                      ),
                      validator: (value) {
                        final minutes = int.tryParse(value?.trim() ?? '');
                        return minutes == null || minutes.abs() > 60
                            ? 'Enter a whole number from −60 to 60.'
                            : null;
                      },
                      onSaved: (value) =>
                          _adjustments[prayer] = int.parse(value!.trim()),
                    ),
                ],
              ),
              const Text(
                'Calculated times can differ from your local mosque timetable.',
              ),
              if (_error case final String message)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    message,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: busy ? null : _save,
          child: Text(_saving ? 'Saving…' : 'Save'),
        ),
      ],
    );
  }
}
