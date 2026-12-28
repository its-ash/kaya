import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppLang {
  en('en', 'English', 'EN'),
  hi('hi', 'हिन्दी', 'हिं');

  const AppLang(this.code, this.nativeName, this.shortLabel);

  final String code;
  final String nativeName;
  final String shortLabel;

  Locale get locale => Locale(code);

  AppLang get toggled => this == AppLang.en ? AppLang.hi : AppLang.en;

  static AppLang fromCode(String? code) =>
      code == 'hi' ? AppLang.hi : AppLang.en;
}

class LocaleController extends ChangeNotifier {
  LocaleController(this._prefs)
      : _lang = AppLang.fromCode(_prefs.getString(_key));

  static const _key = 'kaya_lang';

  final SharedPreferences _prefs;
  AppLang _lang;

  AppLang get lang => _lang;
  Locale get locale => _lang.locale;

  Future<void> setLang(AppLang next) async {
    if (_lang == next) return;
    _lang = next;
    notifyListeners();
    await _prefs.setString(_key, next.code);
  }

  Future<void> toggle() => setLang(_lang.toggled);
}

class KayaL10n {
  const KayaL10n(this.lang);

  final AppLang lang;

  bool get isHi => lang == AppLang.hi;

  String t(String en, String hi) => isHi ? hi : en;

  String get appName => t('Kaya', 'काया');
  String get tabCheck => t('Body Check', 'शरीर जांच');
  String get tabHistory => t('History', 'इतिहास');
  String get tabGuide => t('Guide', 'गाइड');

  String get frontView => t('Front', 'आगे');
  String get backView => t('Back', 'पीछे');
  String get wholeBodyChip => t('Fever / Skin / Fatigue', 'बुखार / त्वचा / थकान');
  String get wholeBodyShort => t('Whole Body', 'पूरा शरीर');

  String get tapBodyHint => t(
        'Tap where it hurts to zoom in',
        'जहां दर्द या समस्या है, वहां टैप करें',
      );
  String get zoomInstruction => t(
        'Select the exact spot to start narrowing symptoms',
        'लक्षण जांच शुरू करने के लिए सटीक हिस्सा चुनें',
      );
  String get resetZoom => t('Full Body', 'पूरा शरीर');
  String get bodyBreadcrumb => t('Body', 'शरीर');
  String get searchBodyHint => t(
        'Search body part, symptom or issue…',
        'अंग, लक्षण या समस्या खोजें…',
      );

  String get settings => t('Settings', 'सेटिंग्स');
  String get languageHeader => t('Language', 'भाषा');
  String get languageSubtitle => t(
        'Applies across body map, questions and guides',
        'शरीर मानचित्र, प्रश्नों और गाइड पर तुरंत लागू होता है',
      );
  String get privacyHeader => t('Privacy & Data', 'गोपनीयता और डेटा');
  String get offlineNoticeTitle => t('100% On-Device & Private', '100% ऑफलाइन और निजी');
  String get offlineNoticeBody => t(
        'Your symptom checks stay strictly on this phone. No account, no cloud sync, no tracking.',
        'आपकी सभी स्वास्थ्य जांच केवल इसी फोन में सुरक्षित रहती हैं। कोई अकाउंट या क्लाउड ट्रैकिंग नहीं।',
      );
  String get clearHistory => t('Clear check history', 'जांच इतिहास मिटाएं');
  String get clearHistoryConfirmTitle => t('Clear all saved checks?', 'सभी सहेजी गई जांच मिटाएं?');
  String get clearHistoryConfirmBody => t(
        'This permanently deletes all past symptom checks stored on this device.',
        'इससे इस फोन में सहेजे गए सभी पुराने जांच रिकॉर्ड हमेशा के लिए हट जाएंगे।',
      );
  String get clearAction => t('Clear', 'मिटाएं');
  String get cancel => t('Cancel', 'रद्द करें');
  String get historyCleared => t('Check history cleared', 'इतिहास मिटा दिया गया');

  String get backStep => t('Previous step', 'पिछला चरण');
  String get safetyCheckBadge => t('Safety Check', 'सुरक्षा जांच');
  String stepLabel(int current, int total) =>
      isHi ? 'चरण $current / $total' : 'Step $current of $total';

  String get contextTitle => t('How strong & how long?', 'लक्षण कितने तेज और कब से हैं?');
  String get contextSubtitle => t(
        'This helps refine urgency and creates a clear summary for your doctor.',
        'इससे सही देखभाल स्तर तय करने और डॉक्टर के लिए सारांश बनाने में मदद मिलती है।',
      );
  String get intensityLabel => t('Pain / Discomfort Intensity', 'दर्द या परेशानी की तीव्रता');
  String get durationLabel => t('How long have you had this?', 'यह समस्या कब से है?');
  String get seeResultCta => t('View Suggested Issue', 'संभावित समस्या देखें');

  String get mild => t('Mild', 'हल्का');
  String get mildHint => t('Noticeable, daily tasks ok', 'महसूस होता है, काम सामान्य');
  String get moderate => t('Moderate', 'मध्यम');
  String get moderateHint => t('Interferes with focus/rest', 'काम या आराम में बाधा');
  String get severe => t('Severe', 'तेज');
  String get severeHint => t('Hard to tolerate or sleep', 'सहन करना या सोना कठिन');

  String get durHours => t('Today (< 24h)', 'आज से (< 24 घंटे)');
  String get durFewDays => t('2–6 days', '2–6 दिन');
  String get durWeeks => t('1–2 weeks', '1–2 सप्ताह');
  String get durChronic => t('Over 2 weeks', '2 सप्ताह से अधिक');

  String get onsetLabel => t('How did it start?', 'यह कैसे शुरू हुआ?');
  String get onsetSudden => t('Sudden (minutes)', 'अचानक (मिनटों में)');
  String get onsetGradual => t('Gradual build-up', 'धीरे-धीरे बढ़ा');
  String get onsetEpisodic => t('Comes & goes', 'आता-जाता रहता है');
  String get onsetAfterStrain => t('After injury / strain', 'चोट या खिंचाव के बाद');

  String get characterLabel => t('How does it feel?', 'यह कैसा महसूस होता है?');
  String get charSharp => t('Sharp / Stabbing', 'तीखा / चुभने वाला');
  String get charDull => t('Dull / Heavy pressure', 'भारीपन / दबाव');
  String get charBurning => t('Burning / Throbbing', 'जलन / धड़कता दर्द');
  String get charStiff => t('Stiff / Tingling / Numb', 'जकड़न / झुनझुनी');

  String get modifiersLabel => t(
        'Triggers & accompanying signs (select any)',
        'बढ़ाने वाले कारण व अन्य लक्षण (जो लागू हों चुनें)',
      );
  String get modMovement => t('Worse with movement', 'हिलने-डुलने से बढ़ता है');
  String get modBreathing => t('Worse on deep breath', 'गहरी सांस लेने पर बढ़ता है');
  String get modMeals => t('Linked to meals', 'खाने से जुड़ा');
  String get modFever => t('Fever or chills', 'बुखार या ठंड लगना');
  String get modNausea => t('Nausea', 'मतली / जी मिचलाना');
  String get modDizzy => t('Dizziness', 'चक्कर आना');
  String get modRadiating => t('Spreads to nearby area', 'आसपास के हिस्से में फैलता है');

  String get urgencySelfCare => t('Self-Care Usually Helps', 'घरेलू देखभाल उपयोगी');
  String get urgencySeeDoctor => t('See a Doctor Soon', 'जल्द डॉक्टर को दिखाएं');
  String get urgencyUrgent => t('Prompt Medical Care', 'तत्काल चिकित्सा जांच');
  String get urgencyEmergency => t('Seek Emergency Care Now', 'तुरंत इमरजेंसी इलाज लें');

  String get emergencyBannerTitle => t(
        'Do Not Wait — Emergency Signs Detected',
        'इंतजार न करें — आपातकालीन संकेत मिले हैं',
      );
  String get callEmergency => t('Call 112 Emergency', '112 इमरजेंसी कॉल करें');
  String get matchedBecause => t('Why Kaya suggested this', 'काया ने यह सुझाव क्यों दिया');
  String get escalatedNote => t(
        'Care level raised: severe or long-lasting symptoms (>2 weeks) should be evaluated by a doctor.',
        'देखभाल स्तर बढ़ाया गया: तेज या 2 सप्ताह से अधिक समय से बने लक्षणों के लिए डॉक्टर की जांच जरूरी है।',
      );
  String get whatItIs => t('About this issue', 'इस समस्या के बारे में');
  String get whyItHappens => t('Common causes', 'सामान्य कारण');
  String get typicalSymptoms => t('Common signs', 'आम लक्षण');
  String get medicinesTitle => t('Commonly Used Medicines', 'आम उपयोगी दवाइयां');
  String get medicinesSafetyNote => t(
        'Verify exact dose, allergies, pregnancy, and existing conditions with a doctor or pharmacist before taking any medicine.',
        'कोई भी दवा लेने से पहले खुराक, एलर्जी, गर्भावस्था या अन्य बीमारी के बारे में डॉक्टर या फार्मासिस्ट से पुष्टि जरूर करें।',
      );
  String get medTypeOtc => t('OTC / General', 'सामान्य दवा');
  String get medTypeRx => t('Doctor Rx', 'डॉक्टर की सलाह से');
  String get medTypeEmergency => t('Hospital Only', 'केवल अस्पताल');
  String get homeRemediesTitle => t('Homemade Remedies', 'घरेलू नुस्खे');
  String get homeCareTitle => t('Safe self-care & relief', 'सुरक्षित दैनिक देखभाल');
  String get seekCareTitle => t('See a doctor right away if…', 'तुरंत डॉक्टर को दिखाएं यदि…');
  String get recommendedSpecialist => t('Suggested specialist', 'सुझाए गए विशेषज्ञ');
  String get alsoPossible => t('Other possibilities to consider', 'अन्य संभावित स्थितियां');
  String get copyDoctorSummary => t('Copy Doctor Summary', 'डॉक्टर के लिए सारांश कॉपी करें');
  String get copiedLabel => t('Summary Copied', 'सारांश कॉपी हुआ');
  String get newCheck => t('Start New Check', 'नई जांच शुरू करें');
  String get disclaimerTitle => t('Informational Guide Only', 'केवल जानकारी के लिए मार्गदर्शिका');
  String get disclaimerBody => t(
        'Kaya provides educational symptom triage based on a structured decision tree. It is not a medical diagnosis and does not replace a qualified doctor.',
        'काया एक संरचित निर्णय-वृक्ष पर आधारित स्वास्थ्य जानकारी प्रदान करता है। यह चिकित्सीय निदान नहीं है और योग्य डॉक्टर की सलाह का विकल्प नहीं है।',
      );

  String get historyTitle => t('Saved Checks', 'सहेजी गई जांचें');
  String get historyEmptyTitle => t('No symptom checks yet', 'अभी कोई जांच सहेजी नहीं गई');
  String get historyEmptyBody => t(
        'Tap any region on the body map to narrow down symptoms. Completed checks save here automatically.',
        'शरीर के किसी भी हिस्से पर टैप करके जांच शुरू करें। पूरी हुई जांचें यहां अपने आप सहेजी जाएंगी।',
      );
  String get startFirstCheck => t('Check Symptoms', 'जांच शुरू करें');
  String get deleteCheck => t('Remove', 'हटाएं');

  String get guideTitle => t('Body & Issue Guide', 'शरीर और समस्या गाइड');
  String get guideAll => t('All', 'सभी');
  String get noMatchesTitle => t('No matching results', 'कोई परिणाम नहीं मिला');
  String get noMatchesBody => t(
        'Try another body part or symptom keyword in English or Hindi.',
        'अंग्रेजी या हिंदी में किसी अन्य अंग या लक्षण का नाम लिखें।',
      );
  String get regionsHeading => t('Body Regions', 'शरीर के हिस्से');
  String get conditionsHeading => t('Health Conditions', 'स्वास्थ्य समस्याएं');
  String get subPartsCountSuffix => t('areas', 'क्षेत्र');
  String get viewIssueGuide => t('Open Guide', 'विवरण देखें');
  String get checkThisArea => t('Check this area', 'इस हिस्से की जांच करें');
  String get quickRegionsLabel => t('Quick select', 'त्वरित चयन');
}
