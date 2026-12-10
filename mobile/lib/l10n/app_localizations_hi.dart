// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'एग्रीनेक्स';

  @override
  String get tabToday => 'आज';

  @override
  String get tabMyFarm => 'मेरा खेत';

  @override
  String get tabCrops => 'फसलें';

  @override
  String get tabMoney => 'हिसाब';

  @override
  String get tabMore => 'अधिक';

  @override
  String get offlineBanner => 'ऑफ़लाइन मोड — इंटरनेट आने पर डेटा सिंक होगा';

  @override
  String waitingToSync(int count) {
    return 'सिंक बाकी: $count';
  }

  @override
  String get syncNow => 'अभी सिंक करें';

  @override
  String get loginTitle => 'किसान लॉगिन';

  @override
  String get loginSubtitle =>
      'ओटीपी के लिए अपना 10 अंकों का मोबाइल नंबर दर्ज करें';

  @override
  String get phoneLabel => 'मोबाइल नंबर';

  @override
  String get sendOtp => 'ओटीपी भेजें';

  @override
  String get enterOtp => 'ओटीपी दर्ज करें';

  @override
  String get verifyOtp => 'सत्यापित करें';

  @override
  String get privacyConsent =>
      'मैं कृषि सलाह के लिए लोकेशन और फसल फोटो के उपयोग की सहमति देता/देती हूँ।';

  @override
  String get selectLanguage => 'भाषा चुनें';

  @override
  String todayGreeting(String name) {
    return 'नमस्ते, $name';
  }

  @override
  String get urgentActionsTitle => 'आज क्या करें';

  @override
  String get seeAll => 'सभी देखें';

  @override
  String get quickActionsTitle => 'त्वरित कार्य';

  @override
  String get scanPlant => 'पौधा स्कैन';

  @override
  String get logExpense => 'खर्च लिखें';

  @override
  String get logIrrigation => 'सिंचाई दर्ज करें';

  @override
  String get voiceReadout => 'सुनें';

  @override
  String get weatherSummary => 'आज का मौसम';

  @override
  String get waterStress => 'पानी का तनाव';

  @override
  String get nextIrrigation => 'अगली सिंचाई';

  @override
  String get monsoonBanner => 'मानसून सक्रिय: सिंचाई की मात्रा कम की गई है।';

  @override
  String get farmProfileTitle => 'मेरा खेत प्रोफ़ाइल';

  @override
  String get addFarm => 'नया खेत जोड़ें';

  @override
  String get useGps => 'जीपीएस लोकेशन लें';

  @override
  String get uploadSoilReport => 'मिट्टी जांच रिपोर्ट अपलोड करें';

  @override
  String get confirmSoilValues => 'मिट्टी मान सहेजें';

  @override
  String get cropPlanningTitle => 'फसल योजना';

  @override
  String get smartSowingTitle => 'स्मार्ट बुवाई सहायक';

  @override
  String get cropHealthTitle => 'फसल स्वास्थ्य जांच';

  @override
  String get takePhoto => 'पत्ती की फोटो लें';

  @override
  String get pickGallery => 'गैलरी से चुनें';

  @override
  String get consultExpertBadge => 'कम विश्वास — कृषि विशेषज्ञ से सलाह लें';

  @override
  String get safetyNoteTitle => 'सुरक्षा व छिड़काव निर्देश';

  @override
  String get irrigationTitle => 'स्मार्ट सिंचाई';

  @override
  String get weatherAlertsTitle => 'मौसम और जोखिम अलर्ट';

  @override
  String get alertPrefsTitle => 'अलर्ट सेटिंग्स';

  @override
  String get insuranceInfoTitle => 'फसल बीमा जानकारी';

  @override
  String get financeTitle => 'खेत का हिसाब-किताब';

  @override
  String get addExpense => 'खर्च जोड़ें';

  @override
  String get addIncome => 'बिक्री / आय जोड़ें';

  @override
  String get addLabour => 'मजदूरी जोड़ें';

  @override
  String get exportCsv => 'सीएसवी रिपोर्ट निर्यात करें';

  @override
  String get schemesTitle => 'सरकारी योजनाएं';

  @override
  String get privacyPolicy => 'गोपनीयता नीति';

  @override
  String get deleteAccount => 'खाता और डेटा हटाएं';

  @override
  String get logout => 'लॉग आउट';

  @override
  String get retry => 'पुनः प्रयास करें';

  @override
  String get loading => 'लोड हो रहा है...';

  @override
  String get noData => 'अभी कोई रिकॉर्ड नहीं है।';

  @override
  String get aiAssistantTitle => 'एग्रीनेक्स AI सहायक';

  @override
  String get askAssistantHint => 'कुछ भी पूछें या बोलें...';

  @override
  String get remindersTitle => 'कार्य रिमाइंडर';

  @override
  String get diseaseNetworkTitle => 'रोग अलर्ट नेटवर्क';

  @override
  String get marketplaceTitle => 'संसाधन बाज़ार';

  @override
  String get harvestTitle => 'कटाई और उपज अनुमान';

  @override
  String get storageTitle => 'भंडारण प्रबंधन';

  @override
  String get smartSellingTitle => 'स्मार्ट बिक्री व मंडी';

  @override
  String get communityTitle => 'समुदाय और सीख';
}
