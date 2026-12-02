import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/theme/app_theme.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/wallet_transaction_item_model.dart';
import 'package:sevanest_worker_app/features/earnings/presentation/state/wallet_state.dart';

class TransactionHistoryScreen extends ConsumerStatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  ConsumerState<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState
    extends ConsumerState<TransactionHistoryScreen> {
  String _activeTypeFilter = 'ALL'; // ALL, CREDIT, DEBIT
  String _activeStatusFilter = 'ALL'; // ALL, SETTLED, PENDING, FAILED
  String _searchQuery = '';
  int _currentPage = 1;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _loadData());
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final wallet = ref.read(walletStateProvider);
      final meta = wallet.transactionMeta;
      if (!wallet.isTransactionsLoading &&
          wallet.transactions.length < meta.total) {
        _currentPage++;
        ref.read(walletStateProvider.notifier).fetchTransactions(
              page: _currentPage,
              type: _activeTypeFilter,
              status: _activeStatusFilter,
              loadMore: true,
            );
      }
    }
  }

  void _loadData() {
    _currentPage = 1;
    ref.read(walletStateProvider.notifier).fetchTransactions(
          page: 1,
          type: _activeTypeFilter,
          status: _activeStatusFilter,
        );
  }

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(walletStateProvider);
    final txns = wallet.transactions;
    final isLoading = wallet.isTransactionsLoading && txns.isEmpty;

    final filtered = txns.where((txn) {
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchesDesc = txn.description.toLowerCase().contains(q);
        final matchesRef = txn.referenceType.toLowerCase().contains(q) ||
            (txn.referenceId?.toLowerCase().contains(q) ?? false);
        return matchesDesc || matchesRef;
      }
      return true;
    }).toList();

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
          'Transaction History',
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
                '${filtered.length} records',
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
            // Search and Filters
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    onChanged: (val) => setState(() => _searchQuery = val),
                    decoration: InputDecoration(
                      hintText: 'Search by description or reference ID...',
                      hintStyle: const TextStyle(
                          fontSize: 13, color: Color(0xFF94A3B8)),
                      prefixIcon: const Icon(Icons.search_rounded,
                          size: 20, color: Color(0xFF64748B)),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFF1B3354)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Type filter chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip('All Types', 'ALL', isType: true),
                        const SizedBox(width: 8),
                        _buildFilterChip('Earnings (Credits)', 'CREDIT',
                            isType: true),
                        const SizedBox(width: 8),
                        _buildFilterChip('Withdrawals (Debits)', 'DEBIT',
                            isType: true),
                        const SizedBox(width: 14),
                        Container(
                          width: 1,
                          height: 20,
                          color: const Color(0xFFE2E8F0),
                        ),
                        const SizedBox(width: 14),
                        _buildFilterChip('All Statuses', 'ALL', isType: false),
                        const SizedBox(width: 8),
                        _buildFilterChip('Settled', 'SETTLED', isType: false),
                        const SizedBox(width: 8),
                        _buildFilterChip('Pending', 'PENDING', isType: false),
                        const SizedBox(width: 8),
                        _buildFilterChip('Failed', 'FAILED', isType: false),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Transaction List
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async => _loadData(),
                color: const Color(0xFF0F766E),
                child: isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : filtered.isEmpty
                        ? Center(
                            child: SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(32.0),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.receipt_long_outlined,
                                    size: 52,
                                    color: Color(0xFFCBD5E1),
                                  ),
                                  const SizedBox(height: 14),
                                  const Text(
                                    'No Transactions Found',
                                    style: TextStyle(
                                      fontFamily: AppTheme.sans,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1B3354),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Transactions matching your selected filters will be recorded here.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF64748B),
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
                            itemCount: filtered.length +
                                (wallet.isTransactionsLoading ? 1 : 0),
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (ctx, idx) {
                              if (idx == filtered.length) {
                                return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(16.0),
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              }
                              final item = filtered[idx];
                              return _buildTransactionCard(item);
                            },
                          ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value,
      {required bool isType}) {
    final isSelected =
        isType ? _activeTypeFilter == value : _activeStatusFilter == value;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          color: isSelected ? Colors.white : const Color(0xFF475569),
        ),
      ),
      selected: isSelected,
      selectedColor: const Color(0xFF1B3354),
      backgroundColor: const Color(0xFFF1F5F9),
      onSelected: (selected) {
        if (selected) {
          setState(() {
            if (isType) {
              _activeTypeFilter = value;
            } else {
              _activeStatusFilter = value;
            }
          });
          _loadData();
        }
      },
    );
  }

  Widget _buildTransactionCard(WalletLedgerTransactionModel txn) {
    final isCredit = txn.isCredit;
    final dateStr = txn.createdAt.contains('T')
        ? txn.createdAt.split('T').first
        : txn.createdAt;

    final statusColor = switch (txn.status.toUpperCase()) {
      'SETTLED' => const Color(0xFF16A34A),
      'PENDING' => const Color(0xFFD97706),
      'FAILED' => const Color(0xFFDC2626),
      'REVERSED' => const Color(0xFF7C3AED),
      _ => const Color(0xFF64748B),
    };

    final statusBg = switch (txn.status.toUpperCase()) {
      'SETTLED' => const Color(0xFFF0FDF4),
      'PENDING' => const Color(0xFFFEF3C7),
      'FAILED' => const Color(0xFFFEF2F2),
      'REVERSED' => const Color(0xFFF5F3FF),
      _ => const Color(0xFFF1F5F9),
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(4),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isCredit
                  ? const Color(0xFFDCFCE7)
                  : const Color(0xFFEEF4FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isCredit
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
              color: isCredit
                  ? const Color(0xFF15803D)
                  : const Color(0xFF1D4ED8),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  txn.description.isNotEmpty
                      ? txn.description
                      : (isCredit ? 'Credit Earning' : 'Debit Withdrawal'),
                  style: const TextStyle(
                    fontFamily: AppTheme.sans,
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1B3354),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${txn.referenceType}${txn.referenceId != null ? ' • #${txn.referenceId!.length > 8 ? txn.referenceId!.substring(0, 8) : txn.referenceId}' : ''}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        txn.status,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      dateStr,
                      style: const TextStyle(
                          fontSize: 11, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Text(
            '${isCredit ? '+' : '-'}₹${txn.amountRupees.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: isCredit
                  ? const Color(0xFF16A34A)
                  : const Color(0xFF1E3A5F),
            ),
          ),
        ],
      ),
    );
  }
}
