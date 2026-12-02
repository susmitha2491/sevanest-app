import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/theme/app_theme.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/bank_account_entity.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/withdrawal_models.dart';
import 'package:sevanest_worker_app/features/earnings/presentation/state/wallet_state.dart';

class WithdrawalFlowScreen extends ConsumerStatefulWidget {
  const WithdrawalFlowScreen({super.key});

  @override
  ConsumerState<WithdrawalFlowScreen> createState() =>
      _WithdrawalFlowScreenState();
}

class _WithdrawalFlowScreenState extends ConsumerState<WithdrawalFlowScreen> {
  String _step = 'entry'; // 'entry' | 'review' | 'success'
  final TextEditingController _amountController = TextEditingController();
  String? _selectedBankAccountId;
  String? _error;
  bool _isSubmitting = false;
  WithdrawalRecordModel? _confirmedWithdrawal;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(walletStateProvider.notifier).fetchBankAccounts();
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _handleQuickChip(double amount, double available) {
    final clamped = amount > available ? available : amount;
    _amountController.text = clamped.toInt().toString();
    setState(() => _error = null);
  }

  void _handleGoToReview(double available) {
    final val = double.tryParse(_amountController.text.trim()) ?? 0.0;
    if (val < 100.0) {
      setState(() => _error = 'Minimum withdrawal amount is ₹100.00 (10,000 paise)');
      return;
    }
    if (val > available) {
      setState(() => _error =
          'Amount exceeds available balance (₹${available.toStringAsFixed(2)})');
      return;
    }

    final wallet = ref.read(walletStateProvider);
    final bankId = _selectedBankAccountId ?? wallet.primaryBankAccount?.id;
    if (bankId == null || bankId.isEmpty) {
      setState(() => _error = 'Please select a linked bank account');
      return;
    }

    setState(() {
      _selectedBankAccountId = bankId;
      _error = null;
      _step = 'review';
    });
  }

  Future<void> _handleExecuteWithdrawal() async {
    final val = double.tryParse(_amountController.text.trim()) ?? 0.0;
    final amountMinor = (val * 100).round();
    final wallet = ref.read(walletStateProvider);
    final bankId = _selectedBankAccountId ?? wallet.primaryBankAccount?.id;

    if (bankId == null) {
      setState(() => _error = 'No destination bank account selected');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    final uniqueKey =
        'req-wd-${DateTime.now().millisecondsSinceEpoch}-${bankId.length > 8 ? bankId.substring(0, 8) : bankId}';

    final result = await ref.read(walletStateProvider.notifier).requestWithdrawal(
          amountMinor: amountMinor,
          bankAccountId: bankId,
          idempotencyKey: uniqueKey,
        );

    if (!mounted) return;

    if (result != null) {
      setState(() {
        _isSubmitting = false;
        _confirmedWithdrawal = result;
        _step = 'success';
      });
    } else {
      final err = ref.read(walletStateProvider).withdrawalErrorMessage;
      setState(() {
        _isSubmitting = false;
        _error = err ?? 'Withdrawal request failed. Please retry.';
        _step = 'entry';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(walletStateProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFFAF8F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        surfaceTintColor: Colors.transparent,
        leading: _step != 'success'
            ? IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Color(0xFF1B3354),
                  size: 20,
                ),
                onPressed: () {
                  if (_step == 'review') {
                    setState(() => _step = 'entry');
                  } else {
                    Navigator.of(context).pop();
                  }
                },
              )
            : null,
        title: Text(
          _step == 'review'
              ? 'Review Withdrawal'
              : (_step == 'success'
                  ? 'Withdrawal Submitted'
                  : 'Withdraw Funds'),
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1B3354),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18.0),
          child: _buildCurrentStep(wallet),
        ),
      ),
    );
  }

  Widget _buildCurrentStep(WalletScreenState wallet) {
    switch (_step) {
      case 'review':
        return _buildReviewStep(wallet);
      case 'success':
        return _buildSuccessStep();
      case 'entry':
      default:
        return _buildEntryStep(wallet);
    }
  }

  Widget _buildEntryStep(WalletScreenState wallet) {
    final available = wallet.availableBalance;
    final bankAccounts = wallet.bankAccounts;
    final primaryBank = wallet.primaryBankAccount;
    final selectedBank = bankAccounts.firstWhere(
      (a) => a.id == (_selectedBankAccountId ?? primaryBank?.id),
      orElse: () => primaryBank ?? (bankAccounts.isNotEmpty ? bankAccounts.first : const WorkerBankAccountModel(id: '', accountHolderName: '', bankName: '', accountNumberMasked: '', ifscCode: '')),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Available Balance Notice
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF1B3354),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'AVAILABLE BALANCE',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '₹${available.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Funds are reserved instantly upon withdrawal request.',
                style: TextStyle(fontSize: 11.5, color: Colors.white60),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        if (_error != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline,
                    color: Color(0xFFDC2626), size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _error!,
                    style: const TextStyle(
                        fontSize: 12.5, color: Color(0xFFB91C1C)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Amount Input Field
        const Text(
          'Enter Amount (₹)',
          style: TextStyle(
            fontFamily: AppTheme.sans,
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1B3354),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _amountController,
          keyboardType: const TextInputType.numberWithOptions(decimal: false),
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: Color(0xFF1B3354),
          ),
          decoration: InputDecoration(
            prefixText: '₹ ',
            prefixStyle: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1B3354),
            ),
            hintText: '0',
            hintStyle: const TextStyle(color: Color(0xFFCBD5E1)),
            filled: true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFF0F766E), width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Minimum withdrawal: ₹100.00 • No transfer fees',
          style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
        ),

        const SizedBox(height: 14),

        // Quick Amount Chips
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildQuickChip(500, available),
            _buildQuickChip(1000, available),
            _buildQuickChip(2000, available),
            _buildQuickChip(available.toInt().toDouble(), available,
                label: 'All (₹${available.toInt()})'),
          ],
        ),

        const SizedBox(height: 24),

        // Destination Bank Account Selector
        const Text(
          'Transfer To',
          style: TextStyle(
            fontFamily: AppTheme.sans,
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1B3354),
          ),
        ),
        const SizedBox(height: 8),

        if (bankAccounts.isEmpty) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                const Icon(Icons.account_balance_outlined,
                    size: 36, color: Color(0xFF94A3B8)),
                const SizedBox(height: 8),
                const Text(
                  'No Bank Account Linked',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: Color(0xFF1B3354)),
                ),
                const SizedBox(height: 4),
                const Text(
                  'You must link a bank account before making a withdrawal.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () =>
                      Navigator.pushNamed(context, RouteNames.walletBank),
                  child: const Text('Link Bank Account'),
                ),
              ],
            ),
          ),
        ] else ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: bankAccounts.map((acc) {
                final isSelected = acc.id == selectedBank.id;
                return InkWell(
                  onTap: () => setState(() => _selectedBankAccountId = acc.id),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                    child: Row(
                      children: [
                        Icon(
                          isSelected
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          color: isSelected
                              ? const Color(0xFF0F766E)
                              : const Color(0xFF94A3B8),
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    acc.bankName,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1B3354),
                                    ),
                                  ),
                                  if (acc.isPrimary) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFDCFCE7),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: const Text(
                                        'Primary',
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF15803D),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${acc.accountNumberMasked} • ${acc.ifscCode}',
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],

        const SizedBox(height: 28),

        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: bankAccounts.isNotEmpty && available >= 100
                ? () => _handleGoToReview(available)
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1B3354),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              'Continue to Review →',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickChip(double amount, double available, {String? label}) {
    final isAvailable = amount <= available && amount >= 100;
    return ActionChip(
      label: Text(label ?? '₹${amount.toInt()}'),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: isAvailable ? const Color(0xFF1B3354) : const Color(0xFF94A3B8),
      ),
      backgroundColor:
          isAvailable ? const Color(0xFFF1F5F9) : const Color(0xFFF8FAFC),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: isAvailable
              ? const Color(0xFFCBD5E1)
              : const Color(0xFFE2E8F0),
        ),
      ),
      onPressed: isAvailable
          ? () => _handleQuickChip(amount, available)
          : null,
    );
  }

  Widget _buildReviewStep(WalletScreenState wallet) {
    final val = double.tryParse(_amountController.text.trim()) ?? 0.0;
    final bankAccounts = wallet.bankAccounts;
    final primaryBank = wallet.primaryBankAccount;
    final selectedBank = bankAccounts.firstWhere(
      (a) => a.id == (_selectedBankAccountId ?? primaryBank?.id),
      orElse: () => primaryBank ?? (bankAccounts.isNotEmpty ? bankAccounts.first : const WorkerBankAccountModel(id: '', accountHolderName: '', bankName: '', accountNumberMasked: '', ifscCode: '')),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            children: [
              const Text(
                'Withdrawal Amount',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 6),
              Text(
                '₹${val.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1B3354),
                ),
              ),
              const SizedBox(height: 16),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              const SizedBox(height: 16),
              _buildReviewRow('Destination Bank', selectedBank.bankName),
              const SizedBox(height: 10),
              _buildReviewRow('Account Holder', selectedBank.accountHolderName),
              const SizedBox(height: 10),
              _buildReviewRow('Account Number', selectedBank.accountNumberMasked),
              const SizedBox(height: 10),
              _buildReviewRow('IFSC Code', selectedBank.ifscCode),
              const SizedBox(height: 10),
              _buildReviewRow('Transfer Fee', '₹0.00 (Free)'),
              const SizedBox(height: 10),
              _buildReviewRow('Estimated Processing', 'Within 24 business hours'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFBBF7D0)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.shield_outlined, color: Color(0xFF16A34A), size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Once submitted, the withdrawal request is recorded and reserved atomically. Payout status updates will appear in your Payout History.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF166534),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: _isSubmitting ? null : _handleExecuteWithdrawal,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F766E),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: _isSubmitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text(
                    'Confirm & Submit Request',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: () => setState(() => _step = 'entry'),
            child: const Text('Back to Edit Amount'),
          ),
        ),
      ],
    );
  }

  Widget _buildReviewRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1B3354),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessStep() {
    final payout = _confirmedWithdrawal;
    final dateStr = payout?.requestedAt.contains('T') == true
        ? payout!.requestedAt.split('T').first
        : (payout?.requestedAt ?? 'Today');

    return Column(
      children: [
        const SizedBox(height: 20),
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: const Color(0xFFDCFCE7),
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF86EFAC), width: 3),
          ),
          child: const Icon(
            Icons.check_circle_rounded,
            color: Color(0xFF15803D),
            size: 42,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Withdrawal Requested',
          style: TextStyle(
            fontFamily: AppTheme.sans,
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Color(0xFF1B3354),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF3C7),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            payout?.displayStatus ?? 'REQUESTED',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Color(0xFFB45309),
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(
            'Your withdrawal request has been submitted and funds have been reserved. The payout is now processing with the bank.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
          ),
        ),
        const SizedBox(height: 24),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            children: [
              _buildReviewRow(
                  'Amount', '₹${payout?.amountRupees.toStringAsFixed(2) ?? '0.00'}'),
              const SizedBox(height: 10),
              _buildReviewRow('Reference ID',
                  '#${payout?.id.length != null && payout!.id.length > 8 ? payout.id.substring(0, 8) : (payout?.id ?? '')}'),
              const SizedBox(height: 10),
              _buildReviewRow('Account', payout?.bankAccountMasked ?? ''),
              const SizedBox(height: 10),
              _buildReviewRow('Requested Date', dateStr),
            ],
          ),
        ),
        const SizedBox(height: 30),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1B3354),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Back to Wallet',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: () {
            Navigator.of(context).pushReplacementNamed(RouteNames.walletPayouts);
          },
          child: const Text('View All Payouts →'),
        ),
      ],
    );
  }
}
