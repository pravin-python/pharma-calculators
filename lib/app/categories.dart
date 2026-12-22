import 'package:flutter/material.dart';

/// A home-page category (chip + section + rail icon).
class CalcCategory {
  const CalcCategory(this.chip, this.title, this.icon, this.color);

  /// Short label on the filter chip; also the value of `CalculatorEntry.category`.
  final String chip;

  /// Section heading on the home page.
  final String title;
  final IconData icon;
  final Color color;
}

const List<CalcCategory> categories = [
  CalcCategory('Validation Calcs', 'Statistical and Method Validation Calculations', Icons.show_chart, Color(0xFF0F766E)),
  CalcCategory('Validation Protocol Design', 'Validation Protocol Design', Icons.construction, Color(0xFF2563EB)),
  CalcCategory('ICH', 'ICH impurity limits', Icons.verified_user_outlined, Color(0xFFBE185D)),
  CalcCategory('Dissolution', 'Dissolution & release', Icons.water_drop_outlined, Color(0xFF0E7490)),
  CalcCategory('Assay, CU & RS', 'Assay, CU, RS & OVI', Icons.science_outlined, Color(0xFFC2410C)),
  CalcCategory('Utilities', 'Preparation & utilities', Icons.biotech_outlined, Color(0xFF4D7C0F)),
  CalcCategory('Stability', 'Advanced stability', Icons.history, Color(0xFF7C3AED)),
  CalcCategory('Physical', 'Physical testing', Icons.medical_services_outlined, Color(0xFFB45309)),
];

CalcCategory categoryByChip(String chip) => categories.firstWhere((c) => c.chip == chip, orElse: () => categories.first);
