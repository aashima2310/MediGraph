import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  });
  final String id;
  final String profileId;
  final String title;
  final DateTime date;
  final bool confirmed;
  final String description;
  factory Reminder.fromJson(Map<String, dynamic> json) => Reminder(
    id: json['id'] as String,
    profileId: json['profile_id'] as String,
    title: json['title'] as String,
    date: DateTime.parse(json['date'] as String),
    confirmed: json['confirmed'] as bool,
    description: json['description'] as String? ?? '',
  );
  Reminder confirm() => Reminder(
    id: id,
    profileId: profileId,
    title: title,
    date: date,
    confirmed: true,
    description: description,
  );
}

class ReminderStore extends AsyncNotifier<List<Reminder>> {
  @override
  Future<List<Reminder>> build() async {
    // TODO(backend): Reminder list endpoint is not defined.
    final json = await ref.watch(workspaceDataProvider.future);
    return (json['reminders'] as List)
        .map((e) => Reminder.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  void confirm(String id) {
    final items = state.value;
    if (items == null) return;
    // TODO(db): Persist reminder approvals.
    state = AsyncData([
      for (final r in items)
        if (r.id == id) r.confirm() else r,
    ]);
  }
}

final reminderStoreProvider =
    AsyncNotifierProvider<ReminderStore, List<Reminder>>(ReminderStore.new);

class ProfileDetails {
  const ProfileDetails({
    this.insuranceProvider = '',
    this.insuranceId = '',
    this.emergencyContact = '',
    this.emergencyPhone = '',
    this.notes = '',
  });
  final String insuranceProvider;
  final String insuranceId;
  final String emergencyContact;
  final String emergencyPhone;
  final String notes;
  factory ProfileDetails.fromJson(Map<String, dynamic> json) => ProfileDetails(
    insuranceProvider: json['insurance_provider'] as String? ?? '',
    insuranceId: json['insurance_id'] as String? ?? '',
    emergencyContact: json['emergency_contact'] as String? ?? '',
    emergencyPhone: json['emergency_phone'] as String? ?? '',
    notes: json['notes'] as String? ?? '',
  );
}

class DetailsStore extends AsyncNotifier<Map<String, ProfileDetails>> {
  @override
  Future<Map<String, ProfileDetails>> build() async {
    // TODO(backend): Insurance and emergency card endpoints are not defined.
    final json = await ref.watch(workspaceDataProvider.future);
    final details = json['details'] as Map<String, dynamic>;
    return details.map(
      (id, value) =>
          MapEntry(id, ProfileDetails.fromJson(value as Map<String, dynamic>)),
    );
  }

  void save(String id, ProfileDetails details) {
    // TODO(db): Persist insurance and emergency card details for the profile.
    state = AsyncData({...?state.value, id: details});
  }
}

final detailsStoreProvider =
    AsyncNotifierProvider<DetailsStore, Map<String, ProfileDetails>>(
      DetailsStore.new,
    );
