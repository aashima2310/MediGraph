import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/config.dart';
import 'models.dart';
import 'providers.dart';

final workspaceDataProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final text = await rootBundle.loadString('assets/mock/workspace.json');
  return jsonDecode(text) as Map<String, dynamic>;
});

class Reminder {
  const Reminder({
    required this.id,
    required this.profileId,
    required this.title,
    required this.date,
    required this.confirmed,
    this.description = '',
    this.completed = false,
    this.localOnly = false,
  });
  final String id;
  final String profileId;
  final String title;
  final DateTime date;
  final bool confirmed;
  final String description;
  final bool completed;
  final bool localOnly;
  factory Reminder.fromJson(Map<String, dynamic> json) => Reminder(
    id: json['id'] as String,
    profileId: json['profile_id'] as String,
    title: json['title'] as String,
    date: DateTime.parse((json['date'] ?? json['reminder_date']) as String),
    confirmed: json['confirmed'] as bool,
    description: json['description'] as String? ?? '',
    completed: json['completed'] as bool? ?? false,
  );
  Reminder copyWith({
    String? title,
    DateTime? date,
    String? description,
    bool? confirmed,
    bool? completed,
    bool? localOnly,
  }) => Reminder(
    id: id,
    profileId: profileId,
    title: title ?? this.title,
    date: date ?? this.date,
    confirmed: confirmed ?? this.confirmed,
    description: description ?? this.description,
    completed: completed ?? this.completed,
    localOnly: localOnly ?? this.localOnly,
  );
  Reminder confirm() => copyWith(confirmed: true);
}

class ReminderStore extends AsyncNotifier<List<Reminder>> {
  int _nextId = 0;
  @override
  Future<List<Reminder>> build() async {
    final database = ref.watch(databaseRepositoryProvider);
    if (database != null) {
      return [
        for (final row in await database.reminders()) Reminder.fromJson(row),
      ];
    }
    if (!AppConfig.useMock) return const [];
    // TODO(backend): Reminder list endpoint is not defined.
    final json = await ref.watch(workspaceDataProvider.future);
    return (json['reminders'] as List)
        .map((e) => Reminder.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> confirm(String id) async {
    final items = state.value;
    if (items == null) return;
    final database = ref.read(databaseRepositoryProvider);
    if (database != null) await database.confirmReminder(id);
    state = AsyncData([
      for (final r in items)
        if (r.id == id)
          r.confirm().copyWith(localOnly: database == null)
        else
          r,
    ]);
  }

  Future<void> saveFollowUp(
    String profileId,
    String title,
    DateTime date,
    String description, {
    String? id,
    bool confirmed = false,
  }) async {
    final items = state.value;
    if (items == null || title.trim().isEmpty) return;
    final database = ref.read(databaseRepositoryProvider);
    var savedId = id;
    if (database != null) {
      final row = await database.saveReminder({
        'id': ?id,
        'profile_id': profileId,
        'title': title.trim(),
        'description': description.trim(),
        'reminder_date': date.toIso8601String().split('T').first,
        'confirmed': confirmed,
        'completed': false,
      }, id: id);
      savedId = row['id'] as String;
    }
    if (!AppConfig.useMock && database == null) return;
    if (id == null) {
      state = AsyncData([
        ...items,
        Reminder(
          id: savedId ?? 'local-${_nextId++}',
          profileId: profileId,
          title: title.trim(),
          date: date,
          confirmed: confirmed,
          description: description.trim(),
          localOnly: database == null,
        ),
      ]);
    } else {
      state = AsyncData([
        for (final r in items)
          if (r.id == id && r.profileId == profileId)
            r.copyWith(
              title: title.trim(),
              date: date,
              description: description.trim(),
              confirmed: confirmed,
              completed: false,
              localOnly: database == null,
            )
          else
            r,
      ]);
    }
  }

  Future<void> toggleCompleted(String id) async {
    final items = state.value;
    if (items == null) return;
    final reminder = items.where((r) => r.id == id).firstOrNull;
    if (reminder == null || !reminder.confirmed) return;
    final database = ref.read(databaseRepositoryProvider);
    if (database != null) {
      await database.completeReminder(id, !reminder.completed);
    }
    state = AsyncData([
      for (final r in items)
        if (r.id == id && r.confirmed)
          r.copyWith(completed: !r.completed, localOnly: database == null)
        else
          r,
    ]);
  }
}

final reminderStoreProvider =
    AsyncNotifierProvider<ReminderStore, List<Reminder>>(ReminderStore.new);

class DetailsStore extends AsyncNotifier<Map<String, ProfileDetails>> {
  @override
  Future<Map<String, ProfileDetails>> build() async {
    final database = ref.watch(databaseRepositoryProvider);
    if (database != null) {
      final profiles = await database.profiles();
      return {
        for (final profile in profiles)
          profile.id: await database.profileDetails(profile.id),
      };
    }
    if (!AppConfig.useMock) return const {};
    // TODO(backend): Insurance and emergency card endpoints are not defined.
    final json = await ref.watch(workspaceDataProvider.future);
    final details = json['details'] as Map<String, dynamic>;
    return details.map(
      (id, value) =>
          MapEntry(id, ProfileDetails.fromJson(value as Map<String, dynamic>)),
    );
  }

  Future<void> save(String id, ProfileDetails details) async {
    final database = ref.read(databaseRepositoryProvider);
    if (database != null) {
      await database.saveProfileDetails(id, details);
    }
    state = AsyncData({...?state.value, id: details});
  }
}

final detailsStoreProvider =
    AsyncNotifierProvider<DetailsStore, Map<String, ProfileDetails>>(
      DetailsStore.new,
    );
