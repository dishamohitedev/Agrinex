import 'package:flutter/material.dart';
import 'package:beej2bazaar_mobile/l10n/app_localizations.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/soil_analysis_card.dart';

class FarmPlotCard extends StatelessWidget {
  const FarmPlotCard({
    super.key,
    required this.farm,
    required this.soil,
    required this.hasReport,
    required this.isUploading,
    required this.anyUploading,
    required this.onViewReport,
    required this.onEditReport,
    required this.onUploadReport,
    required this.onEditSoil,
  });

  final Map<String, dynamic> farm;
  final Map<String, dynamic>? soil;
  final bool hasReport;
  final bool isUploading;
  final bool anyUploading;
  final VoidCallback onViewReport;
  final VoidCallback onEditReport;
  final VoidCallback onUploadReport;
  final VoidCallback onEditSoil;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        (farm['name'] ?? 'Farm').toString(),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    Chip(
                      label: Text('${farm['area_value']} ${farm['area_unit']}'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${farm['village'] ?? ''} ${farm['district'] ?? ''}, ${farm['state'] ?? ''}',
                ),
                Text(
                  'Water: ${farm['water_source']} • Method: ${farm['irrigation_method']}',
                ),
                const SizedBox(height: 12),
                if (hasReport)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: anyUploading ? null : onViewReport,
                          icon: const Icon(Icons.visibility_outlined),
                          label: const Text('View Report'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: anyUploading ? null : onEditReport,
                          icon: isUploading
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppTheme.pureWhite,
                                  ),
                                )
                              : const Icon(Icons.edit_outlined),
                          label: Text(
                            isUploading ? 'Uploading...' : 'Edit Report',
                          ),
                        ),
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: anyUploading ? null : onUploadReport,
                          icon: isUploading
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.upload_file),
                          label: Text(
                            isUploading
                                ? 'Uploading...'
                                : l10n.uploadSoilReport,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: anyUploading ? null : onEditSoil,
                          child: const Text('Edit Soil'),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        if (soil != null)
          Card(
            color: AppTheme.bone,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: hasReport ? onViewReport : onEditSoil,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.terrain, color: AppTheme.walnutBrown),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Soil Profile (${soil!['soil_type'] ?? 'Black'})',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.walnutBrown,
                            ),
                          ),
                        ),
                        if (hasReport)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.emerald.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle,
                                  size: 13,
                                  color: AppTheme.emerald,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Report Uploaded',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.emerald,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'pH: ${soil!['ph'] ?? '--'} | N: ${soil!['n'] ?? '--'} | P: ${soil!['p'] ?? '--'} | K: ${soil!['k'] ?? '--'} | OC: ${soil!['oc'] ?? '--'}%',
                      style: const TextStyle(
                        color: AppTheme.bottleGreen,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SoilAnalysisSection(soilData: soil!),
                    if (soil!['ph'] == null &&
                        soil!['n'] == null &&
                        soil!['p'] == null &&
                        soil!['k'] == null &&
                        soil!['oc'] == null) ...[
                      const SizedBox(height: 6),
                      const Text(
                        'Tap here to enter pH, N, P, K & OC values manually',
                        style: TextStyle(
                          color: AppTheme.amberGlow,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    if ((soil!['previous_crop'] ?? '')
                        .toString()
                        .isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Previous Crop: ${soil!['previous_crop']}',
                        style: const TextStyle(
                          color: AppTheme.walnutBrown,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
      ],
    );
  }
}
