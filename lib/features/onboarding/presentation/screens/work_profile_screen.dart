import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/theme/app_theme.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/shared/widgets/sn_ui.dart';

/// Worker onboarding step 6: choose the services you provide.
/// Ported from `SevaNest-Worker-App/src/screens/WorkProfileScreen.tsx`.
class OnboardingWorkProfileScreen extends ConsumerStatefulWidget {
  const OnboardingWorkProfileScreen({super.key});

  @override
  ConsumerState<OnboardingWorkProfileScreen> createState() =>
      _WorkProfileScreenState();
}

class _ServiceOption {
  const _ServiceOption({
    required this.id,
    required this.name,
    required this.icon,
    this.hint = '',
  });

  final String id;
  final String name;
  final IconData icon;
  final String hint;
}

class _WorkProfileScreenState extends ConsumerState<OnboardingWorkProfileScreen> {
  static const _fallbackServices = <_ServiceOption>[
    _ServiceOption(
      id: 'house-maid',
      name: 'House Maid',
      icon: Icons.cleaning_services_outlined,
      hint: 'Cleaning, utensils, household support',
    ),
    _ServiceOption(
      id: 'driver',
      name: 'Driver',
      icon: Icons.directions_car_outlined,
      hint: 'Personal/family or temporary driver',
    ),
    _ServiceOption(
      id: 'cook',
      name: 'Cook',
      icon: Icons.soup_kitchen_outlined,
      hint: 'Breakfast/lunch/dinner preparation',
    ),
    _ServiceOption(
      id: 'babysitter',
      name: 'Babysitter',
      icon: Icons.child_care_outlined,
      hint: 'Child supervision and basic care',
    ),
    _ServiceOption(
      id: 'elderly-care-helper',
      name: 'Elderly Care Helper',
      icon: Icons.volunteer_activism_outlined,
      hint: 'Non-clinical assistance and companionship',
    ),
    _ServiceOption(
      id: 'cleaning-helper',
      name: 'Cleaning Helper',
      icon: Icons.cleaning_services_rounded,
      hint: 'Deep/basic cleaning assistance',
    ),
  ];

  List<_ServiceOption> _services = _fallbackServices;
  final Set<String> _selectedIds = {};
  final Map<String, String> _namesById = {};
  final _servicesKey = GlobalKey();
  String? _servicesError;
  bool _loading = true;
  bool _saving = false;
  bool _catalogFallback = false;

  @override
  void initState() {
    super.initState();
    final state = ref.read(onboardingStateProvider);
    final draft = state.draftData;
    final draftIds = (draft['roleCategoryIds'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final draftNames = (draft['roles'] as List?)?.map((e) => e.toString()).toList() ?? [];
    _selectedIds.addAll(draftIds);
    for (var i = 0; i < draftIds.length; i++) {
      if (i < draftNames.length) _namesById[draftIds[i]] = draftNames[i];
    }
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _catalogFallback = false;
      });
    }
    try {
      final categories = await ref
          .read(onboardingRepositoryProvider)
          .getServiceCategories();
      if (!mounted) return;
      if (categories.isNotEmpty) {
        final mapped = categories.map((item) {
          final id = (item['id'] ?? item['code'] ?? item['name'] ?? '')
              .toString();
          final name = (item['name'] ?? item['label'] ?? id).toString();
          return _ServiceOption(
            id: id,
            name: _titleCase(name),
            icon: _iconFor(name),
            hint: (item['description'] ?? '').toString(),
          );
        }).toList();
        setState(() {
          _services = mapped;
          for (final option in mapped) {
            _namesById.putIfAbsent(option.id, () => option.name);
          }
          _catalogFallback = false;
          _loading = false;
        });
        return;
      }
    } catch (_) {
      // Fall back to curated local list when the catalogue is unavailable.
    }
    if (mounted) {
      setState(() {
        _catalogFallback = true;
        _loading = false;
      });
    }
  }

  static String _titleCase(String value) {
    return value
        .split(RegExp(r'[\s_-]+'))
        .where((part) => part.isNotEmpty)
        .map((part) => part[0].toUpperCase() + part.substring(1).toLowerCase())
        .join(' ');
  }

  static IconData _iconFor(String rawName) {
    final name = rawName.toLowerCase();
    if (name.contains('cook') || name.contains('chef')) {
      return Icons.soup_kitchen_outlined;
    }
    if (name.contains('maid') || name.contains('clean')) {
      return Icons.cleaning_services_outlined;
    }
    if (name.contains('nanny') || name.contains('child')) {
      return Icons.child_care_outlined;
    }
    if (name.contains('elder') || name.contains('care')) {
      return Icons.volunteer_activism_outlined;
    }
    if (name.contains('driver') || name.contains('drive')) {
      return Icons.directions_car_outlined;
    }
    if (name.contains('garden')) return Icons.yard_outlined;
    if (name.contains('security') || name.contains('guard')) {
      return Icons.shield_outlined;
    }
    if (name.contains('tutor') || name.contains('teach')) {
      return Icons.menu_book_outlined;
    }
    if (name.contains('tailor') || name.contains('stitch')) {
      return Icons.content_cut_rounded;
    }
    if (name.contains('plumb')) return Icons.plumbing_outlined;
    if (name.contains('electric')) return Icons.electrical_services_outlined;
    return Icons.work_outline_rounded;
  }

  void _scrollToServices() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_servicesKey.currentContext != null) {
        Scrollable.ensureVisible(
          _servicesKey.currentContext!,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          alignment: 0.1,
        );
      }
    });
  }

  Future<void> _continue() async {
    if (_selectedIds.isEmpty) {
      setState(() => _servicesError = 'Please select at least one service to continue.');
      _scrollToServices();
      return;
    }
    setState(() {
      _servicesError = null;
      _saving = true;
    });
    final names = _selectedIds
        .map((id) => _namesById[id] ?? id)
        .toList(growable: false);
    final ok = await ref
        .read(onboardingStateProvider.notifier)
        .saveServiceRoles(
          roleCategoryIds: _selectedIds.toList(growable: false),
          roleNames: names,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.of(context).pushNamed(RouteNames.workExperience);
    } else {
      final obState = ref.read(onboardingStateProvider);
      if (obState.fieldErrors.isNotEmpty) {
        for (final entry in obState.fieldErrors.entries) {
          final k = entry.key.toLowerCase();
          if (k.contains('role') || k.contains('categor') || k.contains('service')) {
            setState(() => _servicesError = entry.value);
            _scrollToServices();
            break;
          }
        }
      }
      final error = obState.errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error ?? 'Could not save your services. Please retry.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingShell(
      stepId: 'work-profile',
      onBack: () => Navigator.of(context).pushReplacementNamed(RouteNames.address),
      title: 'What work do you do?',
      subtitle:
          'Pick every service you can deliver well. You can add more later.',
      footer: SnPrimaryButton(
        label: 'Continue',
        isLoading: _saving,
        enabled: !_saving,
        onPressed: _continue,
      ),
      body: _loading
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            )
          : KeyedSubtree(
              key: _servicesKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Select at least one service.',
                          style: TextStyle(
                            fontFamily: AppTheme.sans,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${_selectedIds.length} selected',
                        style: const TextStyle(
                          fontFamily: AppTheme.sans,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                    ],
                  ),
                  if (_catalogFallback) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.infoTint,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.cloud_off_rounded,
                            size: 16,
                            color: AppColors.navy,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Showing offline service list.',
                              style: TextStyle(
                                fontFamily: AppTheme.sans,
                                fontSize: 12,
                                color: AppColors.textBody,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _loadCategories,
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (_servicesError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6, bottom: 8),
                      child: Text(
                        _servicesError!,
                        style: const TextStyle(
                          fontFamily: AppTheme.sans,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.danger,
                        ),
                      ),
                    )
                  else
                    const SizedBox(height: 10),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final textScale = MediaQuery.textScalerOf(context)
                          .scale(1.0)
                          .clamp(1.0, 2.0);
                      final columns = constraints.maxWidth < 250 ? 1 : 2;
                      final tileHeight =
                          (66.0 + textScale * 54.0).clamp(112.0, 196.0);
                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _services.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          mainAxisExtent: tileHeight,
                        ),
                        itemBuilder: (context, index) {
                          final option = _services[index];
                          final selected = _selectedIds.contains(option.id);
                          return _ServiceTile(
                            option: option,
                            selected: selected,
                            onTap: () {
                              setState(() {
                                if (selected) {
                                  _selectedIds.remove(option.id);
                                } else {
                                  _selectedIds.add(option.id);
                                  _namesById[option.id] = option.name;
                                  _servicesError = null;
                                }
                              });
                              ref
                                  .read(onboardingStateProvider.notifier)
                                  .clearFieldError('roleCategoryIds');
                            },
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
    );
  }
}

class _ServiceTile extends StatelessWidget {
  const _ServiceTile({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final _ServiceOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected ? AppColors.navy : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? AppColors.navy : AppColors.borderLight,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: selected
                          ? Colors.white.withAlpha(38)
                          : AppColors.infoTint,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      option.icon,
                      size: 20,
                      color: selected ? Colors.white : AppColors.navy,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    option.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTheme.sans,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : AppColors.navy,
                    ),
                  ),
                  if (option.hint.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      option.hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTheme.sans,
                        fontSize: 11,
                        color: selected
                            ? Colors.white.withAlpha(200)
                            : AppColors.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
              if (selected)
                const Positioned(
                  top: 0,
                  right: 0,
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 20,
                    color: Colors.white,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
