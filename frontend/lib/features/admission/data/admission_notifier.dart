import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swaransh_academy/Core/local_storage/web_session_storage.dart';

import '../domain/admission_form_record.dart';
import '../domain/admission_form_state.dart';
import 'admission_api_service.dart';
import '../../subjects/domain/subject.dart';

/// Holds in-progress form state across all three funnel screens.
class AdmissionFormNotifier extends Notifier<AdmissionFormState> {
  @override
  AdmissionFormState build() {
    final savedJsonStr = WebSessionStorage.getItem(
      'pending_admission_form_json',
    );
    if (savedJsonStr != null && savedJsonStr.isNotEmpty) {
      try {
        final Map<String, dynamic> map = jsonDecode(savedJsonStr);
        return AdmissionFormState.fromJson(map);
      } catch (e) {
        debugPrint("Failed to restore admission form draft: $e");
      }
    }
    return AdmissionFormState(draftId: _generateId());
  }

  static String _generateId() {
    final rand = Random.secure();
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(16, (_) => chars[rand.nextInt(chars.length)]).join();
  }

  void update(AdmissionFormState Function(AdmissionFormState) updater) {
    state = updater(state);
    _saveDraft();
  }

  void _saveDraft() {
    try {
      final jsonStr = jsonEncode(state.toJson());
      WebSessionStorage.setItem('pending_admission_form_json', jsonStr);
    } catch (_) {}
  }

  void prefill(String department, String subject, double? fees) {
    state = state.copyWith(
      department: department,
      subjects: [SubjectEnrollment(subjectName: subject, fee: fees ?? 0)],
      prefillDepartment: department,
      prefillSubject: subject,
    );
    _saveDraft();
  }

  void reset() {
    state = const AdmissionFormState();
    WebSessionStorage.removeItem('pending_admission_form_json');
  }

  /// POST /admissionForm using the current in-memory state.
  /// No parameters — the notifier owns the data, not the caller.
  Future<int> submit() async {
    state = state.copyWith(isSubmitting: true);
    try {
      final result = await ref
          .read(admissionApiServiceProvider)
          .postAdmissionForm(state.toJson());
      state = state.copyWith(isSubmitting: false, submittedFormId: result.id);
      WebSessionStorage.removeItem('pending_admission_form_json');
      return result.id;
    } catch (e) {
      state = state.copyWith(isSubmitting: false);
      rethrow;
    }
  }
}

final admissionFormProvider =
    NotifierProvider<AdmissionFormNotifier, AdmissionFormState>(
      AdmissionFormNotifier.new,
    );

// ---- Admin: submitted forms list ----

class AdmissionFormsListNotifier
    extends AsyncNotifier<List<AdmissionFormRecord>> {
  @override
  Future<List<AdmissionFormRecord>> build() async {
    return ref.read(admissionApiServiceProvider).getAllAdmissionForms();
  }

  Future<void> refreshList() async {
    state = AsyncValue.loading();
    final data = await ref
        .read(admissionApiServiceProvider)
        .getAllAdmissionForms();
    state = AsyncValue.data(data);
  }

  Future<void> approve(int formId) async {
    final current = state.valueOrNull ?? [];
    state = AsyncValue.data([
      for (final f in current)
        if (f.id == formId) f.copyWith(status: 'approved') else f,
    ]);
    try {
      await ref.read(admissionApiServiceProvider).approveForm(formId);
    } catch (_) {
      state = AsyncValue.data(current);
      rethrow;
    }
  }

  Future<void> decline(int formId) async {
    final current = state.valueOrNull ?? [];
    state = AsyncValue.data([
      for (final f in current)
        if (f.id == formId) f.copyWith(status: 'declined') else f,
    ]);
    try {
      await ref.read(admissionApiServiceProvider).declineForm(formId);
    } catch (_) {
      state = AsyncValue.data(current);
      rethrow;
    }
  }
}

final admissionFormsListProvider =
    AsyncNotifierProvider<
      AdmissionFormsListNotifier,
      List<AdmissionFormRecord>
    >(AdmissionFormsListNotifier.new);

// ---- Student: own submitted forms ----

class MyAdmissionFormsNotifier
    extends AsyncNotifier<List<AdmissionFormRecord>> {
  @override
  Future<List<AdmissionFormRecord>> build() async {
    return ref.read(admissionApiServiceProvider).getUserAdmissionForms();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = AsyncValue.data(
      await ref.read(admissionApiServiceProvider).getUserAdmissionForms(),
    );
  }
}

final myAdmissionFormsProvider =
    AsyncNotifierProvider<MyAdmissionFormsNotifier, List<AdmissionFormRecord>>(
      MyAdmissionFormsNotifier.new,
    );
