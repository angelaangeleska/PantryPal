# `lib/core/services/notification_service.dart`

## Purpose

Singleton service that manages all local push notifications related to pantry
product expiry. It abstracts the `flutter_local_notifications` plugin,
handles timezone resolution, and exposes a single high-level method
(`scheduleExpiryNotifications`) used by the rest of the app.

---

## Responsibilities

- Initialize the `flutter_local_notifications` plugin on both Android and iOS.
- Request Android 13+ notification permission at startup.
- Detect the local timezone from the device UTC offset and configure
  `timezone` accordingly.
- Show immediate notifications for expired products and products expiring
  within 3 days.
- Schedule a repeating daily 9:00 AM reminder when there are items that
  need attention.
- Cancel stale notifications before rescheduling so only one set of
  notifications is ever active at a time.

---

## Imports / Dependencies

| Import | Role |
|--------|------|
| `package:flutter_local_notifications/flutter_local_notifications.dart` | Core notification plugin |
| `package:timezone/data/latest_all.dart` | Timezone database initialization |
| `package:timezone/timezone.dart` | `TZDateTime`, `tz.setLocalLocation` |
| `features/pantry/models/pantry_item.dart` | `PantryItem` (to read `isExpired`, `expiresSoon`) |

---

## Exports / Public API

### `NotificationService` (singleton)

Access via `NotificationService()` (factory returns the same instance).

| Method | Signature | Description |
|--------|-----------|-------------|
| `initialize` | `Future<void>` | Must be awaited in `main()` before `runApp`. Sets up timezones, configures the plugin, requests permissions. |
| `scheduleExpiryNotifications` | `Future<void> scheduleExpiryNotifications(List<PantryItem> items)` | Cancels existing notifications, then shows immediate alerts and schedules a daily reminder if needed. |
| `cancelAll` | `Future<void>` | Cancels every scheduled and shown notification. |

---

## Notification IDs

| Constant | ID | Triggered when |
|----------|----|---------------|
| `_idExpiringSoon` | 1 | Items with `expiresSoon == true && !isExpired` exist |
| `_idExpired` | 2 | Items with `isExpired == true` exist |
| `_idDailyReminder` | 3 | Either of the above conditions is true; fires daily at 9:00 AM |

---

## Timezone Detection

```dart
void _setLocalTimezone() {
  final offsetHours = DateTime.now().timeZoneOffset.inHours;
  // IANA Etc/GMT signs are inverted: Etc/GMT-2 = UTC+2
  final tzName = offsetHours == 0 ? 'UTC'
      : offsetHours > 0 ? 'Etc/GMT-$offsetHours'
      : 'Etc/GMT+${-offsetHours}';
  tz.setLocalLocation(tz.getLocation(tzName));
}
```

Falls back to UTC silently if the timezone name is unrecognised.

---

## Execution Flow

```
initialize()
  ├─ tz.initializeTimeZones()
  ├─ _setLocalTimezone()
  ├─ _plugin.initialize(AndroidInitializationSettings, DarwinInitializationSettings)
  └─ requestNotificationsPermission() [Android 13+]

scheduleExpiryNotifications(items)
  ├─ cancel(_idExpiringSoon), cancel(_idExpired), cancel(_idDailyReminder)
  ├─ expiringSoon = items.where(expiresSoon && !isExpired)
  ├─ expired = items.where(isExpired)
  ├─ if expiringSoon.isNotEmpty → show immediate notification id=1
  ├─ if expired.isNotEmpty → show immediate notification id=2
  └─ if any issues → _scheduleDailyReminder(soonCount, expiredCount)
                         └─ zonedSchedule at 09:00 local, matchDateTimeComponents: time
```

---

## Related Files

| File | Relationship |
|------|-------------|
| `main.dart` | Calls `initialize()` at startup |
| `features/pantry/providers/expiry_notification_provider.dart` | Calls `scheduleExpiryNotifications()` reactively |
| `features/pantry/models/pantry_item.dart` | Provides `isExpired` / `expiresSoon` properties |
