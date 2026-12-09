import 'package:flutter/material.dart';

import '../shared/theme/app_theme.dart';
import '../shared/widgets/app_card.dart';
import '../shared/widgets/section_header.dart';
import 'wallet_view_model.dart';

/// UI-04. Dibuka dari coin chip di app bar (lihat INTEGRATION_B.md).
/// Hanya mengenal satu ViewModel (NFR-ARS-02).
class WalletScreen extends StatelessWidget {
  final WalletViewModel viewModel;

  const WalletScreen({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final textTheme = Theme.of(context).textTheme;
        final transactions = viewModel.transactions;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Dompet'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Text(
                    'Jam ke ${viewModel.currentHour}',
                    style: AppTheme.monoSmall,
                  ),
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              AppCard(
                child: Row(
                  children: [
                    const Icon(
                      Icons.monetization_on_rounded,
                      size: 36,
                      color: AppColors.coinAmber,
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Saldo',
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          '${viewModel.balance} Koin',
                          style: textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const SectionHeader(
                title: 'Riwayat Transaksi',
                subtitle: '20 transaksi terbaru',
              ),
              const SizedBox(height: 12),
              if (!viewModel.hasTransactions)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Belum ada transaksi.'),
                )
              else
                for (final tx in transactions) ...[
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 64,
                          child: Text(
                            'Jam ke ${tx.hour}',
                            style: AppTheme.monoSmall.copyWith(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        Expanded(child: Text(tx.description)),
                        Text(
                          tx.formattedAmount,
                          style: AppTheme.monoSmall.copyWith(
                            color: tx.isIncome
                                ? AppColors.primary
                                : AppColors.error,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
            ],
          ),
        );
      },
    );
  }
}

