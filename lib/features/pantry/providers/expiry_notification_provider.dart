import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/notification_service.dart';
import '../../auth/providers/auth_provider.dart';
import 'pantry_provider.dart';

final expiryNotificationProvider = Provider<void>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return;

  ref.watch(pantryItemsProvider(user.uid)).whenData((items) {
    NotificationService().scheduleExpiryNotifications(items);
  });
});
