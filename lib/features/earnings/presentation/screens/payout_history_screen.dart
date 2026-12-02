import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/theme/app_theme.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/withdrawal_models.dart';
import 'package:sevanest_worker_app/features/earnings/presentation/state/wallet_state.dart';

class PayoutHistoryScreen extends ConsumerStatefulWidget {
  const PayoutHistoryScreen({super.key});

  @override
  ConsumerState<PayoutHistoryScreen> createState() =>
      _PayoutHistoryScreenState();
}

class _PayoutHistoryScreenState extends ConsumerState<PayoutHistoryScreen> {
  String _activeStatusFilter = 'ALL';
  int _currentPage = 1;
  final ScrollController _scrollController = ScrollController();

  final List<Map<String, String>> _statusFilters = const [
    {'code': 'ALL', 'label': 'All'},
    {'code': 'REQUESTED', 'label': 'Requested'},
    {'code': 'PROCESSING', 'label': 'Processing'},
    {'code': 'PAID', 'label': 'Paid'},
    {'code': 'FAILED', 'label': 'Failed'},
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _loadData());
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final wallet = ref.read(walletStateProvider);
      final meta = wallet.payoutMeta;
      if (!wallet.isPayoutsLoading && wallet.payouts.length < meta.total) {
        _currentPage++;
        ref.read(walletStateProvider.notifier).fetchPayouts(
              page: _currentPage,
              status: _activeStatusFilter,
              loadMore: true,
            );
      }
    }
  }

  void _loadData() {
    _currentPage = 1;
    ref.read(walletStateProvider.notifier).fetchPayouts(
          page: 1,
          status: _activeStatusFilter,
        );
  }

  void _showPayoutDetail(WithdrawalRecordModel initialPayout) async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return FutureBuilder<WithdrawalRecordModel?>(
          future: ref
              .read(walletStateProvider.notifier)
              .getPayoutDetail(initialPayout.id),
          initialData: initialPayout,
          builder: (context, snapshot) {
            final payout = snapshot.data ?? initialPayout;
            final reqDate = payout.requestedAt.contains('T')
                ? payout.requestedAt.split('T').first
                : payout.requestedAt;
            final procDate = payout.processedAt != null
                ? (payout.processedAt!.contains('T')
                    ? payout.processedAt!.split('T').first
                    : payout.processedAt!)
                : null;

            final statusColor = switch (payout.status.toUpperCase()) {
              'PAID' => const Color(0xFF16A34A),
              'PROCESSING' => const Color(0xFF2563EB),
              'REQUESTED' => const Color(0xFFD97706),
              'FAILED' || 'REJECTED' => const Color(0xFFDC2626),
              _ => const Color(0xFF64748B),
            };

            final statusBg = switch (payout.status.toUpperCase()) {
              'PAID' => const Color(0xFFF0FDF4),
              'PROCESSING' => const Color(0xFFEFF6FF),
              'REQUESTED' => const Color(0xFFFEF3C7),
              'FAILED' || 'REJECTED' => const Color(0xFFFEF2F2),
              _ => const Color(0xFFF1F5F9),
            };

            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Payout Details',
                        style: TextStyle(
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
                  const SizedBox(height: 12),
                  Center(
                    child: Column(
                      children: [
                        Text(
                          '₹${payout.amountRupees.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF1B3354),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            payout.displayStatus,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: statusColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  const SizedBox(height: 14),
                  _buildDetailRow('Reference ID', '#${payout.id}'),
                  const SizedBox(height: 10),
                  _buildDetailRow('Destination Account', payout.bankAccountMasked),
                  const SizedBox(height: 10),
                  _buildDetailRow('Requested Date', reqDate),
                  const SizedBox(height: 10),
                  _buildDetailRow(
                    'Processed Date',
                    procDate ?? (payout.isPaid ? 'Completed' : 'Pending Bank Clearance'),
                  ),
                  if (payout.failureReason != null &&
                      payout.failureReason!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _buildDetailRow('Failure Reason', payout.failureReason!,
                        isDestructive: true),
                  ],
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.lock_clock_outlined,
                            size: 16, color: Color(0xFF64748B)),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Settlement transfers follow RBI RTGS/NEFT/IMPS processing windows.',
                            style: TextStyle(
                                fontSize: 11.5, color: Color(0xFF64748B)),
                          ),
                        ),
                      ],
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

  Widget _buildDetailRow(String label, String value,
      {bool isDestructive = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: isDestructive
                  ? const Color(0xFFDC2626)
                  : const Color(0xFF1B3354),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(walletStateProvider);
    final payouts = wallet.payouts;
    final isLoading = wallet.isPayoutsLoading && payouts.isEmpty;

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
          'Payout History',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1B3354),
          ),
        ),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: Text(
                '${payouts.length} transfers',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Status Filter Chips
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _statusFilters.map((f) {
                    final isSelected = _activeStatusFilter == f['code'];
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: ChoiceChip(
                        label: Text(
                          f['label']!,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: isSelected
                                ? Colors.white
                                : const Color(0xFF475569),
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: const Color(0xFF1B3354),
                        backgroundColor: const Color(0xFFF1F5F9),
                        onSelected: (selected) {
                          if (selected) {
                            setState(() => _activeStatusFilter = f['code']!);
                            _loadData();
                          }
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),

            // Payout List
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async => _loadData(),
                color: const Color(0xFF0F766E),
                child: isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : payouts.isEmpty
                        ? Center(
                            child: SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(24.0),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.account_balance_wallet_outlined,
                                    size: 54,
                                    color: Color(0xFFCBD5E1),
                                  ),
                                  const SizedBox(height: 14),
                                  const Text(
                                    'No Payouts Yet',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1B3354),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    "You haven't requested any bank withdrawals yet. Completed shift earnings can be transferred directly to your bank account.",
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF64748B),
                                      height: 1.4,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  ElevatedButton(
                                    onPressed: () => Navigator.pushNamed(
                                      context,
                                      RouteNames.walletWithdraw,
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF1B3354),
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: const Text(
                                      'Withdraw Funds',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            controller: _scrollController,
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(16),
                            itemCount: payouts.length +
                                (wallet.isPayoutsLoading ? 1 : 0),
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (ctx, idx) {
                              if (idx == payouts.length) {
                                return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(16.0),
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              }
                              final payout = payouts[idx];
                              return _buildPayoutCard(payout);
                            },
                          ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPayoutCard(WithdrawalRecordModel payout) {
    final statusColor = switch (payout.status.toUpperCase()) {
      'PAID' => const Color(0xFF16A34A),
      'PROCESSING' => const Color(0xFF2563EB),
      'REQUESTED' => const Color(0xFFD97706),
      'FAILED' || 'REJECTED' => const Color(0xFFDC2626),
      _ => const Color(0xFF64748B),
    };

    final statusBg = switch (payout.status.toUpperCase()) {
      'PAID' => const Color(0xFFF0FDF4),
      'PROCESSING' => const Color(0xFFEFF6FF),
      'REQUESTED' => const Color(0xFFFEF3C7),
      'FAILED' || 'REJECTED' => const Color(0xFFFEF2F2),
      _ => const Color(0xFFF1F5F9),
    };

    final dateStr = payout.requestedAt.contains('T')
        ? payout.requestedAt.split('T').first
        : payout.requestedAt;

    return InkWell(
      onTap: () => _showPayoutDetail(payout),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE2E8F0)),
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
                        color: const Color(0xFFEEF4FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.account_balance_rounded,
                        color: Color(0xFF1B3354),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Transfer to Bank',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1B3354),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          payout.bankAccountMasked,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontFamily: 'monospace',
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Text(
                  '₹${payout.amountRupees.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1B3354),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: Color(0xFFF1F5F9)),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Ref #${payout.id.length > 8 ? payout.id.substring(0, 8) : payout.id} • $dateStr',
                  style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    payout.displayStatus,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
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
