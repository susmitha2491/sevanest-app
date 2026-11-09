import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/theme/app_theme.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/shared/widgets/sn_ui.dart';

/// Worker onboarding step 5: home address and emergency contact.
/// Ported from `SevaNest-Worker-App/src/screens/AddressScreen.tsx`.
class AddressScreen extends ConsumerStatefulWidget {
  const AddressScreen({super.key});

  @override
  ConsumerState<AddressScreen> createState() => _AddressScreenState();
}

class _AddressScreenState extends ConsumerState<AddressScreen> {
  static const _relations = <String>[
    'Spouse',
    'Parent',
    'Sibling',
    'Friend',
    'Other',
  ];

  final _searchController = TextEditingController();
  final _lineController = TextEditingController();
  final _areaController = TextEditingController();
  final _cityController = TextEditingController();
  final _pincodeController = TextEditingController();
  final _emergencyNameController = TextEditingController();
  final _emergencyPhoneController = TextEditingController();

  final _lineKey = GlobalKey();
  final _areaKey = GlobalKey();
  final _cityKey = GlobalKey();
  final _pincodeKey = GlobalKey();
  final _emergencyNameKey = GlobalKey();
  final _emergencyPhoneKey = GlobalKey();
  final _relationKey = GlobalKey();

  String? _lineError;
  String? _areaError;
  String? _cityError;
  String? _pincodeError;
  String? _emergencyNameError;
  String? _emergencyPhoneError;
  String? _relationError;

  String _relation = '';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final state = ref.read(onboardingStateProvider);
    final draft = state.draftData;
    final address = draft['address'];
    if (address is Map) {
      _lineController.text = (address['line'] ?? '').toString();
      _areaController.text = (address['area'] ?? '').toString();
      _cityController.text = (address['city'] ?? '').toString();
      _pincodeController.text = (address['pincode'] ?? '').toString();
    } else {
      final saved = state.profile?.address;
      if (saved != null) {
        _lineController.text = saved.line;
        _areaController.text = saved.area;
        _cityController.text = saved.city;
        _pincodeController.text = saved.pincode;
      }
    }
    final emergency = draft['emergencyContact'];
    if (emergency is Map) {
      _emergencyNameController.text = (emergency['name'] ?? '').toString();
      _emergencyPhoneController.text = (emergency['mobile'] ?? '').toString();
    }
    _relation = (draft['emergencyRelation'] ?? '').toString();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _lineController.dispose();
    _areaController.dispose();
    _cityController.dispose();
    _pincodeController.dispose();
    _emergencyNameController.dispose();
    _emergencyPhoneController.dispose();
    super.dispose();
  }

  bool _validateAll() {
    final line = _lineController.text.trim();
    if (line.isEmpty) {
      _lineError = 'Please enter flat, house no. and landmark';
    } else if (line.length < 3) {
      _lineError = 'Address line must be at least 3 characters';
    } else {
      _lineError = null;
    }

    final area = _areaController.text.trim();
    if (area.isEmpty) {
      _areaError = 'Please enter your area or locality';
    } else if (area.length < 2) {
      _areaError = 'Area must be at least 2 characters';
    } else {
      _areaError = null;
    }

    final city = _cityController.text.trim();
    if (city.isEmpty) {
      _cityError = 'Please enter your city';
    } else {
      _cityError = null;
    }

    final pincode = _pincodeController.text.trim();
    if (pincode.isEmpty) {
      _pincodeError = 'Please enter a 6-digit pincode';
    } else if (!RegExp(r'^\d{6}$').hasMatch(pincode)) {
      _pincodeError = 'Pincode must be exactly 6 digits';
    } else {
      _pincodeError = null;
    }

    final emName = _emergencyNameController.text.trim();
    if (emName.isEmpty) {
      _emergencyNameError = 'Please enter an emergency contact name';
    } else if (RegExp(r'\d').hasMatch(emName)) {
      _emergencyNameError = 'Emergency contact name cannot contain numbers';
    } else if (!RegExp(r"^[a-zA-Z\s\.\'\-]+$").hasMatch(emName)) {
      _emergencyNameError = 'Name can only contain letters, spaces, and standard punctuation';
    } else if (emName.length < 2) {
      _emergencyNameError = 'Name must be at least 2 characters';
    } else {
      _emergencyNameError = null;
    }

    final rawEmPhone = _emergencyPhoneController.text.trim();
    final emPhone = rawEmPhone.replaceAll(RegExp(r'\D'), '');
    if (rawEmPhone.isEmpty) {
      _emergencyPhoneError = 'Please enter emergency contact mobile number';
    } else if (rawEmPhone.length != 10 || emPhone.length != 10) {
      _emergencyPhoneError = 'Emergency contact number must be exactly 10 digits';
    } else if (!RegExp(r'^[6-9]\d{9}$').hasMatch(emPhone)) {
      _emergencyPhoneError = 'Mobile number must start with 6, 7, 8, or 9';
    } else {
      _emergencyPhoneError = null;
    }

    if (_relation.isEmpty) {
      _relationError = 'Please choose a relationship';
    } else {
      _relationError = null;
    }

    return _lineError == null &&
        _areaError == null &&
        _cityError == null &&
        _pincodeError == null &&
        _emergencyNameError == null &&
        _emergencyPhoneError == null &&
        _relationError == null;
  }

  void _scrollToFirstError() {
    GlobalKey? target;
    if (_lineError != null) {
      target = _lineKey;
    } else if (_areaError != null) {
      target = _areaKey;
    } else if (_cityError != null) {
      target = _cityKey;
    } else if (_pincodeError != null) {
      target = _pincodeKey;
    } else if (_emergencyNameError != null) {
      target = _emergencyNameKey;
    } else if (_emergencyPhoneError != null) {
      target = _emergencyPhoneKey;
    } else if (_relationError != null) {
      target = _relationKey;
    }

    if (target != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (target?.currentContext != null) {
          Scrollable.ensureVisible(
            target!.currentContext!,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            alignment: 0.1,
          );
        }
      });
    }
  }

  void _mapBackendFieldErrors(Map<String, String> fieldErrors) {
    for (final entry in fieldErrors.entries) {
      final key = entry.key.toLowerCase();
      final msg = entry.value;
      if (key.contains('line') || key.contains('street') || key.contains('addressline')) {
        _lineError = msg;
      } else if (key.contains('area') || key.contains('locality')) {
        _areaError = msg;
      } else if (key.contains('city')) {
        _cityError = msg;
      } else if (key.contains('pincode') || key.contains('postal')) {
        _pincodeError = msg;
      } else if (key.contains('emergency') && key.contains('name')) {
        _emergencyNameError = msg;
      } else if (key.contains('emergency') && (key.contains('phone') || key.contains('mobile'))) {
        _emergencyPhoneError = msg;
      } else if (key.contains('relation')) {
        _relationError = msg;
      }
    }
  }

  Future<void> _continue() async {
    if (!_validateAll()) {
      setState(() {});
      _scrollToFirstError();
      return;
    }
    setState(() => _saving = true);
    await ref.read(onboardingStateProvider.notifier).saveStepDraft({
      'emergencyRelation': _relation,
    });
    final ok = await ref
        .read(onboardingStateProvider.notifier)
        .saveAddressAndEmergencyContact(
          line: _lineController.text.trim(),
          area: _areaController.text.trim(),
          city: _cityController.text.trim(),
          pincode: _pincodeController.text.trim(),
          emergencyName: _emergencyNameController.text.trim(),
          emergencyPhone: _emergencyPhoneController.text.trim(),
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.of(context).pushNamed(RouteNames.workProfile);
    } else {
      final obState = ref.read(onboardingStateProvider);
      if (obState.fieldErrors.isNotEmpty) {
        setState(() {
          _mapBackendFieldErrors(obState.fieldErrors);
        });
        _scrollToFirstError();
      }
      final error = obState.errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error ?? 'Could not save your address. Please retry.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingShell(
      stepId: 'address',
      onBack: () =>
          Navigator.of(context).pushReplacementNamed(RouteNames.personalDetails),
      title: 'Address & emergency contact',
      subtitle:
          'Your home base helps us show work that is practical to travel to.',
      footer: SnPrimaryButton(
        label: 'Continue',
        isLoading: _saving,
        enabled: !_saving,
        onPressed: _continue,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SnSectionLabel('Home address'),
          const SizedBox(height: 10),
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search for your area or building',
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.textMuted,
              ),
              suffixIcon: IconButton(
                tooltip: 'Use as address line',
                icon: const Icon(
                  Icons.my_location_rounded,
                  color: AppColors.tealInk,
                  size: 20,
                ),
                onPressed: () {
                  if (_searchController.text.trim().isEmpty) return;
                  _lineController.text = _searchController.text.trim();
                  if (_lineError != null) {
                    setState(() => _lineError = null);
                    ref.read(onboardingStateProvider.notifier).clearFieldError('line');
                  } else {
                    setState(() {});
                  }
                },
              ),
            ),
            onSubmitted: (value) {
              if (value.trim().isEmpty) return;
              _lineController.text = value.trim();
              if (_lineError != null) {
                setState(() => _lineError = null);
                ref.read(onboardingStateProvider.notifier).clearFieldError('line');
              } else {
                setState(() {});
              }
            },
          ),
          const SizedBox(height: 6),
          const Text(
            'Search, then confirm the details below.',
            style: TextStyle(
              fontFamily: AppTheme.sans,
              fontSize: 12,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 14),
          KeyedSubtree(
            key: _lineKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SnFieldLabel('Flat, house no. and landmark', required: true),
                TextField(
                  controller: _lineController,
                  onChanged: (_) {
                    if (_lineError != null) {
                      setState(() => _lineError = null);
                      ref.read(onboardingStateProvider.notifier).clearFieldError('line');
                    }
                  },
                  decoration: InputDecoration(
                    hintText: 'e.g. Flat 402, Green Residency, near park',
                    errorText: _lineError,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          KeyedSubtree(
            key: _areaKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SnFieldLabel('Area / locality', required: true),
                TextField(
                  controller: _areaController,
                  onChanged: (_) {
                    if (_areaError != null) {
                      setState(() => _areaError = null);
                      ref.read(onboardingStateProvider.notifier).clearFieldError('area');
                    }
                  },
                  decoration: InputDecoration(
                    hintText: 'e.g. Indiranagar',
                    errorText: _areaError,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: KeyedSubtree(
                  key: _cityKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SnFieldLabel('City', required: true),
                      TextField(
                        controller: _cityController,
                        onChanged: (_) {
                          if (_cityError != null) {
                            setState(() => _cityError = null);
                            ref.read(onboardingStateProvider.notifier).clearFieldError('city');
                          }
                        },
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          hintText: 'Bengaluru',
                          errorText: _cityError,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: KeyedSubtree(
                  key: _pincodeKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SnFieldLabel('Pincode', required: true),
                      TextField(
                        controller: _pincodeController,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        onChanged: (_) {
                          if (_pincodeError != null) {
                            setState(() => _pincodeError = null);
                            ref.read(onboardingStateProvider.notifier).clearFieldError('pincode');
                          }
                        },
                        decoration: InputDecoration(
                          hintText: '560038',
                          counterText: '',
                          errorText: _pincodeError,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const SnSectionLabel('Emergency contact'),
          const SizedBox(height: 4),
          const Text(
            'Someone we can call if there is an emergency at work.',
            style: TextStyle(
              fontFamily: AppTheme.sans,
              fontSize: 12.5,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          KeyedSubtree(
            key: _emergencyNameKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SnFieldLabel('Contact name', required: true),
                TextField(
                  controller: _emergencyNameController,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r"[a-zA-Z\s\.\'\-]")),
                  ],
                  onChanged: (_) {
                    if (_emergencyNameError != null) {
                      setState(() => _emergencyNameError = null);
                      ref.read(onboardingStateProvider.notifier).clearFieldError('emergencyName');
                    }
                  },
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    hintText: 'Full name',
                    prefixIcon: const Icon(
                      Icons.person_outline_rounded,
                      color: AppColors.textMuted,
                    ),
                    errorText: _emergencyNameError,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          KeyedSubtree(
            key: _emergencyPhoneKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SnFieldLabel('Contact mobile number', required: true),
                TextField(
                  controller: _emergencyPhoneController,
                  keyboardType: TextInputType.number,
                  maxLength: 10,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  onChanged: (_) {
                    if (_emergencyPhoneError != null) {
                      setState(() => _emergencyPhoneError = null);
                      ref.read(onboardingStateProvider.notifier).clearFieldError('emergencyPhone');
                    }
                  },
                  decoration: InputDecoration(
                    hintText: '9876543210',
                    counterText: '',
                    prefixIcon: const Icon(
                      Icons.phone_outlined,
                      color: AppColors.textMuted,
                    ),
                    errorText: _emergencyPhoneError,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          KeyedSubtree(
            key: _relationKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SnFieldLabel('Relationship', required: true),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _relations
                      .map(
                        (relation) => SnChip(
                          label: relation,
                          selected: _relation == relation,
                          onTap: () {
                            setState(() {
                              _relation = relation;
                              _relationError = null;
                            });
                            ref.read(onboardingStateProvider.notifier).clearFieldError('emergencyRelation');
                          },
                        ),
                      )
                      .toList(),
                ),
                if (_relationError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      _relationError!,
                      style: const TextStyle(
                        fontFamily: AppTheme.sans,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.danger,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
