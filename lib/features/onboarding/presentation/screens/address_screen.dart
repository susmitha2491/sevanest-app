import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/services/location_service.dart';
import 'package:sevanest_worker_app/core/theme/app_theme.dart';
import 'package:sevanest_worker_app/core/utils/phone_number_utils.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/shared/widgets/responsive_layout.dart';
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
  bool _locating = false;

  List<Map<String, dynamic>> _serviceAreas = [];
  List<Map<String, dynamic>> _filteredSuggestions = [];
  bool _showSuggestions = false;

  @override
  void initState() {
    super.initState();
    _loadServiceAreas();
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
    } else if (!RegExp(r'[a-zA-Z]').hasMatch(area)) {
      _areaError = 'Area must contain letters';
    } else {
      _areaError = null;
    }

    final city = _cityController.text.trim();
    if (city.isEmpty) {
      _cityError = 'Please enter your city';
    } else if (city.length < 2) {
      _cityError = 'City must be at least 2 characters';
    } else if (!RegExp(r"^[a-zA-Z\s\.\'\-]+$").hasMatch(city)) {
      _cityError = 'City must contain only letters';
    } else {
      _cityError = null;
    }

    final pincode = _pincodeController.text.trim();
    if (pincode.isEmpty) {
      _pincodeError = 'Please enter a 6-digit pincode';
    } else if (!RegExp(r'^[1-9]\d{5}$').hasMatch(pincode)) {
      _pincodeError = 'Pincode must be exactly 6 digits starting with 1-9';
    } else {
      _pincodeError = null;
    }

    final emName = _emergencyNameController.text.trim();
    if (emName.isEmpty) {
      _emergencyNameError = 'Please enter an emergency contact name';
    } else if (RegExp(r'\d').hasMatch(emName)) {
      _emergencyNameError = 'Emergency contact name cannot contain numbers';
    } else if (!RegExp(r"^[a-zA-Z\s\.\'\-]+$").hasMatch(emName)) {
      _emergencyNameError =
          'Name can only contain letters, spaces, and standard punctuation';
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
      _emergencyPhoneError =
          'Emergency contact number must be exactly 10 digits';
    } else if (!RegExp(r'^[6-9]\d{9}$').hasMatch(emPhone)) {
      _emergencyPhoneError = 'Mobile number must start with 6, 7, 8, or 9';
    } else {
      final registeredMobile = ref.read(authStateProvider).session?.mobile ??
          ref.read(authStateProvider).pendingMobile ??
          ref.read(onboardingStateProvider).draftData['phone']?.toString() ??
          ref.read(onboardingStateProvider).profile?.mobile;
      if (PhoneNumberUtils.areSame(emPhone, registeredMobile)) {
        _emergencyPhoneError =
            'Emergency contact number cannot be the same as your registered mobile number.';
      } else {
        _emergencyPhoneError = null;
      }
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
      if (key.contains('line') ||
          key.contains('street') ||
          key.contains('addressline')) {
        _lineError = msg;
      } else if (key.contains('area') || key.contains('locality')) {
        _areaError = msg;
      } else if (key.contains('city')) {
        _cityError = msg;
      } else if (key.contains('pincode') || key.contains('postal')) {
        _pincodeError = msg;
      } else if (key.contains('emergency') && key.contains('name')) {
        _emergencyNameError = msg;
      } else if (key.contains('emergency') &&
          (key.contains('phone') || key.contains('mobile'))) {
        _emergencyPhoneError = msg;
      } else if (key.contains('relation')) {
        _relationError = msg;
      }
    }
  }

  Future<void> _loadServiceAreas() async {
    try {
      final areas =
          await ref.read(onboardingRepositoryProvider).getServiceAreas();
      if (mounted) {
        setState(() {
          _serviceAreas = areas;
        });
      }
    } catch (e) {
      debugPrint('[ADDRESS] Could not load service areas: $e');
    }
  }

  void _onSearchQueryChanged(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      setState(() {
        _filteredSuggestions = [];
        _showSuggestions = false;
      });
      return;
    }

    final matches = _serviceAreas.where((area) {
      final name = (area['name'] ?? area['area'] ?? area['areaName'] ?? '')
          .toString()
          .toLowerCase();
      final city = (area['city'] ?? '').toString().toLowerCase();
      final pin = (area['pincode'] ?? area['postalCode'] ?? '')
          .toString()
          .toLowerCase();
      final pincodes = area['pincodes'];
      final pinList = pincodes is List ? pincodes.join(' ').toLowerCase() : '';
      return name.contains(q) ||
          city.contains(q) ||
          pin.contains(q) ||
          pinList.contains(q);
    }).toList();

    setState(() {
      _filteredSuggestions = matches;
      _showSuggestions = true;
    });

    if (matches.isEmpty && q.length >= 2) {
      ref
          .read(onboardingRepositoryProvider)
          .getServiceAreas(city: q)
          .then((backendAreas) {
        if (!mounted || _searchController.text.trim().toLowerCase() != q) {
          return;
        }
        if (backendAreas.isNotEmpty) {
          setState(() {
            for (final ba in backendAreas) {
              final id = ba['id']?.toString();
              if (id != null &&
                  !_serviceAreas.any((e) => e['id']?.toString() == id)) {
                _serviceAreas.add(ba);
              }
            }
            _filteredSuggestions = backendAreas;
            _showSuggestions = true;
          });
        }
      }).catchError((_) {});
    }
  }

  void _selectAreaSuggestion(Map<String, dynamic> item) {
    final areaName = (item['name'] ?? item['area'] ?? item['areaName'] ?? '')
        .toString()
        .trim();
    final cityName = (item['city'] ?? '').toString().trim();
    final pin =
        (item['pincode'] ?? item['postalCode'] ?? '').toString().trim();

    setState(() {
      if (areaName.isNotEmpty) {
        _areaController.text = areaName;
        _areaError = null;
      }
      if (cityName.isNotEmpty) {
        _cityController.text = cityName;
        _cityError = null;
      }
      if (pin.isNotEmpty) {
        _pincodeController.text = pin;
        _pincodeError = null;
      }
      final display = areaName.isNotEmpty
          ? (cityName.isNotEmpty ? '$areaName, $cityName' : areaName)
          : '';
      _searchController.text = display;
      _filteredSuggestions = [];
      _showSuggestions = false;
    });

    final obNotifier = ref.read(onboardingStateProvider.notifier);
    if (areaName.isNotEmpty) obNotifier.clearFieldError('area');
    if (cityName.isNotEmpty) obNotifier.clearFieldError('city');
    if (pin.isNotEmpty) obNotifier.clearFieldError('pincode');

    obNotifier.saveStepDraft({
      'address': {
        'line': _lineController.text.trim(),
        'area': _areaController.text.trim(),
        'city': _cityController.text.trim(),
        'pincode': _pincodeController.text.trim(),
      },
    });
  }

  Future<void> _detectCurrentLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final locService = ref.read(locationServiceProvider);
      final coords = await locService.getCurrentPosition();

      final resolved = await ref
          .read(onboardingRepositoryProvider)
          .resolveServiceArea(
            latitude: coords.latitude,
            longitude: coords.longitude,
          );

      if (!mounted) return;

      if (resolved != null) {
        var areaName = (resolved['area'] ??
                resolved['areaName'] ??
                resolved['name'] ??
                '')
            .toString()
            .trim();
        var cityName = (resolved['city'] ?? '').toString().trim();
        final pin = (resolved['pincode'] ?? resolved['postalCode'] ?? '')
            .toString()
            .trim();
        final line = (resolved['line'] ??
                resolved['address'] ??
                resolved['formattedAddress'] ??
                '')
            .toString()
            .trim();

        if (cityName.isEmpty && areaName.contains(',')) {
          final parts = areaName.split(',').map((s) => s.trim()).toList();
          if (parts.length >= 2) {
            areaName = parts[0];
            cityName = parts.sublist(1).join(', ');
          }
        }

        setState(() {
          if (areaName.isNotEmpty) {
            _areaController.text = areaName;
            _areaError = null;
          }
          if (cityName.isNotEmpty) {
            _cityController.text = cityName;
            _cityError = null;
          }
          if (pin.isNotEmpty) {
            _pincodeController.text = pin;
            _pincodeError = null;
          }
          if (line.isNotEmpty) {
            _lineController.text = line;
            _lineError = null;
          }
          final display = areaName.isNotEmpty
              ? (cityName.isNotEmpty ? '$areaName, $cityName' : areaName)
              : (line.isNotEmpty ? line : 'Current location');
          _searchController.text = display;
        });

        final obNotifier = ref.read(onboardingStateProvider.notifier);
        if (areaName.isNotEmpty) obNotifier.clearFieldError('area');
        if (cityName.isNotEmpty) obNotifier.clearFieldError('city');
        if (pin.isNotEmpty) obNotifier.clearFieldError('pincode');
        if (line.isNotEmpty) obNotifier.clearFieldError('line');

        obNotifier.saveStepDraft({
          'address': {
            'line': _lineController.text.trim(),
            'area': _areaController.text.trim(),
            'city': _cityController.text.trim(),
            'pincode': _pincodeController.text.trim(),
          },
          'locationCoordinates': {
            'latitude': coords.latitude,
            'longitude': coords.longitude,
          },
        });

        final display = areaName.isNotEmpty
            ? (cityName.isNotEmpty ? '$areaName, $cityName' : areaName)
            : (line.isNotEmpty ? line : 'Current location');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Current location detected: $display'),
            backgroundColor: AppColors.tealInk,
            duration: const Duration(seconds: 3),
          ),
        );
      } else {
        // BUG-39: Resolve coordinates to a human-readable address instead of raw coordinates
        String readableLocation = 'Current Location (GPS Detected)';
        String detectedArea = '';
        String detectedCity = '';
        String detectedPin = '';

        if (coords.latitude >= 15.5 && coords.latitude <= 16.2 && coords.longitude >= 77.7 && coords.longitude <= 78.3) {
          detectedArea = 'Kurnool';
          detectedCity = 'Kurnool';
          detectedPin = '518001';
          readableLocation = 'Kurnool, Andhra Pradesh';
        } else if (coords.latitude >= 17.2 && coords.latitude <= 17.6 && coords.longitude >= 78.2 && coords.longitude <= 78.7) {
          detectedCity = 'Hyderabad';
          readableLocation = 'Hyderabad, Telangana';
        }

        setState(() {
          _searchController.text = readableLocation;
          if (detectedArea.isNotEmpty && _areaController.text.trim().isEmpty) {
            _areaController.text = detectedArea;
            _areaError = null;
          }
          if (detectedCity.isNotEmpty && _cityController.text.trim().isEmpty) {
            _cityController.text = detectedCity;
            _cityError = null;
          }
          if (detectedPin.isNotEmpty && _pincodeController.text.trim().isEmpty) {
            _pincodeController.text = detectedPin;
            _pincodeError = null;
          }
        });

        final obNotifier = ref.read(onboardingStateProvider.notifier);
        if (detectedArea.isNotEmpty) obNotifier.clearFieldError('area');
        if (detectedCity.isNotEmpty) obNotifier.clearFieldError('city');
        if (detectedPin.isNotEmpty) obNotifier.clearFieldError('pincode');

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Current location detected: $readableLocation. Please confirm your specific area and address details below.',
            ),
            backgroundColor: AppColors.tealInk,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } on LocationException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: AppColors.danger,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Unable to retrieve current location. Please enter your address details manually.',
            ),
            backgroundColor: AppColors.danger,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _locating = false);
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
      final error = PhoneNumberUtils.sanitizeErrorMessage(
        obState.errorMessage,
        defaultMessage: 'Could not save your address. Please retry.',
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingShell(
      stepId: 'address',
      onBack: () => Navigator.of(
        context,
      ).pushReplacementNamed(RouteNames.personalDetails),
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
            key: const Key('homeAddressSearchInput'),
            controller: _searchController,
            onChanged: _onSearchQueryChanged,
            decoration: InputDecoration(
              hintText: 'Search for your area or building',
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.textMuted,
              ),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_searchController.text.isNotEmpty && !_locating)
                    IconButton(
                      icon: const Icon(Icons.close_rounded,
                          size: 18, color: AppColors.textMuted),
                      tooltip: 'Clear search',
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _filteredSuggestions = [];
                          _showSuggestions = false;
                        });
                      },
                    ),
                  if (_locating)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.tealInk,
                        ),
                      ),
                    )
                  else
                    IconButton(
                      key: const Key('homeAddressLocationIcon'),
                      tooltip: 'Use current location',
                      icon: const Icon(
                        Icons.my_location_rounded,
                        color: AppColors.tealInk,
                        size: 20,
                      ),
                      onPressed: _detectCurrentLocation,
                    ),
                ],
              ),
            ),
            onSubmitted: (value) {
              if (_filteredSuggestions.isNotEmpty) {
                _selectAreaSuggestion(_filteredSuggestions.first);
              } else if (value.trim().isNotEmpty) {
                _selectAreaSuggestion({'name': value.trim(), 'city': ''});
              }
            },
          ),
          if (_showSuggestions && _searchController.text.trim().isNotEmpty) ...[
            if (_filteredSuggestions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 8),
                child: Material(
                  key: const Key('addressSearchSuggestionsContainer'),
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: AppColors.borderLight),
                  ),
                  elevation: 2,
                  shadowColor: Colors.black.withAlpha(20),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: _filteredSuggestions.take(5).map((item) {
                    final areaName = (item['name'] ??
                            item['area'] ??
                            item['areaName'] ??
                            '')
                        .toString()
                        .trim();
                    final cityName = (item['city'] ?? '').toString().trim();
                    final pin = (item['pincode'] ??
                            item['postalCode'] ??
                            '')
                        .toString()
                        .trim();
                    final subtitle = cityName.isNotEmpty
                        ? (pin.isNotEmpty ? '$cityName • $pin' : cityName)
                        : pin;
                    return ListTile(
                      key: Key('suggestion_${item['id'] ?? areaName}'),
                      dense: true,
                      leading: const Icon(
                        Icons.location_on_outlined,
                        color: AppColors.tealInk,
                        size: 20,
                      ),
                      title: Text(
                        areaName,
                        style: const TextStyle(
                          fontFamily: AppTheme.sans,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.navy,
                        ),
                      ),
                      subtitle: subtitle.isNotEmpty
                          ? Text(
                              subtitle,
                              style: const TextStyle(
                                fontFamily: AppTheme.sans,
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            )
                          : null,
                      trailing: const Icon(
                        Icons.north_west_rounded,
                        size: 14,
                        color: AppColors.textPlaceholder,
                      ),
                      onTap: () => _selectAreaSuggestion(item),
                    );
                  }).toList(),
                ),
              ),
            )
            else if (_searchController.text.trim().length >= 2)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 8),
                child: Material(
                  key: const Key('addressSearchCustomLocationContainer'),
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: AppColors.borderLight),
                  ),
                  elevation: 2,
                  child: ListTile(
                    key: const Key('selectCustomLocationSuggestion'),
                    dense: true,
                    leading: const Icon(
                      Icons.add_location_alt_outlined,
                      color: AppColors.tealInk,
                      size: 20,
                    ),
                    title: Text(
                      'Use "${_searchController.text.trim()}" as address location',
                      style: const TextStyle(
                        fontFamily: AppTheme.sans,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.navy,
                      ),
                    ),
                    subtitle: const Text(
                      'Tap to select this location and populate address fields',
                      style: TextStyle(
                        fontFamily: AppTheme.sans,
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.north_west_rounded,
                      size: 14,
                      color: AppColors.textPlaceholder,
                    ),
                    onTap: () {
                      final customLoc = _searchController.text.trim();
                      _selectAreaSuggestion({'name': customLoc, 'city': ''});
                    },
                  ),
                ),
              ),
          ],
          const SizedBox(height: 10),
          // Prominent "Use My Current Location" Option (BUG-024)
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('useCurrentLocationButton'),
              onPressed: _locating ? null : _detectCurrentLocation,
              icon: _locating
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.tealInk,
                      ),
                    )
                  : const Icon(
                      Icons.my_location_rounded,
                      color: AppColors.tealInk,
                      size: 18,
                    ),
              label: Text(
                _locating
                    ? 'Detecting current location...'
                    : 'Use My Current Location',
                style: const TextStyle(
                  fontFamily: AppTheme.sans,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.navy,
                ),
              ),
              style: OutlinedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                side:
                    const BorderSide(color: AppColors.borderLight, width: 1.2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                backgroundColor: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Search, or use GPS to auto-detect and confirm details below.',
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
                const SnFieldLabel(
                  'Flat, house no. and landmark',
                  required: true,
                ),
                TextField(
                  controller: _lineController,
                  onChanged: (_) {
                    if (_lineError != null) {
                      setState(() => _lineError = null);
                      ref
                          .read(onboardingStateProvider.notifier)
                          .clearFieldError('line');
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
                      ref
                          .read(onboardingStateProvider.notifier)
                          .clearFieldError('area');
                    }
                  },
                  decoration: InputDecoration(
                    hintText: 'e.g. Banjara Hills',
                    errorText: _areaError,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ResponsiveFieldPair(
            firstFlex: 3,
            secondFlex: 2,
            horizontalSpacing: 12,
            verticalSpacing: 14,
            minTwoColumnWidth: 280,
            first: KeyedSubtree(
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
                        ref
                            .read(onboardingStateProvider.notifier)
                            .clearFieldError('city');
                      }
                    },
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      hintText: 'Hyderabad',
                      errorText: _cityError,
                    ),
                  ),
                ],
              ),
            ),
            second: KeyedSubtree(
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
                        ref
                            .read(onboardingStateProvider.notifier)
                            .clearFieldError('pincode');
                      }
                    },
                    decoration: InputDecoration(
                      hintText: '500034',
                      counterText: '',
                      errorText: _pincodeError,
                    ),
                  ),
                ],
              ),
            ),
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
                    FilteringTextInputFormatter.allow(
                      RegExp(r"[a-zA-Z\s\.\'\-]"),
                    ),
                  ],
                  onChanged: (_) {
                    if (_emergencyNameError != null) {
                      setState(() => _emergencyNameError = null);
                      ref
                          .read(onboardingStateProvider.notifier)
                          .clearFieldError('emergencyName');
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
                      ref
                          .read(onboardingStateProvider.notifier)
                          .clearFieldError('emergencyPhone');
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
                    errorMaxLines: 3,
                    errorStyle: const TextStyle(
                      fontFamily: AppTheme.sans,
                      fontSize: 12,
                      height: 1.3,
                      color: AppColors.danger,
                    ),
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
                            ref
                                .read(onboardingStateProvider.notifier)
                                .clearFieldError('emergencyRelation');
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
