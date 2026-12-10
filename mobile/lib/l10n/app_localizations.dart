import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_mr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
    Locale('mr')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Agrinex'**
  String get appTitle;

  /// No description provided for @tabToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tabToday;

  /// No description provided for @tabMyFarm.
  ///
  /// In en, this message translates to:
  /// **'My Farm'**
  String get tabMyFarm;

  /// No description provided for @tabCrops.
  ///
  /// In en, this message translates to:
  /// **'Crops'**
  String get tabCrops;

  /// No description provided for @tabMoney.
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get tabMoney;

  /// No description provided for @tabMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get tabMore;

  /// No description provided for @offlineBanner.
  ///
  /// In en, this message translates to:
  /// **'Offline mode — changes will sync automatically'**
  String get offlineBanner;

  /// No description provided for @waitingToSync.
  ///
  /// In en, this message translates to:
  /// **'Waiting to sync: {count}'**
  String waitingToSync(int count);

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync Now'**
  String get syncNow;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Farmer Login'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your 10-digit mobile number for OTP'**
  String get loginSubtitle;

  /// No description provided for @phoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile Number'**
  String get phoneLabel;

  /// No description provided for @sendOtp.
  ///
  /// In en, this message translates to:
  /// **'Send OTP'**
  String get sendOtp;

  /// No description provided for @enterOtp.
  ///
  /// In en, this message translates to:
  /// **'Enter OTP'**
  String get enterOtp;

  /// No description provided for @verifyOtp.
  ///
  /// In en, this message translates to:
  /// **'Verify & Continue'**
  String get verifyOtp;

  /// No description provided for @privacyConsent.
  ///
  /// In en, this message translates to:
  /// **'I consent to location & crop photo usage for personalized farming advice.'**
  String get privacyConsent;

  /// No description provided for @selectLanguage.
  ///
  /// In en, this message translates to:
  /// **'Select Language'**
  String get selectLanguage;

  /// No description provided for @todayGreeting.
  ///
  /// In en, this message translates to:
  /// **'Namaste, {name}'**
  String todayGreeting(String name);

  /// No description provided for @urgentActionsTitle.
  ///
  /// In en, this message translates to:
  /// **'What To Do Today'**
  String get urgentActionsTitle;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @quickActionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick Actions'**
  String get quickActionsTitle;

  /// No description provided for @scanPlant.
  ///
  /// In en, this message translates to:
  /// **'Scan Plant'**
  String get scanPlant;

  /// No description provided for @logExpense.
  ///
  /// In en, this message translates to:
  /// **'Log Expense'**
  String get logExpense;

  /// No description provided for @logIrrigation.
  ///
  /// In en, this message translates to:
  /// **'I Irrigated'**
  String get logIrrigation;

  /// No description provided for @voiceReadout.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get voiceReadout;

  /// No description provided for @weatherSummary.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Weather'**
  String get weatherSummary;

  /// No description provided for @waterStress.
  ///
  /// In en, this message translates to:
  /// **'Water Stress'**
  String get waterStress;

  /// No description provided for @nextIrrigation.
  ///
  /// In en, this message translates to:
  /// **'Next Irrigation'**
  String get nextIrrigation;

  /// No description provided for @monsoonBanner.
  ///
  /// In en, this message translates to:
  /// **'Monsoon transition mode active: irrigation recommendations reduced.'**
  String get monsoonBanner;

  /// No description provided for @farmProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'My Farm Profile'**
  String get farmProfileTitle;

  /// No description provided for @addFarm.
  ///
  /// In en, this message translates to:
  /// **'Add Farm Plot'**
  String get addFarm;

  /// No description provided for @useGps.
  ///
  /// In en, this message translates to:
  /// **'Use GPS Location'**
  String get useGps;

  /// No description provided for @uploadSoilReport.
  ///
  /// In en, this message translates to:
  /// **'Upload Soil Report'**
  String get uploadSoilReport;

  /// No description provided for @confirmSoilValues.
  ///
  /// In en, this message translates to:
  /// **'Confirm & Save Soil Values'**
  String get confirmSoilValues;

  /// No description provided for @cropPlanningTitle.
  ///
  /// In en, this message translates to:
  /// **'Crop Planning'**
  String get cropPlanningTitle;

  /// No description provided for @smartSowingTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart Sowing Assistant'**
  String get smartSowingTitle;

  /// No description provided for @cropHealthTitle.
  ///
  /// In en, this message translates to:
  /// **'Crop Health Scanner'**
  String get cropHealthTitle;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take Leaf Photo'**
  String get takePhoto;

  /// No description provided for @pickGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from Gallery'**
  String get pickGallery;

  /// No description provided for @consultExpertBadge.
  ///
  /// In en, this message translates to:
  /// **'Low confidence — Ask an agriculture expert'**
  String get consultExpertBadge;

  /// No description provided for @safetyNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Pesticide & Safety Note'**
  String get safetyNoteTitle;

  /// No description provided for @irrigationTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart Irrigation'**
  String get irrigationTitle;

  /// No description provided for @weatherAlertsTitle.
  ///
  /// In en, this message translates to:
  /// **'Weather & Risk Alerts'**
  String get weatherAlertsTitle;

  /// No description provided for @alertPrefsTitle.
  ///
  /// In en, this message translates to:
  /// **'Alert Preferences'**
  String get alertPrefsTitle;

  /// No description provided for @insuranceInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Crop Insurance Info'**
  String get insuranceInfoTitle;

  /// No description provided for @financeTitle.
  ///
  /// In en, this message translates to:
  /// **'Farm Finance'**
  String get financeTitle;

  /// No description provided for @addExpense.
  ///
  /// In en, this message translates to:
  /// **'Add Expense'**
  String get addExpense;

  /// No description provided for @addIncome.
  ///
  /// In en, this message translates to:
  /// **'Add Sale / Income'**
  String get addIncome;

  /// No description provided for @addLabour.
  ///
  /// In en, this message translates to:
  /// **'Add Labour Payment'**
  String get addLabour;

  /// No description provided for @exportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV Report'**
  String get exportCsv;

  /// No description provided for @schemesTitle.
  ///
  /// In en, this message translates to:
  /// **'Government Schemes'**
  String get schemesTitle;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete Account & Data'**
  String get deleteAccount;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get logout;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @noData.
  ///
  /// In en, this message translates to:
  /// **'Nothing recorded yet.'**
  String get noData;

  /// No description provided for @aiAssistantTitle.
  ///
  /// In en, this message translates to:
  /// **'Agrinex AI Assistant'**
  String get aiAssistantTitle;

  /// No description provided for @askAssistantHint.
  ///
  /// In en, this message translates to:
  /// **'Ask anything or speak...'**
  String get askAssistantHint;

  /// No description provided for @remindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Action Reminders'**
  String get remindersTitle;

  /// No description provided for @diseaseNetworkTitle.
  ///
  /// In en, this message translates to:
  /// **'Disease Alert Network'**
  String get diseaseNetworkTitle;

  /// No description provided for @marketplaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Resource Marketplace'**
  String get marketplaceTitle;

  /// No description provided for @harvestTitle.
  ///
  /// In en, this message translates to:
  /// **'Harvest Intelligence'**
  String get harvestTitle;

  /// No description provided for @storageTitle.
  ///
  /// In en, this message translates to:
  /// **'Storage Management'**
  String get storageTitle;

  /// No description provided for @smartSellingTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart Selling'**
  String get smartSellingTitle;

  /// No description provided for @communityTitle.
  ///
  /// In en, this message translates to:
  /// **'Community & Learning'**
  String get communityTitle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'hi', 'mr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
    case 'mr':
      return AppLocalizationsMr();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
