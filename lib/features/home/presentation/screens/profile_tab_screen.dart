import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/utils/display_formatters.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/profile/presentation/screens/account_deletion_screen.dart';
import 'package:sevanest_worker_app/features/profile/presentation/screens/active_sessions_screen.dart';
import 'package:sevanest_worker_app/features/profile/presentation/screens/documents_verification_screen.dart';
import 'package:sevanest_worker_app/features/work_profile/presentation/screens/work_profile_screen.dart';
import 'package:sevanest_worker_app/features/work_profile/presentation/state/work_profile_state.dart';

class ProfileTabScreen extends ConsumerWidget {
  const ProfileTabScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workProfileState = ref.watch(workProfileStateProvider);
    final workProfile = workProfileState.profile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Image.asset(
              'assets/images/sevanest_icon.png',
              width: 28,
              height: 28,
            ),
            const SizedBox(width: 8),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Worker Profile',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textNavy,
                  ),
                ),
                Text(
                  'Hyderabad Zone 4 â€¢ Jubilee Hills Hub',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            child: TextButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Connecting to SevaNest Emergency Helpline (24x7)...',
                    ),
                    backgroundColor: AppColors.error,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              icon: const Icon(
                Icons.phone_in_talk_rounded,
                size: 14,
                color: Colors.white,
              ),
              label: const Text(
                'SOS Help',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              style: TextButton.styleFrom(
                backgroundColor: AppColors.error,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9999),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: AppColors.textNavy,
            ),
            tooltip: 'Notifications',
            onPressed: () =>
                Navigator.of(context).pushNamed(RouteNames.notifications),
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: AppColors.textMuted),
            tooltip: 'Logout',
            onPressed: () => _confirmLogout(context, ref),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hero Identity Card (Figma Prototype)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderLight),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(6),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: AppColors.primarySurface,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primaryAccentPill,
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.person,
                            size: 36,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Text(
                                    'Lakshmi Parvathi',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textHeadline,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(9999),
                                    onTap: () => Navigator.of(
                                      context,
                                    ).pushNamed(RouteNames.verificationStatus),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primarySurface,
                                        borderRadius: BorderRadius.circular(
                                          9999,
                                        ),
                                        border: Border.all(
                                          color: AppColors.primaryAccentPill,
                                        ),
                                      ),
                                      child: const Text(
                                        'Verified',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'SN-W-8492 â€¢ Joined Nov 2023',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: const [
                                  _SkillPill(label: 'Cook & Kitchen Helper'),
                                  _SkillPill(label: 'Elder Companion'),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1, color: AppColors.borderLight),
                    const SizedBox(height: 14),

                    // Metrics Strip
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _MetricCol(title: 'Shifts Done', value: '142'),
                        InkWell(
                          onTap: () => Navigator.of(
                            context,
                          ).pushNamed(RouteNames.ratings),
                          child: const _MetricCol(
                            title: 'Rating',
                            value: '4.9 â˜…',
                          ),
                        ),
                        const _MetricCol(title: 'On-Time', value: '99.4%'),
                        const _MetricCol(title: 'May Payout', value: 'â‚¹28.4k'),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Work Profile Snapshot Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(6),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Work Preferences & Role',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textNavy,
                          ),
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            padding: EdgeInsets.zero,
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 14),
                          label: const Text(
                            'Edit',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const WorkProfileScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _PreferenceRow(
                      label: 'Preferred Roles',
                      value: workProfile.categoryNames.isNotEmpty
                          ? workProfile.categoryNames.join(', ')
                          : 'Cook, Housekeeping',
                    ),
                    const SizedBox(height: 8),
                    _PreferenceRow(
                      label: 'Engagement & Timings',
                      value: workProfile.engagementPreference.isNotEmpty
                          ? workProfile.engagementPreference.toDisplayLabel()
                          : 'Full-Time Shifts',
                    ),
                    const SizedBox(height: 8),
                    _PreferenceRow(
                      label: 'Service Clusters',
                      value: workProfile.areaNames.isNotEmpty
                          ? workProfile.areaNames.join(', ')
                          : 'Jubilee Hills, Banjara Hills',
                    ),
                    const SizedBox(height: 8),
                    _PreferenceRow(
                      label: 'Expected Monthly Retainer',
                      value:
                          'â‚¹${workProfile.expectedSalary > 0 ? workProfile.expectedSalary : 12000} / month',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Account & Verification Menu
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(6),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _MenuItemTile(
                      icon: Icons.assignment_turned_in_rounded,
                      title: 'Documents & KYC Verification',
                      subtitle: 'Aadhaar, Police Verification, Address Proof',
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFDAD6),
                          borderRadius: BorderRadius.circular(9999),
                        ),
                        child: const Text(
                          '1 Action Req.',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF93000A),
                          ),
                        ),
                      ),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const DocumentsVerificationScreen(),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    _MenuItemTile(
                      icon: Icons.star_rate_rounded,
                      title: 'Ratings & Feedback',
                      subtitle: '4.9 â˜… (38 verified client reviews)',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const RatingsReceivedScreen(),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    _MenuItemTile(
                      icon: Icons.contact_phone_rounded,
                      title: 'Emergency Contact & Nominee',
                      subtitle: 'Ramesh P. (Spouse) â€¢ +91 94402 18920',
                      onTap: () {
                        _showEmergencyContactDialog(context);
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    _MenuItemTile(
                      icon: Icons.translate_rounded,
                      title: 'App Language',
                      subtitle: 'English (Telugu, Hindi available)',
                      onTap: () {
                        _showLanguageDialog(context);
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    _MenuItemTile(
                      icon: Icons.support_agent_rounded,
                      title: 'Help & Support Desk',
                      subtitle: 'Direct coordinator chat and ticket dispatch',
                      onTap: () {
                        Navigator.of(context).pushNamed(RouteNames.support);
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    _MenuItemTile(
                      icon: Icons.devices_rounded,
                      title: 'Active Devices & Logins',
                      subtitle: 'View and revoke active logged-in devices',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const ActiveSessionsScreen(),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    _MenuItemTile(
                      icon: Icons.shield_outlined,
                      title: 'Safety & Blocked Customers',
                      subtitle:
                          'Manage blocked customers and safety preferences',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const SafetyBlockedUsersScreen(),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    _MenuItemTile(
                      icon: Icons.person_remove_outlined,
                      title: 'Privacy & Account Deletion',
                      subtitle:
                          'DPDP compliance data erasure and deletion grace period',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const AccountDeletionScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Logout Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: BorderSide(color: AppColors.error.withAlpha(100)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text(
                    'Sign Out of Worker Account',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: () => _confirmLogout(context, ref),
                ),
              ),
              const SizedBox(height: 24),

              // SevaNest Brand Footer
              Center(
                child: Column(
                  children: [
                    Image.asset(
                      'assets/images/sevanest_logo.png',
                      height: 68,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Version 1.0.0 (Build 42) â€¢ SevaNest Partner Edition',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  void _showEmergencyContactDialog(BuildContext context) {
    final nameController = TextEditingController(text: 'Ramesh P.');
    final phoneController = TextEditingController(text: '9440218920');
    String selectedRelation = 'Spouse';

    String? nameError;
    String? phoneError;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'Edit Emergency Contact',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Contact Person Name *',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textNavy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(
                        hintText: 'e.g. Ramesh P.',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: nameError != null
                                ? AppColors.error
                                : Colors.grey.shade300,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: nameError != null
                                ? AppColors.error
                                : Colors.grey.shade300,
                          ),
                        ),
                      ),
                      onChanged: (_) {
                        if (nameError != null) {
                          setDialogState(() => nameError = null);
                        }
                      },
                    ),
                    if (nameError != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        nameError!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 11,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    const Text(
                      'Relationship *',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textNavy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    DropdownButtonFormField<String>(
                      initialValue: selectedRelation,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Spouse',
                          child: Text('Spouse'),
                        ),
                        DropdownMenuItem(
                          value: 'Parent',
                          child: Text('Parent'),
                        ),
                        DropdownMenuItem(
                          value: 'Sibling',
                          child: Text('Sibling'),
                        ),
                        DropdownMenuItem(value: 'Child', child: Text('Child')),
                        DropdownMenuItem(
                          value: 'Relative',
                          child: Text('Relative'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedRelation = val);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      '10-Digit Mobile Number *',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textNavy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      decoration: InputDecoration(
                        prefixText: '+91 ',
                        counterText: '',
                        hintText: '9876543210',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: phoneError != null
                                ? AppColors.error
                                : Colors.grey.shade300,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: phoneError != null
                                ? AppColors.error
                                : Colors.grey.shade300,
                          ),
                        ),
                      ),
                      onChanged: (_) {
                        if (phoneError != null) {
                          setDialogState(() => phoneError = null);
                        }
                      },
                    ),
                    if (phoneError != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        phoneError!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () {
                    final name = nameController.text.trim();
                    final phone = phoneController.text.trim();

                    bool hasErr = false;
                    if (name.isEmpty) {
                      setDialogState(
                        () => nameError = 'Enter contact person name.',
                      );
                      hasErr = true;
                    } else if (name.length < 2) {
                      setDialogState(
                        () => nameError = 'Name must be at least 2 characters.',
                      );
                      hasErr = true;
                    }

                    if (phone.isEmpty) {
                      setDialogState(() => phoneError = 'Enter mobile number.');
                      hasErr = true;
                    } else if (!RegExp(r'^[6-9]\d{9}$').hasMatch(phone)) {
                      setDialogState(
                        () => phoneError =
                            'Enter a valid 10-digit mobile number.',
                      );
                      hasErr = true;
                    }

                    if (!hasErr) {
                      Navigator.of(ctx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Emergency contact details updated successfully.',
                          ),
                          backgroundColor: AppColors.primaryDark,
                        ),
                      );
                    }
                  },
                  child: const Text('Save Details'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showLanguageDialog(BuildContext context) {
    String selectedLanguage = 'English';

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select App Language',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textNavy,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Choose your preferred display language for UI labels and notifications.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _LanguageOptionTile(
                    title: 'English',
                    subtitle: 'Default Application Language',
                    selected: selectedLanguage == 'English',
                    onTap: () {
                      setSheetState(() => selectedLanguage = 'English');
                    },
                  ),
                  const SizedBox(height: 8),
                  _LanguageOptionTile(
                    title: 'à°¤à±†à°²à±à°—à± (Telugu)',
                    subtitle: 'Regional Language Display',
                    selected: selectedLanguage == 'Telugu',
                    onTap: () {
                      setSheetState(() => selectedLanguage = 'Telugu');
                    },
                  ),
                  const SizedBox(height: 8),
                  _LanguageOptionTile(
                    title: 'à¤¹à¤¿à¤¨à¥à¤¦à¥€ (Hindi)',
                    subtitle: 'National Language Display',
                    selected: selectedLanguage == 'Hindi',
                    onTap: () {
                      setSheetState(() => selectedLanguage = 'Hindi');
                    },
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () {
                        Navigator.of(sheetCtx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'App language set to $selectedLanguage.',
                            ),
                            backgroundColor: AppColors.primaryDark,
                          ),
                        );
                      },
                      child: const Text('Confirm Language'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Log Out',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textMuted),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              await ref.read(authStateProvider.notifier).logout();
              if (context.mounted) {
                Navigator.of(
                  context,
                ).pushNamedAndRemoveUntil(RouteNames.login, (r) => false);
              }
            },
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}

class _LanguageOptionTile extends StatelessWidget {
  const _LanguageOptionTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEFF4FF) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.grey.shade300,
            width: selected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_off_rounded,
              color: selected ? AppColors.primary : Colors.grey,
              size: 20,
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: selected ? AppColors.primary : AppColors.textNavy,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricCol extends StatelessWidget {
  final String title;
  final String value;

  const _MetricCol({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.primaryDark,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          title,
          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
      ],
    );
  }
}

class _PreferenceRow extends StatelessWidget {
  final String label;
  final String value;

  const _PreferenceRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 140,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textNavy,
            ),
          ),
        ),
      ],
    );
  }
}

class _MenuItemTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback onTap;

  const _MenuItemTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFFEFF4FF),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: AppColors.primary, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: AppColors.textNavy,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
      ),
      trailing:
          trailing ??
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textMuted,
            size: 20,
          ),
      onTap: onTap,
    );
  }
}

class _SkillPill extends StatelessWidget {
  const _SkillPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class RatingsReceivedScreen extends StatelessWidget {
  const RatingsReceivedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textNavy),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Ratings & Feedback',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textNavy,
          ),
        ),
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.star_outline_rounded, size: 64, color: AppColors.textMuted),
              SizedBox(height: 12),
              Text(
                'Ratings & Feedback',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textNavy,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Client ratings and feedback will appear here after you complete bookings.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SafetyBlockedUsersScreen extends StatelessWidget {
  const SafetyBlockedUsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textNavy),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Safety & Blocked Customers',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textNavy,
          ),
        ),
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.shield_outlined, size: 64, color: AppColors.textMuted),
              SizedBox(height: 12),
              Text(
                'Safety & Blocked Customers',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textNavy,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Manage blocked customers and safety preferences.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

