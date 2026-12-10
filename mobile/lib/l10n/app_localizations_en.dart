// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Agrinex';

  @override
  String get tabToday => 'Today';

  @override
  String get tabMyFarm => 'My Farm';

  @override
  String get tabCrops => 'Crops';

  @override
  String get tabMoney => 'Money';

  @override
  String get tabMore => 'More';

  @override
  String get offlineBanner => 'Offline mode — changes will sync automatically';

  @override
  String waitingToSync(int count) {
    return 'Waiting to sync: $count';
  }

  @override
  String get syncNow => 'Sync Now';

  @override
  String get loginTitle => 'Farmer Login';

  @override
  String get loginSubtitle => 'Enter your 10-digit mobile number for OTP';

  @override
  String get phoneLabel => 'Mobile Number';

  @override
  String get sendOtp => 'Send OTP';

  @override
  String get enterOtp => 'Enter OTP';

  @override
  String get verifyOtp => 'Verify & Continue';

  @override
  String get privacyConsent =>
      'I consent to location & crop photo usage for personalized farming advice.';

  @override
  String get selectLanguage => 'Select Language';

  @override
  String todayGreeting(String name) {
    return 'Namaste, $name';
  }

  @override
  String get urgentActionsTitle => 'What To Do Today';

  @override
  String get seeAll => 'See all';

  @override
  String get quickActionsTitle => 'Quick Actions';

  @override
  String get scanPlant => 'Scan Plant';

  @override
  String get logExpense => 'Log Expense';

  @override
  String get logIrrigation => 'I Irrigated';

  @override
  String get voiceReadout => 'Listen';

  @override
  String get weatherSummary => 'Today\'s Weather';

  @override
  String get waterStress => 'Water Stress';

  @override
  String get nextIrrigation => 'Next Irrigation';

  @override
  String get monsoonBanner =>
      'Monsoon transition mode active: irrigation recommendations reduced.';

  @override
  String get farmProfileTitle => 'My Farm Profile';

  @override
  String get addFarm => 'Add Farm Plot';

  @override
  String get useGps => 'Use GPS Location';

  @override
  String get uploadSoilReport => 'Upload Soil Report';

  @override
  String get confirmSoilValues => 'Confirm & Save Soil Values';

  @override
  String get cropPlanningTitle => 'Crop Planning';

  @override
  String get smartSowingTitle => 'Smart Sowing Assistant';

  @override
  String get cropHealthTitle => 'Crop Health Scanner';

  @override
  String get takePhoto => 'Take Leaf Photo';

  @override
  String get pickGallery => 'Choose from Gallery';

  @override
  String get consultExpertBadge => 'Low confidence — Ask an agriculture expert';

  @override
  String get safetyNoteTitle => 'Pesticide & Safety Note';

  @override
  String get irrigationTitle => 'Smart Irrigation';

  @override
  String get weatherAlertsTitle => 'Weather & Risk Alerts';

  @override
  String get alertPrefsTitle => 'Alert Preferences';

  @override
  String get insuranceInfoTitle => 'Crop Insurance Info';

  @override
  String get financeTitle => 'Farm Finance';

  @override
  String get addExpense => 'Add Expense';

  @override
  String get addIncome => 'Add Sale / Income';

  @override
  String get addLabour => 'Add Labour Payment';

  @override
  String get exportCsv => 'Export CSV Report';

  @override
  String get schemesTitle => 'Government Schemes';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get deleteAccount => 'Delete Account & Data';

  @override
  String get logout => 'Log Out';

  @override
  String get retry => 'Retry';

  @override
  String get loading => 'Loading...';

  @override
  String get noData => 'Nothing recorded yet.';

  @override
  String get aiAssistantTitle => 'Agrinex AI Assistant';

  @override
  String get askAssistantHint => 'Ask anything or speak...';

  @override
  String get remindersTitle => 'Action Reminders';

  @override
  String get diseaseNetworkTitle => 'Disease Alert Network';

  @override
  String get marketplaceTitle => 'Resource Marketplace';

  @override
  String get harvestTitle => 'Harvest Intelligence';

  @override
  String get storageTitle => 'Storage Management';

  @override
  String get smartSellingTitle => 'Smart Selling';

  @override
  String get communityTitle => 'Community & Learning';
}
