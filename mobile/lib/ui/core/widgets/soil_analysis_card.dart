import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../theme/app_theme.dart';

bool isPdfReportPath(String? path) =>
    path != null && path.trim().toLowerCase().endsWith('.pdf');

class ReportFileThumb extends StatelessWidget {
  const ReportFileThumb({
    super.key,
    required this.filePath,
    this.size = 44,
  });

  final String filePath;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (isPdfReportPath(filePath)) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppTheme.vermilion.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.picture_as_pdf, color: AppTheme.vermilion),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.file(
        File(filePath),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          width: size,
          height: size,
          color: AppTheme.bone,
          child: const Icon(Icons.description_outlined,
              color: AppTheme.walnutBrown),
        ),
      ),
    );
  }
}

class SoilAnalysisSection extends StatelessWidget {
  const SoilAnalysisSection({
    super.key,
    required this.soilData,
    this.compact = false,
  });

  final Map<String, dynamic> soilData;
  final bool compact;

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'optimal':
        return AppTheme.emerald;
      case 'low':
      case 'acidic':
      case 'alkaline':
        return AppTheme.vermilion;
      default:
        return AppTheme.amberGlow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final analysis = soilData['analysis'];
    if (analysis is! Map<String, dynamic>) {
      return const SizedBox.shrink();
    }
    final nutrientsRaw = analysis['nutrients'];
    final nutrients = nutrientsRaw is Map<String, dynamic>
        ? nutrientsRaw
        : const <String, dynamic>{};
    final summary = (analysis['summary'] ?? soilData['analysis_summary'] ?? '')
        .toString()
        .trim();
    final recsRaw = analysis['recommendations'];
    final recs = recsRaw is List
        ? recsRaw
            .map((e) => e.toString())
            .where((s) => s.trim().isNotEmpty)
            .toList()
        : const <String>[];

    if (nutrients.isEmpty && summary.isEmpty && recs.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (nutrients.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: nutrients.entries.map((entry) {
              final info = entry.value is Map<String, dynamic>
                  ? entry.value as Map<String, dynamic>
                  : const <String, dynamic>{};
              final status = (info['status'] ?? '').toString();
              final pct = info['percent'];
              final color = _statusColor(status);
              final label =
                  '${entry.key.toUpperCase()}: $status${pct != null ? ' ($pct%)' : ''}';
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: color.withValues(alpha: 0.35)),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
        if (summary.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            summary,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.bottleGreen,
            ),
          ),
        ],
        if (!compact && recs.isNotEmpty) ...[
          const SizedBox(height: 6),
          ...recs.take(3).map(
                (tip) => Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• ',
                          style: TextStyle(
                              color: AppTheme.emerald,
                              fontWeight: FontWeight.w900)),
                      Expanded(
                        child: Text(
                          tip,
                          style: const TextStyle(
                              fontSize: 11.5, color: AppTheme.walnutBrown),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ],
    );
  }
}

class ReportPreviewTile extends StatelessWidget {
  const ReportPreviewTile({
    super.key,
    required this.filePath,
    required this.subtitle,
    this.onRemove,
  });

  final String filePath;
  final String subtitle;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final fileName = p.basename(filePath);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.emerald.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.emerald.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          ReportFileThumb(filePath: filePath, size: 42),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isPdfReportPath(filePath)
                      ? 'Verified PDF: $fileName'
                      : 'Verified Soil Report',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.emerald,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.bottleGreen,
                  ),
                ),
              ],
            ),
          ),
          if (onRemove != null)
            IconButton(
              icon: const Icon(Icons.close,
                  size: 18, color: AppTheme.walnutBrown),
              onPressed: onRemove,
            ),
        ],
      ),
    );
  }
}
