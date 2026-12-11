import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class LiveClock extends StatelessWidget {
  const LiveClock({super.key, required this.clock, this.convert, this.style});

  final ValueListenable<DateTime> clock;
  final DateTime Function(DateTime)? convert;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<DateTime>(
      valueListenable: clock,
      builder: (context, instant, child) {
        final now = convert?.call(instant) ?? instant.toLocal();
        final hour = now.hour % 12 == 0 ? 12 : now.hour % 12;
        final minute = now.minute.toString().padLeft(2, '0');
        final second = now.second.toString().padLeft(2, '0');
        final period = now.hour >= 12 ? 'PM' : 'AM';
        return Text('$hour:$minute:$second $period', style: style);
      },
    );
  }
}
