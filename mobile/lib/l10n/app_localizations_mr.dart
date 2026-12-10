// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Marathi (`mr`).
class AppLocalizationsMr extends AppLocalizations {
  AppLocalizationsMr([String locale = 'mr']) : super(locale);

  @override
  String get appTitle => 'एग्रीनेक्स';

  @override
  String get tabToday => 'आज';

  @override
  String get tabMyFarm => 'माझे शेत';

  @override
  String get tabCrops => 'पिके';

  @override
  String get tabMoney => 'हिशोब';

  @override
  String get tabMore => 'अधिक';

  @override
  String get offlineBanner => 'ऑफलाइन मोड — इंटरनेट आल्यावर डेटा सिंक होईल';

  @override
  String waitingToSync(int count) {
    return 'सिंक बाकी: $count';
  }

  @override
  String get syncNow => 'आता सिंक करा';

  @override
  String get loginTitle => 'शेतकरी लॉगिन';

  @override
  String get loginSubtitle => 'ओटीपीसाठी तुमचा १० अंकी मोबाईल नंबर टाका';

  @override
  String get phoneLabel => 'मोबाईल नंबर';

  @override
  String get sendOtp => 'ओटीपी पाठवा';

  @override
  String get enterOtp => 'ओटीपी टाका';

  @override
  String get verifyOtp => 'पडताळणी करा';

  @override
  String get privacyConsent =>
      'शेती सल्ल्यासाठी लोकेशन आणि पिकांचे फोटो वापरण्यास माझी संमती आहे.';

  @override
  String get selectLanguage => 'भाषा निवडा';

  @override
  String todayGreeting(String name) {
    return 'नमस्कार, $name';
  }

  @override
  String get urgentActionsTitle => 'आज काय करावे';

  @override
  String get seeAll => 'सर्व पहा';

  @override
  String get quickActionsTitle => 'त्वरित कृती';

  @override
  String get scanPlant => 'रोप स्कॅन';

  @override
  String get logExpense => 'खर्च नोंदवा';

  @override
  String get logIrrigation => 'पाणी दिले नोंदवा';

  @override
  String get voiceReadout => 'ऐका';

  @override
  String get weatherSummary => 'आजचे हवामान';

  @override
  String get waterStress => 'पाण्याचा ताण';

  @override
  String get nextIrrigation => 'पुढील सिंचन';

  @override
  String get monsoonBanner => 'पावसाळी स्थिती: सिंचनाची शिफारस कमी केली आहे.';

  @override
  String get farmProfileTitle => 'माझ्या शेताची माहिती';

  @override
  String get addFarm => 'नवीन शेत जोडा';

  @override
  String get useGps => 'जीपीएस लोकेशन घ्या';

  @override
  String get uploadSoilReport => 'माती परीक्षण अहवाल अपलोड करा';

  @override
  String get confirmSoilValues => 'मातीची माहिती जतन करा';

  @override
  String get cropPlanningTitle => 'पीक नियोजन';

  @override
  String get smartSowingTitle => 'स्मार्ट पेरणी सहाय्यक';

  @override
  String get cropHealthTitle => 'पीक आरोग्य तपासणी';

  @override
  String get takePhoto => 'पानाचा फोटो काढा';

  @override
  String get pickGallery => 'गॅलरीतून निवडा';

  @override
  String get consultExpertBadge => 'कमी खात्री — कृषी तज्ज्ञांचा सल्ला घ्या';

  @override
  String get safetyNoteTitle => 'कीटकनाशक व सुरक्षा सूचना';

  @override
  String get irrigationTitle => 'स्मार्ट सिंचन';

  @override
  String get weatherAlertsTitle => 'हवामान व धोका सूचना';

  @override
  String get alertPrefsTitle => 'सूचना सेटिंग्ज';

  @override
  String get insuranceInfoTitle => 'पीक विमा माहिती';

  @override
  String get financeTitle => 'शेतीचा हिशोब';

  @override
  String get addExpense => 'खर्च जोडा';

  @override
  String get addIncome => 'उत्पन्न / विक्री जोडा';

  @override
  String get addLabour => 'मजुरी जोडा';

  @override
  String get exportCsv => 'CSV अहवाल डाउनलोड करा';

  @override
  String get schemesTitle => 'सरकारी योजना';

  @override
  String get privacyPolicy => 'गोपनीयता धोरण';

  @override
  String get deleteAccount => 'खाते आणि डेटा हटवा';

  @override
  String get logout => 'बाहेर पडा';

  @override
  String get retry => 'पुन्हा प्रयत्न करा';

  @override
  String get loading => 'लोड होत आहे...';

  @override
  String get noData => 'अद्याप कोणतीही नोंद नाही.';

  @override
  String get aiAssistantTitle => 'एग्रीनेक्स AI मदतनीस';

  @override
  String get askAssistantHint => 'काहीही विचारा किंवा बोला...';

  @override
  String get remindersTitle => 'कामांचे रिमाइंडर';

  @override
  String get diseaseNetworkTitle => 'रोग सूचना नेटवर्क';

  @override
  String get marketplaceTitle => 'साधन व मजूर बाजार';

  @override
  String get harvestTitle => 'कापणी व उत्पन्न अंदाज';

  @override
  String get storageTitle => 'साठवणूक व्यवस्थापन';

  @override
  String get smartSellingTitle => 'स्मार्ट विक्री व मंडी';

  @override
  String get communityTitle => 'शेतकरी समुदाय व शिक्षण';
}
