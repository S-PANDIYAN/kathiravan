import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('com.kathiravan.kathiravan/reminders');

bool get _supported =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

Future<bool> scheduleReminder(String id, String title, DateTime when) async {
  if (!_supported || !when.isAfter(DateTime.now())) return false;
  try {
    return await _channel.invokeMethod<bool>('scheduleReminder', {
          'id': id,
          'title': title,
          'time': when.millisecondsSinceEpoch,
        }) ??
        false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}

Future<void> cancelReminder(String id) async {
  if (_supported) await _channel.invokeMethod<void>('cancelReminder', id);
}

/// Await before ending the current session or switching accounts.
Future<void> clearReminders() async {
  if (_supported) await _channel.invokeMethod<void>('clearReminders');
}
