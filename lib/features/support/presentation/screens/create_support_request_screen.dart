import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/utils/display_formatters.dart';
import 'package:sevanest_worker_app/core/utils/phone_number_utils.dart';
import 'package:sevanest_worker_app/features/active_work/data/models/work_booking_model.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/state/work_booking_state.dart';
import 'package:sevanest_worker_app/features/support/data/repositories/support_repository_impl.dart';
import 'package:sevanest_worker_app/features/support/presentation/screens/support_ticket_detail_screen.dart';
import 'package:sevanest_worker_app/features/support/presentation/state/support_state.dart';

class CreateSupportRequestScreen extends ConsumerStatefulWidget {
  const CreateSupportRequestScreen({
    super.key,
    this.prefilledBookingRef,
    this.isSafetyConcern = false,
  });

  final String? prefilledBookingRef;
  final bool isSafetyConcern;

  @override
  ConsumerState<CreateSupportRequestScreen> createState() =>
      _CreateSupportRequestScreenState();
}

class _CreateSupportRequestScreenState
    extends ConsumerState<CreateSupportRequestScreen> {
  static const String _safetyCategoryId =
      '01a11ef1-53f3-716d-a2f9-86f9ec31c76b';

  late final TextEditingController _subjectController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _otherCategoryController;

  // Keep form fields & errors strictly local to each screen instance so
  // Safety & Concerns and Create Support Request never share or retain stale drafts.
  String? _selectedCategory;
  String? _selectedBookingId;
  String? _categoryError;
  String? _subjectError;
  String? _descriptionError;
  String? _bookingError;
  String? _submitError;
  bool _isSubmitting = false;

  static const List<Map<String, String>> _fallbackCategories = [
    {
      'id': '01a11ef1-5797-7741-ba6a-54b7e8b21270',
      'label': 'App Problem',
      'desc':
          'Help with phone OTP, clock-in errors, calendar sync, or app issues.',
    },
    {
      'id': '01a11ef1-4cd2-76ae-9298-2a7fab49474c',
      'label': 'Booking Issue',
      'desc':
          'Assists with household schedules, scope disputes, or location directions.',
    },
    {
      'id': '01a11ef1-5047-732f-88ba-fdbe9324d54a',
      'label': 'Payment Issue',
      'desc':
          'Directs your ticket to the dedicated payroll and earnings reconciliation desk.',
    },
    {
      'id': '01a11ef1-53f3-716d-a2f9-86f9ec31c76b',
      'label': 'Safety & Workplace Conduct',
      'desc':
          'Report issues regarding workplace behavior, respect, safety, or household conduct.',
    },
    {
      'id': '01a11ef1-5b0b-706d-b455-6cc62e8d8bde',
      'label': 'Other Assistance',
      'desc':
          'General questions regarding KYC, badges, or policy clarifications.',
    },
  ];

  @override
  void initState() {
    super.initState();
    _subjectController = TextEditingController(
      text: widget.isSafetyConcern ? 'Safety & Workplace Conduct: ' : '',
    );
    _descriptionController = TextEditingController();
    _otherCategoryController = TextEditingController();
    _selectedCategory = widget.isSafetyConcern
        ? _safetyCategoryId
        : _defaultCategoryId(ref.read(supportStateProvider));
    _selectedBookingId = _resolveInitialBookingId(
      widget.prefilledBookingRef,
      ref.read(workBookingStateProvider).bookings,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await ref.read(supportStateProvider.notifier).loadCategories();
      if (!mounted) return;
      if (ref.read(workBookingStateProvider).bookings.isEmpty) {
        await ref.read(workBookingStateProvider.notifier).loadBookings();
      }
      if (!mounted) return;
      setState(() {
        _selectedCategory ??= _defaultCategoryId(ref.read(supportStateProvider));
        if (_selectedBookingId == null && widget.prefilledBookingRef != null) {
          _selectedBookingId = _resolveInitialBookingId(
            widget.prefilledBookingRef,
            ref.read(workBookingStateProvider).bookings,
          );
        }
      });
    });
  }

  String _defaultCategoryId(SupportState state) {
    if (widget.isSafetyConcern) {
      return _safetyCategoryId;
    }
    if (state.categories.isNotEmpty) {
      return state.categories.first.id;
    }
    return _fallbackCategories.first['id']!;
  }

  String? _resolveInitialBookingId(
    String? rawRef,
    List<WorkBookingModel> bookings,
  ) {
    if (rawRef == null || rawRef.trim().isEmpty) return null;
    final resolved = DisplayFormatters.resolveBookingUuid<WorkBookingModel>(
      rawRef,
      bookings,
      (b) => b.id,
      (b) => b.referenceId,
    );
    if (resolved != null) return resolved;
    final trimmed = rawRef.trim();
    return DisplayFormatters.isValidUuid(trimmed) ? trimmed : null;
  }

  void _resetFormState() {
    _subjectController.text =
        widget.isSafetyConcern ? 'Safety & Workplace Conduct: ' : '';
    _descriptionController.clear();
    _otherCategoryController.clear();
    _selectedCategory = _defaultCategoryId(ref.read(supportStateProvider));
    _selectedBookingId = null;
    _categoryError = null;
    _subjectError = null;
    _descriptionError = null;
    _bookingError = null;
    _submitError = null;
  }

  Future<void> _handleRefresh() async {
    setState(_resetFormState);
    await ref.read(supportStateProvider.notifier).loadCategories();
    await ref.read(workBookingStateProvider.notifier).loadBookings();
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _descriptionController.dispose();
    _otherCategoryController.dispose();
    super.dispose();
  }

  bool _validateForm(List<WorkBookingModel> bookings) {
    String? catErr;
    String? subjErr;
    String? descErr;
    String? bookErr;

    if (_selectedCategory == null || _selectedCategory!.isEmpty) {
      catErr = 'Select an issue category.';
    }

    final subjTrim = _subjectController.text.trim();
    if (subjTrim.length > 120) {
      subjErr = 'Subject cannot exceed 120 characters.';
    }

    final descTrim = _descriptionController.text.trim();
    if (descTrim.isEmpty) {
      descErr = 'Please provide details for the request.';
    } else if (descTrim.length < 20) {
      descErr = 'Description must be at least 20 characters.';
    }

    if (_selectedBookingId != null && _selectedBookingId!.isNotEmpty) {
      final matched = bookings.any((b) => b.id == _selectedBookingId);
      if (!matched && !DisplayFormatters.isValidUuid(_selectedBookingId)) {
        bookErr = 'Selected booking does not have a valid booking ID.';
      }
    }

    setState(() {
      _categoryError = catErr;
      _subjectError = subjErr;
      _descriptionError = descErr;
      _bookingError = bookErr;
      _submitError = null;
    });

    return catErr == null &&
        subjErr == null &&
        descErr == null &&
        bookErr == null;
  }

  Future<void> _handleSubmit() async {
    final bookings = ref.read(workBookingStateProvider).bookings;
    if (!_validateForm(bookings)) {
      return;
    }

    // Resolve any non-UUID reference through loaded bookings so backend always receives UUID
    String? resolvedBookingId = _selectedBookingId;
    if (resolvedBookingId != null && resolvedBookingId.isNotEmpty) {
      final fromBookings = DisplayFormatters.resolveBookingUuid<WorkBookingModel>(
        resolvedBookingId,
        bookings,
        (b) => b.id,
        (b) => b.referenceId,
      );
      if (fromBookings != null) {
        resolvedBookingId = fromBookings;
      }
      if (!DisplayFormatters.isValidUuid(resolvedBookingId) &&
          bookings.every((b) => b.id != resolvedBookingId)) {
        setState(() {
          _bookingError = 'Selected booking could not be verified.';
        });
        return;
      }
    }

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    try {
      final repo = ref.read(supportRepositoryProvider);
      final subjTrim = _subjectController.text.trim();
      final ticket = await repo.createTicket(
        category: _selectedCategory!,
        subject: subjTrim.isNotEmpty ? subjTrim : null,
        description: _descriptionController.text.trim(),
        bookingReference: resolvedBookingId,
      );

      if (!mounted) return;

      try {
        ref.read(supportStateProvider.notifier).prependTicket(ticket);
      } catch (_) {}

      setState(() {
        _isSubmitting = false;
        _resetFormState();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Support ticket #${ticket.id} dispatched!'),
          backgroundColor: AppColors.primaryDark,
        ),
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => SupportTicketDetailScreen(ticketId: ticket.id),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = PhoneNumberUtils.sanitizeErrorMessage(e.toString());
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(supportStateProvider);

    final availableCats = state.categories.isNotEmpty
        ? state.categories
              .map(
                (c) => {
                  'id': c.id,
                  'label': c.name,
                  'desc':
                      c.description ?? 'Support category for worker queries',
                },
              )
              .toList()
        : _fallbackCategories;

    final selectedCatObj = availableCats.firstWhere(
      (c) => c['id'] == _selectedCategory,
      orElse: () => availableCats.first,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textNavy),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Row(
          children: [
            Image.asset(
              'assets/images/sevanest_icon.png',
              width: 26,
              height: 26,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.isSafetyConcern
                        ? 'Safety & Concerns'
                        : 'Create Support Request',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textNavy,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Text(
                    'Ticket dispatch for registered SevaNest workers',
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _handleRefresh,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              if (widget.isSafetyConcern) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFEF4444)),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.health_and_safety_rounded,
                        color: Color(0xFFDC2626),
                        size: 24,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Safety & Workplace Protection',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF991B1B),
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'If you are in immediate danger, contact local emergency authorities (112) immediately. Our safety team investigates priority safety and workplace conduct reports promptly.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF7F1D1D),
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Operational Guidance Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF4FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFDCE9FF)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.shield_outlined,
                      color: AppColors.primary,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Priority Worker Dispatch Desk',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textNavy,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Your ticket will be routed directly to the regional coordinator team. Average resolution SLA: under 4 business hours.',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade700,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Server Error Alert
              if (_submitError != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFDAD6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: Color(0xFF93000A),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _submitError!,
                          style: const TextStyle(
                            color: Color(0xFF93000A),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Issue Category Field
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'Issue Category',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textNavy,
                            ),
                          ),
                          TextSpan(
                            text: ' *',
                            style: TextStyle(color: AppColors.error),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'Routing Tag',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _categoryError != null
                        ? AppColors.error
                        : Colors.grey.shade300,
                  ),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: availableCats.any((c) => c['id'] == _selectedCategory)
                        ? _selectedCategory
                        : null,
                    isExpanded: true,
                    icon: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: AppColors.primary,
                    ),
                    items: availableCats.map((c) {
                      return DropdownMenuItem<String>(
                        value: c['id'],
                        child: Text(
                          c['label']!,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textNavy,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setState(() {
                        _selectedCategory = val;
                        _categoryError = (val == null || val.isEmpty)
                            ? 'Select an issue category.'
                            : null;
                      });
                    },
                  ),
                ),
              ),
              if (_categoryError != null) ...[
                const SizedBox(height: 4),
                Text(
                  _categoryError!,
                  style: const TextStyle(fontSize: 12, color: AppColors.error),
                ),
              ] else ...[
                const SizedBox(height: 4),
                Text(
                  selectedCatObj['desc']!,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],

              // BUG-41: Selecting 'Other' displays a custom text field to specify the issue
              if (selectedCatObj['label']?.toLowerCase().contains('other') == true ||
                  (_selectedCategory != null && _selectedCategory!.toLowerCase().contains('other'))) ...[
                const SizedBox(height: 14),
                const Row(
                  children: [
                    Text(
                      'Please specify your issue',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textNavy,
                      ),
                    ),
                    Text(' *', style: TextStyle(color: AppColors.error)),
                  ],
                ),
                const SizedBox(height: 6),
                TextField(
                  key: const Key('otherIssueCategoryField'),
                  controller: _otherCategoryController,
                  decoration: InputDecoration(
                    hintText: 'Enter specific details about your unlisted issue...',
                    hintStyle: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textMuted,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                    ),
                  ),
                  onChanged: (val) {
                    if (_subjectController.text.isEmpty ||
                        _subjectController.text.startsWith('Other:')) {
                      final updatedSubject = val.trim().isNotEmpty ? 'Other: ${val.trim()}' : '';
                      setState(() {
                        _subjectController.text = updatedSubject;
                        _subjectError = null;
                      });
                    }
                  },
                ),
              ],

              const SizedBox(height: 18),

              // Subject Field
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Subject (Optional)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textNavy,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${_subjectController.text.length} / 120',
                    style: TextStyle(
                      fontSize: 11,
                      color: _subjectController.text.length > 120
                          ? AppColors.error
                          : AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _subjectController,
                maxLength: 120,
                decoration: InputDecoration(
                  counterText: '',
                  hintText: 'e.g. Discrepancy in bi-weekly retainer credit',
                  hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: _subjectError != null
                          ? AppColors.error
                          : Colors.grey.shade300,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: _subjectError != null
                          ? AppColors.error
                          : AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                ),
                onChanged: (val) {
                  setState(() {
                    _subjectError = val.trim().length > 120
                        ? 'Subject cannot exceed 120 characters.'
                        : null;
                  });
                },
              ),
              if (_subjectError != null) ...[
                const SizedBox(height: 4),
                Text(
                  _subjectError!,
                  style: const TextStyle(fontSize: 12, color: AppColors.error),
                ),
              ],

              const SizedBox(height: 18),

              // Detailed Description Field
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'Detailed Description',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textNavy,
                            ),
                          ),
                          TextSpan(
                            text: ' *',
                            style: TextStyle(color: AppColors.error),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Min. 20 chars',
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _descriptionController,
                maxLines: 5,
                decoration: InputDecoration(
                  hintText:
                      'Provide exact shift timing, villa/flat number, and details to speed up resolution...',
                  hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.all(14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: _descriptionError != null
                          ? AppColors.error
                          : Colors.grey.shade300,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: _descriptionError != null
                          ? AppColors.error
                          : AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                ),
                onChanged: (val) {
                  final trimmed = val.trim();
                  setState(() {
                    if (trimmed.isEmpty) {
                      _descriptionError =
                          'Please provide details for the request.';
                    } else if (trimmed.length < 20) {
                      _descriptionError =
                          'Description must be at least 20 characters.';
                    } else {
                      _descriptionError = null;
                    }
                  });
                },
              ),
              if (_descriptionError != null) ...[
                const SizedBox(height: 4),
                Text(
                  _descriptionError!,
                  style: const TextStyle(fontSize: 12, color: AppColors.error),
                ),
              ],

              const SizedBox(height: 18),

              // Related Booking Reference (Optional)
              const Text(
                'Related Booking Reference (Optional)',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textNavy,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _bookingError != null
                        ? AppColors.error
                        : Colors.grey.shade300,
                  ),
                ),
                child: Builder(
                  builder: (context) {
                    final bookings =
                        ref.watch(workBookingStateProvider).bookings;
                    final items = <DropdownMenuItem<String?>>[
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('None'),
                      ),
                    ];
                    final seenIds = <String?>{null};
                    if (bookings.isNotEmpty) {
                      for (final b in bookings) {
                        if (b.id.isEmpty || seenIds.contains(b.id)) {
                          continue;
                        }
                        seenIds.add(b.id);
                        final code = DisplayFormatters.formatBookingReference(
                          b.id,
                          backendRef: b.referenceId,
                        );
                        final areaLabel =
                            b.area.isNotEmpty ? b.area : b.title;
                        items.add(
                          DropdownMenuItem<String?>(
                            value: b.id,
                            child: Text(
                              areaLabel.isNotEmpty ? '$code ($areaLabel)' : code,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        );
                      }
                    }
                    final selectedBookingId =
                        (bookings.isNotEmpty && seenIds.contains(_selectedBookingId))
                        ? _selectedBookingId
                        : null;
                    return DropdownButtonHideUnderline(
                      child: DropdownButton<String?>(
                        value: selectedBookingId,
                        isExpanded: true,
                        hint: const Text(
                          'None',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textMuted,
                          ),
                        ),
                        items: items,
                        onChanged: (val) {
                          setState(() {
                            _selectedBookingId = val;
                            _bookingError = null;
                          });
                        },
                      ),
                    );
                  },
                ),
              ),
              if (_bookingError != null) ...[
                const SizedBox(height: 4),
                Text(
                  _bookingError!,
                  style: const TextStyle(fontSize: 12, color: AppColors.error),
                ),
              ],

              const SizedBox(height: 32),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 1,
                  ),
                  onPressed: _isSubmitting ? null : _handleSubmit,
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Submit Request',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }
}
