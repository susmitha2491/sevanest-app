import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/theme/app_theme.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/bank_account_entity.dart';
import 'package:sevanest_worker_app/features/earnings/presentation/state/wallet_state.dart';

class BankAccountScreen extends ConsumerStatefulWidget {
  const BankAccountScreen({super.key});

  @override
  ConsumerState<BankAccountScreen> createState() => _BankAccountScreenState();
}

class _BankAccountScreenState extends ConsumerState<BankAccountScreen> {
  static final _ifscRegex = RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$');
  static final _accountNumberRegex = RegExp(r'^\d{9,18}$');

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(walletStateProvider.notifier).fetchBankAccounts();
    });
  }

  void _showAddAccountSheet([WorkerBankAccountModel? accountToEdit]) {
    final isEditing = accountToEdit != null;
    final holderController =
        TextEditingController(text: accountToEdit?.accountHolderName ?? '');
    final bankController =
        TextEditingController(text: accountToEdit?.bankName ?? '');
    final accountNumController = TextEditingController();
    final confirmNumController = TextEditingController();
    final ifscController =
        TextEditingController(text: accountToEdit?.ifscCode ?? '');
    bool isPrimary = accountToEdit?.isPrimary ?? false;

    final formKey = GlobalKey<FormState>();
    bool isSubmitting = false;
    String? formError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            top: 20,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isEditing ? 'Edit Bank Account' : 'Add Bank Account',
                        style: const TextStyle(
                          fontFamily: AppTheme.sans,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1B3354),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isEditing
                        ? 'Updating account number or IFSC resets verification status to PENDING.'
                        : 'Your account will be verified via penny-drop for instant payouts.',
                    style: const TextStyle(
                      fontFamily: AppTheme.sans,
                      fontSize: 12.5,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  if (formError != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline,
                              color: Color(0xFFDC2626), size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              formError!,
                              style: const TextStyle(
                                  fontSize: 12, color: Color(0xFFB91C1C)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: holderController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Account Holder Name',
                      hintText: 'As per bank passbook',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Account holder name is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: bankController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Bank Name',
                      hintText: 'e.g. State Bank of India, HDFC Bank',
                      prefixIcon: Icon(Icons.account_balance_outlined),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Bank name is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: accountNumController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: isEditing
                          ? 'New Account Number (leave empty to keep existing)'
                          : 'Bank Account Number',
                      hintText: isEditing
                          ? accountToEdit.accountNumberMasked
                          : '9 to 18 digit account number',
                      prefixIcon: const Icon(Icons.pin_outlined),
                    ),
                    validator: (val) {
                      if (!isEditing && (val == null || val.trim().isEmpty)) {
                        return 'Account number is required';
                      }
                      if (val != null && val.trim().isNotEmpty) {
                        if (!_accountNumberRegex.hasMatch(val.trim())) {
                          return 'Enter a valid 9 to 18 digit numeric account number';
                        }
                      }
                      return null;
                    },
                  ),
                  if (!isEditing || accountNumController.text.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: confirmNumController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Confirm Account Number',
                        hintText: 'Re-enter account number',
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                      validator: (val) {
                        if (accountNumController.text.isNotEmpty) {
                          if (val == null || val.trim() != accountNumController.text.trim()) {
                            return 'Account numbers do not match';
                          }
                        }
                        return null;
                      },
                    ),
                  ],
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: ifscController,
                    textCapitalization: TextCapitalization.characters,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                      LengthLimitingTextInputFormatter(11),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'IFSC Code',
                      hintText: 'e.g. SBIN0001234 (11 characters)',
                      prefixIcon: Icon(Icons.tag_rounded),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'IFSC code is required';
                      }
                      final upper = val.trim().toUpperCase();
                      if (!_ifscRegex.hasMatch(upper)) {
                        return 'Invalid IFSC (e.g. SBIN0004210, 5th digit must be 0)';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Set as Primary Account',
                      style: TextStyle(
                        fontFamily: AppTheme.sans,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1B3354),
                      ),
                    ),
                    subtitle: const Text(
                      'Default destination for earnings withdrawals',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                    value: isPrimary,
                    activeThumbColor: const Color(0xFF0F766E),
                    activeTrackColor: const Color(0xFF0F766E).withValues(alpha: 0.5),
                    onChanged: (val) => setSheetState(() => isPrimary = val),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: isSubmitting
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              final messenger = ScaffoldMessenger.of(context);
                              final navigator = Navigator.of(ctx);
                              setSheetState(() {
                                isSubmitting = true;
                                formError = null;
                              });

                              final notifier =
                                  ref.read(walletStateProvider.notifier);
                              bool success = false;

                              if (isEditing) {
                                final updateDto = UpdateWorkerBankAccountDto(
                                  accountHolderName: holderController.text.trim(),
                                  bankName: bankController.text.trim(),
                                  accountNumber: accountNumController.text.trim().isNotEmpty
                                      ? accountNumController.text.trim()
                                      : null,
                                  ifscCode: ifscController.text.trim().toUpperCase(),
                                  isPrimary: isPrimary,
                                );
                                success = await notifier.updateBankAccount(
                                  accountId: accountToEdit.id,
                                  dto: updateDto,
                                );
                              } else {
                                final createDto = CreateWorkerBankAccountDto(
                                  accountHolderName: holderController.text.trim(),
                                  bankName: bankController.text.trim(),
                                  accountNumber: accountNumController.text.trim(),
                                  ifscCode: ifscController.text.trim().toUpperCase(),
                                  isPrimary: isPrimary,
                                );
                                success = await notifier.addBankAccount(createDto);
                              }

                              if (success) {
                                navigator.pop();
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(isEditing
                                        ? 'Bank account updated successfully!'
                                        : 'Bank account added successfully!'),
                                    backgroundColor: const Color(0xFF16A34A),
                                  ),
                                );
                              } else {
                                final err = ref
                                    .read(walletStateProvider)
                                    .bankErrorMessage;
                                setSheetState(() {
                                  isSubmitting = false;
                                  formError = err ??
                                      'Failed to save bank account. Please verify details.';
                                });
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1B3354),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: isSubmitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : Text(
                              isEditing ? 'Update Account' : 'Link Account',
                              style: const TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.bold),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _confirmDeleteAccount(WorkerBankAccountModel account) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Delete Bank Account?',
          style: TextStyle(
            fontFamily: AppTheme.sans,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1B3354),
          ),
        ),
        content: Text(
          'Are you sure you want to remove ${account.bankName} (${account.accountNumberMasked})? This cannot be undone.',
          style: const TextStyle(fontSize: 13.5, color: Color(0xFF475569)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final ok = await ref
                  .read(walletStateProvider.notifier)
                  .deleteBankAccount(account.id);
              if (!mounted) return;
              if (ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Bank account deleted successfully.'),
                    backgroundColor: Color(0xFF16A34A),
                  ),
                );
              } else {
                final err = ref.read(walletStateProvider).bankErrorMessage;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(err ?? 'Could not delete bank account.'),
                    backgroundColor: const Color(0xFFDC2626),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(walletStateProvider);
    final accounts = wallet.bankAccounts;
    final isLoading = wallet.isBankLoading && accounts.isEmpty;
    final error = wallet.bankErrorMessage;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF8F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Color(0xFF1B3354),
            size: 20,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Saved Bank Accounts',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1B3354),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddAccountSheet(),
        backgroundColor: const Color(0xFF1B3354),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Account', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () =>
              ref.read(walletStateProvider.notifier).fetchBankAccounts(),
          color: const Color(0xFF0F766E),
          child: isLoading
              ? const Center(child: CircularProgressIndicator())
              : error != null && accounts.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.error_outline_rounded,
                                size: 48, color: Color(0xFFDC2626)),
                            const SizedBox(height: 12),
                            Text(
                              error,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 14, color: Color(0xFF64748B)),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: () => ref
                                  .read(walletStateProvider.notifier)
                                  .fetchBankAccounts(),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : accounts.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.account_balance_outlined,
                                    size: 56, color: Color(0xFFCBD5E1)),
                                const SizedBox(height: 14),
                                const Text(
                                  'No Bank Accounts Linked',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1B3354),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Add your bank account to receive wage earnings and payouts safely.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF64748B),
                                      height: 1.4),
                                ),
                                const SizedBox(height: 20),
                                ElevatedButton.icon(
                                  onPressed: () => _showAddAccountSheet(),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF1B3354),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: const Icon(Icons.add_rounded),
                                  label: const Text('Link Bank Account',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                          itemCount: accounts.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (ctx, idx) {
                            final acc = accounts[idx];
                            return _buildAccountCard(acc);
                          },
                        ),
        ),
      ),
    );
  }

  Widget _buildAccountCard(WorkerBankAccountModel account) {
    final statusColor = switch (account.verificationStatus.toUpperCase()) {
      'VERIFIED' => const Color(0xFF16A34A),
      'PENDING' => const Color(0xFFD97706),
      'REJECTED' => const Color(0xFFDC2626),
      _ => const Color(0xFF64748B),
    };

    final statusBg = switch (account.verificationStatus.toUpperCase()) {
      'VERIFIED' => const Color(0xFFF0FDF4),
      'PENDING' => const Color(0xFFFEF3C7),
      'REJECTED' => const Color(0xFFFEF2F2),
      _ => const Color(0xFFF1F5F9),
    };

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: account.isPrimary
              ? const Color(0xFF0F766E).withAlpha(120)
              : const Color(0xFFE2E8F0),
          width: account.isPrimary ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(6),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.account_balance_rounded,
                      color: Color(0xFF1B3354),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        account.bankName,
                        style: const TextStyle(
                          fontFamily: AppTheme.sans,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1B3354),
                        ),
                      ),
                      Text(
                        account.accountHolderName,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded,
                    color: Color(0xFF64748B)),
                onSelected: (action) {
                  if (action == 'edit') {
                    _showAddAccountSheet(account);
                  } else if (action == 'delete') {
                    _confirmDeleteAccount(account);
                  } else if (action == 'make_primary') {
                    ref.read(walletStateProvider.notifier).updateBankAccount(
                          accountId: account.id,
                          dto: const UpdateWorkerBankAccountDto(isPrimary: true),
                        );
                  }
                },
                itemBuilder: (ctx) => [
                  if (!account.isPrimary)
                    const PopupMenuItem(
                      value: 'make_primary',
                      child: Row(
                        children: [
                          Icon(Icons.star_outline_rounded,
                              size: 18, color: Color(0xFF0F766E)),
                          SizedBox(width: 8),
                          Text('Set as Primary'),
                        ],
                      ),
                    ),
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined,
                            size: 18, color: Color(0xFF1B3354)),
                        SizedBox(width: 8),
                        Text('Edit Details'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline_rounded,
                            size: 18, color: Color(0xFFDC2626)),
                        SizedBox(width: 8),
                        Text('Delete Account',
                            style: TextStyle(color: Color(0xFFDC2626))),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ACCOUNT NUMBER',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    account.accountNumberMasked,
                    style: const TextStyle(
                      fontFamily: AppTheme.sans,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                      color: Color(0xFF1B3354),
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'IFSC CODE',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    account.ifscCode,
                    style: const TextStyle(
                      fontFamily: AppTheme.sans,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1B3354),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      account.verificationStatus,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
              if (account.isPrimary)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F766E).withAlpha(20),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle_rounded,
                          size: 14, color: Color(0xFF0F766E)),
                      SizedBox(width: 4),
                      Text(
                        'Primary',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F766E),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
