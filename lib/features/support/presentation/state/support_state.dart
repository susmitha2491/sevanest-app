import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/utils/phone_number_utils.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_category_model.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_ticket_model.dart';
import 'package:sevanest_worker_app/features/support/data/repositories/support_repository_impl.dart';

class SupportState {
  const SupportState({
    this.tickets = const [],
    this.categories = const [],
    this.selectedTab = 'All',
    this.isLoading = false,
    this.isSubmitting = false,
    this.errorMessage,
    this.successMessage,
    // Form Draft
    this.draftCategory,
    this.draftSubject = '',
    this.draftDescription = '',
    this.draftBookingReference,
    // Field Errors
    this.categoryError,
    this.subjectError,
    this.descriptionError,
  });

  final List<SupportTicketModel> tickets;
  final List<SupportCategoryModel> categories;
  final String selectedTab;
  final bool isLoading;
  final bool isSubmitting;
  final String? errorMessage;
  final String? successMessage;

  // Form Fields
  final String? draftCategory;
  final String draftSubject;
  final String draftDescription;
  final String? draftBookingReference;

  // Field Errors
  final String? categoryError;
  final String? subjectError;
  final String? descriptionError;

  bool get hasValidationErrors =>
      categoryError != null || subjectError != null || descriptionError != null;

  SupportState copyWith({
    List<SupportTicketModel>? tickets,
    List<SupportCategoryModel>? categories,
    String? selectedTab,
    bool? isLoading,
    bool? isSubmitting,
    String? errorMessage,
    String? successMessage,
    String? draftCategory,
    String? draftSubject,
    String? draftDescription,
    String? draftBookingReference,
    String? categoryError,
    String? subjectError,
    String? descriptionError,
    bool clearCategory = false,
    bool clearCategoryError = false,
    bool clearSubjectError = false,
    bool clearDescriptionError = false,
    bool clearErrors = false,
    bool resetDraft = false,
  }) {
    return SupportState(
      tickets: tickets ?? this.tickets,
      categories: categories ?? this.categories,
      selectedTab: selectedTab ?? this.selectedTab,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: errorMessage ?? (clearErrors ? null : this.errorMessage),
      successMessage:
          successMessage ?? (clearErrors ? null : this.successMessage),
      draftCategory: resetDraft
          ? (this.categories.isNotEmpty ? this.categories.first.id : null)
          : (clearCategory ? null : (draftCategory ?? this.draftCategory)),
      draftSubject: resetDraft ? '' : (draftSubject ?? this.draftSubject),
      draftDescription: resetDraft
          ? ''
          : (draftDescription ?? this.draftDescription),
      draftBookingReference: resetDraft
          ? null
          : (draftBookingReference ?? this.draftBookingReference),
      categoryError: clearCategoryError || clearErrors
          ? null
          : (categoryError ?? this.categoryError),
      subjectError: clearSubjectError || clearErrors
          ? null
          : (subjectError ?? this.subjectError),
      descriptionError: clearDescriptionError || clearErrors
          ? null
          : (descriptionError ?? this.descriptionError),
    );
  }
}

class SupportNotifier extends Notifier<SupportState> {
  @override
  SupportState build() {
    return const SupportState();
  }

  Future<void> loadCategories() async {
    final repo = ref.read(supportRepositoryProvider);
    try {
      final list = await repo.getCategories();
      String? defaultCat = state.draftCategory;
      if ((defaultCat == null || defaultCat.isEmpty) && list.isNotEmpty) {
        defaultCat = list.first.id;
      }
      state = state.copyWith(categories: list, draftCategory: defaultCat);
    } catch (_) {}
  }

  Future<void> loadTickets({String? tab}) async {
    final activeTab = tab ?? state.selectedTab;
    state = state.copyWith(
      isLoading: true,
      selectedTab: activeTab,
      clearErrors: true,
    );
    final repo = ref.read(supportRepositoryProvider);

    if (state.categories.isEmpty) {
      await loadCategories();
    }

    try {
      final list = await repo.getTickets(statusFilter: activeTab);
      state = state.copyWith(tickets: list, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to load tickets: ${e.toString()}',
      );
    }
  }

  void setFilterTab(String tab) {
    state = state.copyWith(selectedTab: tab);
    loadTickets(tab: tab);
  }

  void setCategory(String? category) {
    final catErr = (category == null || category.isEmpty)
        ? 'Select an issue category.'
        : null;
    state = state.copyWith(
      draftCategory: category,
      clearCategory: category == null || category.isEmpty,
      clearCategoryError: catErr == null,
      categoryError: catErr,
    );
  }

  void setSubject(String value) {
    String? error;
    final trimmed = value.trim();
    if (trimmed.length > 120) {
      error = 'Subject cannot exceed 120 characters.';
    }

    state = state.copyWith(
      draftSubject: value,
      clearSubjectError: error == null,
      subjectError: error,
    );
  }

  void setDescription(String value) {
    String? error;
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      error = 'Please provide details for the request.';
    } else if (trimmed.length < 20) {
      error = 'Description must be at least 20 characters.';
    }

    state = state.copyWith(
      draftDescription: value,
      clearDescriptionError: error == null,
      descriptionError: error,
    );
  }

  void setBookingReference(String? bookingRef) {
    state = state.copyWith(draftBookingReference: bookingRef);
  }

  bool validateAll() {
    String? catErr;
    String? subjErr;
    String? descErr;

    if (state.draftCategory == null || state.draftCategory!.isEmpty) {
      catErr = 'Select an issue category.';
    }

    final subjTrim = state.draftSubject.trim();
    if (subjTrim.length > 120) {
      subjErr = 'Subject cannot exceed 120 characters.';
    }

    final descTrim = state.draftDescription.trim();
    if (descTrim.isEmpty) {
      descErr = 'Please provide details for the request.';
    } else if (descTrim.length < 20) {
      descErr = 'Description must be at least 20 characters.';
    }

    state = state.copyWith(
      categoryError: catErr,
      subjectError: subjErr,
      descriptionError: descErr,
      clearCategoryError: catErr == null,
      clearSubjectError: subjErr == null,
      clearDescriptionError: descErr == null,
    );

    return catErr == null && subjErr == null && descErr == null;
  }

  Future<SupportTicketModel?> submitTicket() async {
    if (!validateAll()) {
      return null;
    }

    state = state.copyWith(isSubmitting: true, clearErrors: true);
    final repo = ref.read(supportRepositoryProvider);

    try {
      final subjTrim = state.draftSubject.trim();
      final ticket = await repo.createTicket(
        category: state.draftCategory!,
        subject: subjTrim.isNotEmpty ? subjTrim : null,
        description: state.draftDescription.trim(),
        bookingReference: state.draftBookingReference,
      );

      final updatedList = [ticket, ...state.tickets];
      state = state.copyWith(
        tickets: updatedList,
        isSubmitting: false,
        resetDraft: true,
        clearErrors: true,
        successMessage: 'Support ticket #${ticket.id} created successfully.',
      );
      return ticket;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: PhoneNumberUtils.sanitizeErrorMessage(e.toString()),
      );
      return null;
    }
  }

  void prependTicket(SupportTicketModel ticket) {
    final withoutDuplicate = state.tickets.where((t) => t.id != ticket.id);
    state = state.copyWith(
      tickets: [ticket, ...withoutDuplicate],
      clearErrors: true,
    );
  }

  void clearDraft() {
    state = state.copyWith(resetDraft: true, clearErrors: true);
  }

  void reset() {
    state = const SupportState();
  }
}

final supportStateProvider = NotifierProvider<SupportNotifier, SupportState>(
  SupportNotifier.new,
);
