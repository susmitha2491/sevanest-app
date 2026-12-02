import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/services/fcm_service.dart';
import 'package:sevanest_worker_app/firebase_options.dart';

class NotificationDiagnosticsScreen extends ConsumerStatefulWidget {
  const NotificationDiagnosticsScreen({super.key});

  @override
  ConsumerState<NotificationDiagnosticsScreen> createState() =>
      _NotificationDiagnosticsScreenState();
}

class _NotificationDiagnosticsScreenState
    extends ConsumerState<NotificationDiagnosticsScreen> {
  String _selectedSimCategory = 'JOB_OPPORTUNITY';
  bool _isSyncing = false;
  bool _isSendingRealPush = false;

  final Map<String, Map<String, String>> _sampleEvents = {
    'JOB_OPPORTUNITY': {
      'title': 'New Cooking Job Available',
      'body':
          'Morning Cook requirement in Banjara Hills. Retainer: ₹12,000/mo.',
      'category': 'JOB_OPPORTUNITY',
      'targetId': 'job_demo_101',
    },
    'WORKER_ACCEPTED': {
      'title': 'Booking Confirmed!',
      'body':
          'Your engagement for Villa 22 has been confirmed. Tap to view active work.',
      'category': 'WORKER_ACCEPTED',
      'targetId': 'booking_demo_202',
    },
    'WORKER_VERIFIED': {
      'title': 'Identity Verification Approved',
      'body':
          'Your Aadhaar and background check have been approved by SevaNest compliance.',
      'category': 'WORKER_VERIFIED',
      'targetId': 'IDENTITY',
    },
    'WORKER_ACTIVATED': {
      'title': 'Account Activated!',
      'body':
          'Your worker profile is now ACTIVE. You can now accept booking opportunities.',
      'category': 'WORKER_ACTIVATED',
      'targetId': 'worker_me',
    },
  };

  @override
  Widget build(BuildContext context) {
    final diagnosticData = ref.watch(fcmDiagnosticStateProvider);
    final fcmService = ref.read(fcmServiceProvider);

    final isPermGranted =
        diagnosticData.permissionStatus == 'AUTHORIZED' ||
        diagnosticData.permissionStatus == 'PROVISIONAL';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textNavy),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Notification Diagnostics',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textNavy,
              ),
            ),
            Text(
              'FCM lifecycle trace & verification assistant',
              style: TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Re-sync Token',
            icon: _isSyncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync_rounded, color: AppColors.primary),
            onPressed: _isSyncing
                ? null
                : () async {
                    final messenger = ScaffoldMessenger.of(context);
                    setState(() => _isSyncing = true);
                    await fcmService.syncToken();
                    if (!mounted) return;
                    setState(() => _isSyncing = false);
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('Token sync requested with backend'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            // Status Summary Banner
            _buildStatusHeader(diagnosticData),
            const SizedBox(height: 16),

            // Card 1: Configuration & Platform Info
            _buildInfoCard(
              title: 'Firebase Project & Android Channel',
              icon: Icons.settings_system_daydream_rounded,
              children: [
                _buildKeyValue(
                  'Firebase Project ID',
                  DefaultFirebaseOptions.android.projectId,
                  isGood: true,
                ),
                _buildKeyValue(
                  'Android Package ID',
                  'com.sevanest.worker.sevanest_worker_app',
                  isGood: true,
                ),
                _buildKeyValue(
                  'Config Status',
                  diagnosticData.isFirebaseInitialized
                      ? 'Initialized (Authentic Config)'
                      : 'Not Initialized',
                  isGood: diagnosticData.isFirebaseInitialized,
                ),
                _buildKeyValue(
                  'Default Notification Channel',
                  'sevanest_notifications',
                  isGood: true,
                ),
                _buildKeyValue(
                  'Channel Importance',
                  'IMPORTANCE_HIGH (Heads-up / Sound / Vibration)',
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Card 2: Permissions & Device Token
            _buildInfoCard(
              title: 'Permissions & Token Sync',
              icon: Icons.security_rounded,
              children: [
                _buildKeyValue(
                  'Notification Permission',
                  diagnosticData.permissionStatus,
                  isGood: isPermGranted,
                ),
                if (!isPermGranted) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: Color(0xFFB45309),
                          size: 16,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Permissions required for background alerts on Android 13+ and iOS.',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF92400E),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    icon: const Icon(
                      Icons.notifications_active_outlined,
                      size: 16,
                    ),
                    label: const Text('Request Permission Now'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                    ),
                    onPressed: () async {
                      await fcmService.requestPermission();
                    },
                  ),
                ],
                const Divider(height: 18),
                _buildKeyValue(
                  'FCM Device Token (Masked)',
                  diagnosticData.maskedToken ?? 'None Available',
                  isGood: diagnosticData.maskedToken != null,
                ),
                _buildKeyValue(
                  'Backend Sync (PUT /api/v1/auth/device-token)',
                  diagnosticData.backendTokenSyncStatus,
                  isGood: diagnosticData.backendTokenSyncStatus == 'SUCCESS',
                ),
                if (diagnosticData.lastTokenSyncTime != null)
                  _buildKeyValue(
                    'Last Token Sync Time',
                    diagnosticData.lastTokenSyncTime!
                        .toLocal()
                        .toString()
                        .substring(0, 19),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            // Card 3: Real FCM Push Dispatch (New Requirement)
            _buildInfoCard(
              title: 'Real Push Notification Test (FCM Network)',
              icon: Icons.send_rounded,
              children: [
                const Text(
                  'Dispatches a genuine test push notification to this device\'s registered FCM token via the backend and Firebase Cloud Messaging. '
                  'Does not simulate local UI state.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  icon: _isSendingRealPush
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(
                          Icons.notifications_active_rounded,
                          size: 18,
                        ),
                  label: Text(
                    _isSendingRealPush
                        ? 'Dispatching Real Push...'
                        : 'Send Test Push Notification',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: _isSendingRealPush
                      ? null
                      : () async {
                          final messenger = ScaffoldMessenger.of(context);
                          setState(() => _isSendingRealPush = true);

                          final result = await fcmService
                              .sendTestPushNotification();

                          if (!mounted) return;
                          setState(() => _isSendingRealPush = false);

                          if (result.success) {
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(result.message),
                                backgroundColor: const Color(0xFF059669),
                                duration: const Duration(seconds: 4),
                              ),
                            );
                          } else {
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(result.message),
                                backgroundColor: result.isEndpointMissing
                                    ? const Color(0xFFB45309)
                                    : const Color(0xFFDC2626),
                                duration: const Duration(seconds: 6),
                                action: result.isEndpointMissing
                                    ? SnackBarAction(
                                        label: 'Backend Needed',
                                        textColor: Colors.white,
                                        onPressed: () {},
                                      )
                                    : null,
                              ),
                            );
                          }
                        },
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Card 4: Last Event Trace
            _buildInfoCard(
              title: 'Last Received & Tapped Events',
              icon: Icons.history_rounded,
              children: [
                _buildKeyValue(
                  'Last Message ID',
                  diagnosticData.lastReceivedMessageId ?? 'None',
                ),
                _buildKeyValue(
                  'Last Category',
                  diagnosticData.lastReceivedCategory ?? 'None',
                ),
                _buildKeyValue(
                  'Resolved Deep Link',
                  diagnosticData.lastReceivedRoute ?? 'None',
                ),
                _buildKeyValue(
                  'Last Tapped Route',
                  diagnosticData.lastTappedRoute ?? 'None',
                ),
              ],
            ),

            // Card 5: Local Payload Simulator (Debug Only)
            if (kDebugMode) ...[
              const SizedBox(height: 14),
              _buildInfoCard(
                title: 'Local Payload Simulator (Debug Only - Non-Production)',
                icon: Icons.science_rounded,
                children: [
                  const Text(
                    'Offline UI testing only. Simulates incoming event payloads to verify in-app banner rendering, inbox ingestion, and deep-link routing. Does not send real FCM push messages.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _sampleEvents.keys.map((cat) {
                      final isSelected = _selectedSimCategory == cat;
                      return ChoiceChip(
                        label: Text(
                          cat,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isSelected
                                ? Colors.white
                                : AppColors.textNavy,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: AppColors.primary,
                        backgroundColor: Colors.white,
                        onSelected: (_) =>
                            setState(() => _selectedSimCategory = cat),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: Text(
                      'Simulate $_selectedSimCategory In-App Handling',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(40),
                    ),
                    onPressed: () {
                      final data = _sampleEvents[_selectedSimCategory]!;
                      fcmService.simulateNotification(
                        title: data['title']!,
                        body: data['body']!,
                        category: data['category']!,
                        targetId: data['targetId'],
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Simulated "$_selectedSimCategory" triggered. Check inbox & top banner.',
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),

            // Card 6: Diagnostic Activity Logs
            _buildInfoCard(
              title: 'Recent Diagnostic Logs (Non-Sensitive)',
              icon: Icons.receipt_long_rounded,
              children: [
                if (diagnosticData.logs.isEmpty)
                  const Text(
                    'No diagnostic logs captured yet.',
                    style: TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: AppColors.textMuted,
                    ),
                  )
                else
                  Container(
                    height: 180,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: ListView.builder(
                      itemCount: diagnosticData.logs.length,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2.0),
                          child: Text(
                            diagnosticData.logs[index],
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 10,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusHeader(FcmDiagnosticData data) {
    final isHealthy =
        data.isFirebaseInitialized &&
        (data.permissionStatus == 'AUTHORIZED' ||
            data.permissionStatus == 'PROVISIONAL') &&
        data.backendTokenSyncStatus == 'SUCCESS';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isHealthy ? const Color(0xFFECFDF5) : const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isHealthy ? const Color(0xFFA7F3D0) : const Color(0xFFBFDBFE),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isHealthy ? Icons.check_circle_rounded : Icons.info_outline_rounded,
            color: isHealthy
                ? const Color(0xFF059669)
                : const Color(0xFF2563EB),
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isHealthy
                      ? 'Push Notification System Operational'
                      : 'Push Diagnostic Active',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isHealthy
                        ? const Color(0xFF065F46)
                        : const Color(0xFF1E40AF),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isHealthy
                      ? 'Firebase initialized, token synchronized with backend, and channel ready.'
                      : 'Tracing Firebase, permission, channel, and token registration.',
                  style: TextStyle(
                    fontSize: 11,
                    color: isHealthy
                        ? const Color(0xFF047857)
                        : const Color(0xFF1D4ED8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            offset: Offset(0, 2),
            blurRadius: 4,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textNavy,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 18),
          ...children,
        ],
      ),
    );
  }

  Widget _buildKeyValue(String key, String value, {bool? isGood}) {
    Color valColor = AppColors.textNavy;
    if (isGood == true) valColor = const Color(0xFF059669);
    if (isGood == false) valColor = const Color(0xFFDC2626);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              key,
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 5,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: valColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
