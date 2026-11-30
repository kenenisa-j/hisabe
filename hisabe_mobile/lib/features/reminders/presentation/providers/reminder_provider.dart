import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/reminder_repository.dart';
import '../../domain/models/reminder.dart';

final remindersProvider = FutureProvider.autoDispose<List<ReminderModel>>((ref) async {
  final repository = ref.watch(reminderRepositoryProvider);
  try {
    return await repository.getReminders();
  } catch (_) {
    return [];
  }
});

final upcomingRemindersProvider = FutureProvider.autoDispose<List<ReminderModel>>((ref) async {
  final repository = ref.watch(reminderRepositoryProvider);
  try {
    return await repository.getUpcomingReminders();
  } catch (_) {
    return [];
  }
});

class ReminderController extends StateNotifier<AsyncValue<void>> {
  final ReminderRepository _repository;
  final Ref _ref;

  ReminderController(this._repository, this._ref)
      : super(const AsyncValue.data(null));

  Future<ReminderModel?> createReminder({
    required String title,
    String? description,
    ReminderType type = ReminderType.custom,
    String? linkedEntityId,
    required DateTime scheduledAt,
    RepeatFrequency repeatFrequency = RepeatFrequency.none,
    String? timeOfDay,
    bool soundEnabled = true,
    bool vibrationEnabled = true,
  }) async {
    state = const AsyncValue.loading();
    try {
      final created = await _repository.createReminder(
        title: title,
        description: description,
        type: type,
        linkedEntityId: linkedEntityId,
        scheduledAt: scheduledAt,
        repeatFrequency: repeatFrequency,
        timeOfDay: timeOfDay,
        soundEnabled: soundEnabled,
        vibrationEnabled: vibrationEnabled,
      );
      state = const AsyncValue.data(null);
      _ref.invalidate(remindersProvider);
      _ref.invalidate(upcomingRemindersProvider);
      return created;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return null;
    }
  }

  Future<void> toggleEnabled(String id, bool isEnabled) async {
    await _repository.toggleReminderEnabled(id, isEnabled);
    _ref.invalidate(remindersProvider);
    _ref.invalidate(upcomingRemindersProvider);
  }

  Future<void> toggleCompleted(String id, bool isCompleted) async {
    await _repository.markReminderCompleted(id, isCompleted);
    _ref.invalidate(remindersProvider);
    _ref.invalidate(upcomingRemindersProvider);
  }

  Future<void> deleteReminder(String id) async {
    await _repository.deleteReminder(id);
    _ref.invalidate(remindersProvider);
    _ref.invalidate(upcomingRemindersProvider);
  }
}

final reminderControllerProvider =
    StateNotifierProvider<ReminderController, AsyncValue<void>>((ref) {
  final repository = ref.watch(reminderRepositoryProvider);
  return ReminderController(repository, ref);
});
