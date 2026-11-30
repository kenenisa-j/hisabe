import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../settings/presentation/widgets/delete_account_dialog.dart';
import '../../../transactions/data/transaction_repository.dart';

class DataManagementScreen extends ConsumerStatefulWidget {
  const DataManagementScreen({super.key});

  @override
  ConsumerState<DataManagementScreen> createState() =>
      _DataManagementScreenState();
}

class _DataManagementScreenState extends ConsumerState<DataManagementScreen> {
  bool _isExporting = false;

  Future<void> _handleExportCsv() async {
    setState(() => _isExporting = true);
    try {
      String csvData = '';
      try {
        final apiClient = ref.read(apiClientProvider);
        final response = await apiClient.get(
          '/reports/export-csv',
          options: Options(responseType: ResponseType.plain),
        );
        csvData = response.toString();
      } catch (_) {
        // Fallback: Generate CSV from local transactions database
        final txRepo = ref.read(transactionRepositoryProvider);
        final txs = await txRepo.getTransactions(limit: 500);
        final buffer = StringBuffer();
        buffer.writeln('Date,Type,Amount (ETB),Account,Category,Description');
        for (final t in txs) {
          final dateStr = t.transactionDate.toIso8601String().split('T').first;
          final desc = (t.note ?? '').replaceAll('"', '""');
          buffer.writeln('$dateStr,${t.type},${t.amount},${t.accountId},${t.categoryName},"$desc"');
        }
        csvData = buffer.toString();
      }

      // Save CSV to device storage (Downloads or App Documents directory)
      final dir = await getApplicationDocumentsDirectory();
      final dateStr = DateTime.now().toIso8601String().split('T').first;
      final file = File('${dir.path}/Hisabe_Financial_Records_$dateStr.csv');
      await file.writeAsString(csvData, flush: true);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Records exported (${file.path.split(Platform.pathSeparator).last})'),
            backgroundColor: AppColors.income,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('CSV export failed. Please try again.'),
            backgroundColor: AppColors.expense,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _handleDeleteAccount(BuildContext context) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const DeleteAccountDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Privacy & Data Management',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20.0),
          children: [
            const Text(
              'Data Export & Backup',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: ListTile(
                leading: const Icon(
                  Icons.download_rounded,
                  color: AppColors.primary,
                ),
                title: const Text(
                  'Export Financial Records (CSV)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
                subtitle: const Text(
                  'Download all transactions, accounts, and budgets',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                trailing: _isExporting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      )
                    : const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textSecondary,
                      ),
                onTap: _isExporting ? null : _handleExportCsv,
              ),
            ),
            const SizedBox(height: 24),

            const Text(
              'Danger Zone',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.expense,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.expense.withValues(alpha: 0.3),
                ),
              ),
              child: ListTile(
                leading: const Icon(
                  Icons.delete_forever_rounded,
                  color: AppColors.expense,
                ),
                title: const Text(
                  'Delete Account & Data',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.expense,
                  ),
                ),
                subtitle: const Text(
                  'Permanently remove your account and all associated data',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary,
                ),
                onTap: () => _handleDeleteAccount(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
