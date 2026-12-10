import 'package:flutter/material.dart';

import '../../../core/config/app_config.dart';

/// Reusable manual soil inputs shared across Farm Profile and Onboarding.
class SoilManualFields extends StatelessWidget {
  const SoilManualFields({
    super.key,
    required this.soilType,
    required this.onSoilTypeChanged,
    required this.previousCropController,
    required this.phController,
    required this.nController,
    required this.pController,
    required this.kController,
    required this.ocController,
    this.soilFieldLabel = 'Soil Type',
    this.previousCropLabel = 'Previous Crop (e.g. Soybean, Onion)',
  });

  final String soilType;
  final ValueChanged<String> onSoilTypeChanged;
  final TextEditingController previousCropController;
  final TextEditingController phController;
  final TextEditingController nController;
  final TextEditingController pController;
  final TextEditingController kController;
  final TextEditingController ocController;
  final String soilFieldLabel;
  final String previousCropLabel;

  @override
  Widget build(BuildContext context) {
    final normalizedSoil = AppConfig.soilTypes.contains(soilType)
        ? soilType
        : AppConfig.soilTypes.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          initialValue: normalizedSoil,
          decoration: InputDecoration(labelText: soilFieldLabel),
          items: AppConfig.soilTypes
              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
              .toList(),
          onChanged: (v) => onSoilTypeChanged(v ?? AppConfig.soilTypes.first),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: previousCropController,
          decoration: InputDecoration(labelText: previousCropLabel),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: phController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'pH (optional)'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: ocController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'OC % (optional)'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: nController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'N (kg/ha)'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: pController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'P (kg/ha)'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: kController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'K (kg/ha)'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
