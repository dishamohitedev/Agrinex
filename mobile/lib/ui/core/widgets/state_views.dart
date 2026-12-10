import 'package:flutter/material.dart';
import 'package:beej2bazaar_mobile/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/offline_sync_repository.dart';
import '../theme/app_theme.dart';

class OfflineStatusBanner extends StatelessWidget {
  const OfflineStatusBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final sync = context.watch<OfflineSyncRepository>();

    if (sync.isOnline && sync.pendingCount == 0) {
      return const SizedBox.shrink();
    }

    final isPendingOnly = sync.isOnline;
    return Container(
      width: double.infinity,
      color: isPendingOnly
          ? AppTheme.bone
          : AppTheme.vermilion.withValues(alpha: 0.12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                isPendingOnly ? Icons.cloud_upload_outlined : Icons.cloud_off,
                size: 18,
                color: isPendingOnly ? AppTheme.amberGlow : AppTheme.vermilion,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isPendingOnly
                      ? l10n.waitingToSync(sync.pendingCount)
                      : l10n.offlineBanner,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isPendingOnly
                        ? AppTheme.walnutBrown
                        : AppTheme.vermilion,
                  ),
                ),
              ),
              if (sync.pendingCount > 0) ...[
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.tangerine,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 32),
                  ),
                  onPressed: sync.isSyncing ? null : () => sync.syncPending(),
                  child: sync.isSyncing
                      ? const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: AppTheme.tangerine),
                            ),
                            SizedBox(width: 6),
                            Text('Syncing...',
                                style: TextStyle(fontWeight: FontWeight.w800)),
                          ],
                        )
                      : Text(l10n.syncNow,
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.walnutBrown,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: const Size(0, 32),
                  ),
                  onPressed:
                      sync.isSyncing ? null : () => sync.clearPendingQueue(),
                  child: const Text('Clear',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ],
            ],
          ),
          if (sync.lastSyncError != null && sync.lastSyncError!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 26, top: 2),
              child: Text(
                sync.lastSyncError!,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.vermilion,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class AsyncStateView extends StatelessWidget {
  const AsyncStateView({
    super.key,
    required this.isLoading,
    required this.error,
    required this.onRetry,
    required this.child,
    this.isEmpty = false,
    this.emptyMessage,
  });

  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;
  final Widget child;
  final bool isEmpty;
  final String? emptyMessage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (isLoading) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppTheme.emerald),
              const SizedBox(height: 12),
              Text(l10n.loading),
            ],
          ),
        ),
      );
    }
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline,
                  size: 42, color: AppTheme.vermilion),
              const SizedBox(height: 8),
              Text(error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.tangerine),
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: Text(l10n.retry),
              ),
            ],
          ),
        ),
      );
    }
    if (isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(emptyMessage ?? l10n.noData, textAlign: TextAlign.center),
        ),
      );
    }
    return child;
  }
}
