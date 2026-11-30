import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_client.dart';
import '../network/api_endpoints.dart';
import '../storage/token_storage.dart';
import 'sync_engine.dart';
import 'sync_provider.dart';

class SyncStatusBadge extends ConsumerWidget {
  const SyncStatusBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(syncProvider);

    IconData icon;
    Color iconColor;
    String label;
    bool isSpinning = false;
    bool isOfflineOrFailed = false;

    switch (syncState.status) {
      case SyncStatusState.syncing:
        icon = Icons.sync_rounded;
        iconColor = Colors.white;
        label = 'Syncing...';
        isSpinning = true;
        break;
      case SyncStatusState.pending:
        icon = Icons.cloud_upload_outlined;
        iconColor = const Color(0xFFFBBF24); // Warm Amber
        label = syncState.pendingCount > 0
            ? 'Pending Sync (${syncState.pendingCount}) • Tap to sync'
            : 'Pending Sync • Tap to sync';
        break;
      case SyncStatusState.failed:
        isOfflineOrFailed = true;
        final error = syncState.errorMessage?.toLowerCase() ?? '';
        final isOffline = error.contains('unreachable') ||
            error.contains('timed out') ||
            error.contains('connection') ||
            error.contains('connect') ||
            error.contains('network') ||
            error.contains('lookup');
        if (isOffline) {
          icon = Icons.cloud_queue_rounded;
          iconColor = const Color(0xFFFBBF24); // Warm Amber
          label = syncState.pendingCount > 0
              ? 'Offline (${syncState.pendingCount} saved) • Tap to configure'
              : 'Offline Mode • Tap to configure';
        } else {
          icon = Icons.sync_problem_rounded;
          iconColor = const Color(0xFFF87171); // Soft Red
          label = 'Sync Error • Tap to retry';
        }
        break;
      case SyncStatusState.synced:
        icon = Icons.cloud_done_outlined;
        iconColor = const Color(0xFF34D399); // Soft Emerald Green
        label = 'Synced • Tap to sync';
        break;
    }

    return GestureDetector(
      onTap: () async {
        if (syncState.status == SyncStatusState.syncing) return;

        // If currently offline or failed, open Server Settings sheet
        if (isOfflineOrFailed) {
          _showServerSettingsSheet(context, ref);
          return;
        }

        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Starting synchronization...'),
            duration: Duration(seconds: 1),
          ),
        );

        final result = await ref.read(syncProvider.notifier).syncNow();

        if (context.mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          if (result.isSuccess) {
            final pushed = result.pushedCount;
            final pulled = result.pulledCount;
            final message = (pushed > 0 || pulled > 0)
                ? 'Sync complete ($pushed uploaded, $pulled downloaded)'
                : 'All financial data is up to date';

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(message),
                backgroundColor: const Color(0xFF059669),
                duration: const Duration(seconds: 2),
              ),
            );
          } else {
            // When sync fails, show snackbar with option to open server settings
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(result.error ?? 'Sync encountered an error'),
                backgroundColor: const Color(0xFFDC2626),
                duration: const Duration(seconds: 4),
                action: SnackBarAction(
                  label: 'Settings',
                  textColor: Colors.white,
                  onPressed: () => _showServerSettingsSheet(context, ref),
                ),
              ),
            );
          }
        }
      },
      onLongPress: () => _showServerSettingsSheet(context, ref),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: iconColor.withValues(alpha: 0.35),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            isSpinning
                ? const SizedBox(
                    width: 13,
                    height: 13,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white70),
                    ),
                  )
                : Icon(icon, size: 14, color: iconColor),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: Colors.white,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showServerSettingsSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _ServerSettingsModal(ref: ref),
    );
  }
}

class _ServerSettingsModal extends StatefulWidget {
  final WidgetRef ref;

  const _ServerSettingsModal({required this.ref});

  @override
  State<_ServerSettingsModal> createState() => _ServerSettingsModalState();
}

class _ServerSettingsModalState extends State<_ServerSettingsModal> {
  late TextEditingController _urlController;
  bool _isTesting = false;
  String? _testResult;
  bool _testSuccess = false;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: ApiEndpoints.baseUrl);
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    setState(() {
      _isTesting = true;
      _testResult = null;
    });

    final targetUrl = _urlController.text.trim();
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 4),
        receiveTimeout: const Duration(seconds: 4),
      ),
    );

    try {
      final res = await dio.get(targetUrl);
      if (mounted) {
        setState(() {
          _isTesting = false;
          _testSuccess = true;
          _testResult = 'Connected successfully! (HTTP ${res.statusCode})';
        });
      }
    } on DioException catch (e) {
      if (mounted) {
        setState(() {
          _isTesting = false;
          // HTTP 401 or 404 still means the server is reachable and responding
          if (e.response != null) {
            _testSuccess = true;
            _testResult = 'Server responded! (HTTP ${e.response?.statusCode})';
          } else {
            _testSuccess = false;
            _testResult =
                'Server is currently unreachable.\n'
                '• Your data is safely saved locally on this device.\n'
                '• It will automatically synchronize in the background when connected.';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isTesting = false;
          _testSuccess = false;
          _testResult = 'Connection error: $e';
        });
      }
    }
  }

  Future<void> _saveAndSync() async {
    final newUrl = _urlController.text.trim();
    if (newUrl.isEmpty) return;

    ApiEndpoints.setCustomBaseUrl(newUrl);
    widget.ref.read(apiClientProvider).updateBaseUrl(newUrl);

    final storage = TokenStorage();
    await storage.write('custom_api_base_url', newUrl);

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Connecting and synchronizing in background...'),
          backgroundColor: Color(0xFF059669),
        ),
      );
      widget.ref.read(syncProvider.notifier).syncNow();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Row(
            children: [
              Icon(Icons.dns_rounded, color: Color(0xFF0D5C3A), size: 22),
              SizedBox(width: 8),
              Text(
                'Server Connection',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Configure your backend server URL to synchronize transactions and accounts.',
            style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 16),

          // URL Text Field
          TextField(
            controller: _urlController,
            decoration: InputDecoration(
              labelText: 'API Base URL',
              hintText: 'http://10.16.206.11:3000/api/v1',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
            style: const TextStyle(fontSize: 13, fontFamily: 'monospace'),
          ),
          const SizedBox(height: 10),

          // Quick Preset Buttons
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ActionChip(
                avatar: const Icon(Icons.usb_rounded, size: 16),
                label: const Text('USB: localhost:3000', style: TextStyle(fontSize: 11)),
                onPressed: () {
                  _urlController.text = 'http://localhost:3000/api/v1';
                  setState(() {});
                },
              ),
              ActionChip(
                avatar: const Icon(Icons.wifi_rounded, size: 16),
                label: const Text('Wi-Fi: 10.16.206.11:3000', style: TextStyle(fontSize: 11)),
                onPressed: () {
                  _urlController.text = 'http://10.16.206.11:3000/api/v1';
                  setState(() {});
                },
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Diagnostic Test Result Box
          if (_testResult != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _testSuccess ? const Color(0xFFF0FDF4) : const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _testSuccess ? const Color(0xFFBBF7D0) : const Color(0xFFFECACA),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    _testSuccess ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                    color: _testSuccess ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _testResult!,
                      style: TextStyle(
                        fontSize: 12,
                        color: _testSuccess ? const Color(0xFF15803D) : const Color(0xFF991B1B),
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Action Buttons: Test Connection & Save
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: _isTesting
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.network_check_rounded, size: 18),
                  label: Text(_isTesting ? 'Testing...' : 'Test Ping'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _isTesting ? null : _testConnection,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.save_rounded, color: Colors.white, size: 18),
                  label: const Text('Save & Sync', style: TextStyle(color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0D5C3A),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _saveAndSync,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
