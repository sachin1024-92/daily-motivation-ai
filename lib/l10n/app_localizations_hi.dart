// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get navHome => 'होम';

  @override
  String get navHabits => 'आदतें';

  @override
  String get navFocus => 'फ़ोकस';

  @override
  String get navChat => 'AI चैट';

  @override
  String get settingsTitle => 'सेटिंग्स';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get add => 'जोड़ें';

  @override
  String get close => 'बंद करें';

  @override
  String get greetingMorning => 'सुप्रभात';

  @override
  String get greetingAfternoon => 'नमस्कार';

  @override
  String get greetingEvening => 'शुभ संध्या';

  @override
  String get homeTagline => 'हर दिन, छोटे क़दम।';

  @override
  String get quoteOfTheDay => 'आज का सुविचार';

  @override
  String get shareQuote => 'सुविचार शेयर करें';

  @override
  String shareQuoteText(String quote, String author, String url) {
    return '“$quote” — $author\n\nMomentum ऐप से: $url';
  }

  @override
  String get shareFailed => 'शेयर नहीं खुल सका।';

  @override
  String get todaysFocus => 'आज का फ़ोकस';

  @override
  String homeNextHabit(String title) {
    return 'अगला: $title';
  }

  @override
  String get homeAllDone => 'आज की सभी आदतें पूरी। शाबाश!';

  @override
  String get homeNoHabits => 'शुरू करने के लिए अपनी पहली आदत जोड़िए।';

  @override
  String homeFocusHint(int minutes) {
    return 'फिर अपने सबसे ज़रूरी काम पर $minutes मिनट का एक फ़ोकस सत्र।';
  }

  @override
  String get yourProgress => 'आपकी प्रगति';

  @override
  String get statBestStreak => 'सबसे लंबी स्ट्रीक';

  @override
  String get statHabitsToday => 'आज की आदतें';

  @override
  String get statFocusToday => 'आज का फ़ोकस';

  @override
  String dayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन',
    );
    return '$_temp0';
  }

  @override
  String sessionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count सत्र',
    );
    return '$_temp0';
  }

  @override
  String get habitsTitle => 'मेरी आदतें';

  @override
  String get newHabit => 'नई आदत';

  @override
  String get habitTitleHint => 'आदत का नाम';

  @override
  String get habitDescriptionHint => 'विवरण (वैकल्पिक)';

  @override
  String get habitsEmpty => 'अभी कोई आदत नहीं है। जोड़ने के लिए + दबाइए।';

  @override
  String habitDeleted(String title) {
    return '\"$title\" हटा दी गई';
  }

  @override
  String get undo => 'वापस लाएँ';

  @override
  String get shareStreak => 'स्ट्रीक शेयर करें';

  @override
  String shareStreakText(int count, String title, String url) {
    return '\"$title\" की मेरी $count दिन की स्ट्रीक चल रही है 🔥\n\nMomentum ऐप से: $url';
  }

  @override
  String get defaultHabit1Title => 'सुबह का ध्यान';

  @override
  String get defaultHabit1Description => '10 मिनट शांत बैठना';

  @override
  String get defaultHabit2Title => '20 पन्ने पढ़ना';

  @override
  String get defaultHabit2Description => 'कोई अच्छी किताब';

  @override
  String get defaultHabit3Title => 'व्यायाम या सैर';

  @override
  String get defaultHabit3Description => 'रोज़ शरीर को चलाइए';

  @override
  String get focusTitle => 'फ़ोकस टाइमर';

  @override
  String get focusRunning => 'ध्यान बनाए रखिए...';

  @override
  String get focusReady => 'शुरू करें?';

  @override
  String get focusPaused => 'रुका हुआ';

  @override
  String focusStart(int minutes) {
    return '$minutes मिनट शुरू करें';
  }

  @override
  String get focusPause => 'रोकें';

  @override
  String get focusResume => 'जारी रखें';

  @override
  String get focusReset => 'रीसेट';

  @override
  String get focusCompleteTitle => '🎉 सत्र पूरा!';

  @override
  String get focusCompleteBody =>
      'बहुत बढ़िया! थोड़ा आराम कीजिए या नया सत्र शुरू कीजिए।';

  @override
  String focusMinutes(int minutes) {
    return '$minutes मिनट';
  }

  @override
  String focusTodayCount(int count) {
    return 'आज के सत्र: $count';
  }

  @override
  String get focusFootnote => 'पोमोडोरो तकनीक • फ़ोकस, फिर 5 मिनट का विराम';

  @override
  String get focusNotificationTitle => 'फ़ोकस सत्र';

  @override
  String get focusNotificationText =>
      'टाइमर पूरा होने तक एक ही काम पर टिके रहिए।';

  @override
  String get focusDoneTitle => 'फ़ोकस सत्र पूरा';

  @override
  String get focusDoneText => 'शाबाश। पाँच मिनट का विराम लीजिए।';

  @override
  String get chatTitle => 'मोटिवेशन चैट';

  @override
  String get chipLive => 'लाइव कोच';

  @override
  String get chipOnDevice => 'ऑन-डिवाइस AI';

  @override
  String get chipOffline => 'ऑफ़लाइन मोड';

  @override
  String get chatHint => 'प्रेरणा, आदतों या फ़ोकस के बारे में पूछिए...';

  @override
  String get chatSend => 'भेजें';

  @override
  String get chatDisclaimer =>
      'AI के जवाब ग़लत हो सकते हैं। यह चिकित्सा या मानसिक स्वास्थ्य की सलाह नहीं है।';

  @override
  String get chatReport => 'रिपोर्ट करें';

  @override
  String get chatReported => 'रिपोर्ट भेज दी गई। धन्यवाद।';

  @override
  String get chatReportTitle => 'इस जवाब की रिपोर्ट करें';

  @override
  String get chatReportBody =>
      'चुनिए कि इसमें क्या ग़लत है। इसके बाद यह जवाब Momentum बनाने वालों को भेजा जाता है, ताकि कोच को बेहतर बनाया जा सके। आपके अपने मैसेज नहीं भेजे जाते।';

  @override
  String get chatReportOffensive => 'आपत्तिजनक या नफ़रत भरा';

  @override
  String get chatReportHarmful => 'नुक़सानदेह या असुरक्षित';

  @override
  String get chatReportWrong => 'ग़लत या भ्रामक';

  @override
  String get chatReportOther => 'कुछ और';

  @override
  String get chatReportFailed =>
      'रिपोर्ट नहीं भेजी जा सकी। अपना कनेक्शन जाँचकर फिर कोशिश कीजिए।';

  @override
  String get coachOfflineHabit =>
      'आदतों पर आपकी मेहनत शानदार है! रोज़ के छोटे क़दम मिलकर बड़े नतीजे बनते हैं। बस आते रहिए — आप कुछ बढ़िया बना रहे हैं।';

  @override
  String get coachOfflineFocus =>
      'गहरा फ़ोकस आपकी सबसे बड़ी ताक़त है। एक बार में एक सत्र। धीमा लगे, तब भी आप आगे बढ़ रहे हैं।';

  @override
  String get coachOfflineGeneral =>
      'आज अपने लक्ष्य के क़रीब जाने का नया मौक़ा है। आप सक्षम हैं, मज़बूत हैं और सफलता के हक़दार हैं। चलिए, आज को सार्थक बनाते हैं!';

  @override
  String coachUnavailable(String note) {
    return 'अभी लाइव कोच से संपर्क नहीं हो सका, इसलिए यह ऑफ़लाइन संदेश: $note';
  }

  @override
  String coachLimitMinute(String note) {
    return 'लाइव कोच को थोड़ा विराम चाहिए। एक मिनट बाद फिर कोशिश कीजिए। तब तक यह ऑफ़लाइन संदेश: $note';
  }

  @override
  String coachLimitClientDaily(String note) {
    return 'आपके कनेक्शन के लिए आज की लाइव कोचिंग सीमा पूरी हो गई है, इसलिए यह ऑफ़लाइन संदेश: $note';
  }

  @override
  String coachLimitGlobalDaily(String note) {
    return 'लाइव कोच की आज की सीमा पूरी हो गई है, इसलिए यह ऑफ़लाइन संदेश: $note';
  }

  @override
  String coachLimitBusy(String note) {
    return 'लाइव कोच अभी व्यस्त है। थोड़ी देर बाद फिर कोशिश कीजिए। तब तक यह ऑफ़लाइन संदेश: $note';
  }

  @override
  String coachFreeLimit(int count, String note) {
    return 'आज के $count मुफ़्त लाइव कोच जवाब पूरे हो गए। Momentum Pro में कोई सीमा नहीं है। तब तक यह ऑफ़लाइन संदेश: $note';
  }

  @override
  String get coachCrisis =>
      'मुझे बहुत अफ़सोस है कि आप इतने दर्द में हैं। मैं एक ऐप हूँ, कोई इंसान या काउंसलर नहीं, और इस समय आपको असली सहारे की ज़रूरत है। अगर आपको लगता है कि आप ख़ुद को नुक़सान पहुँचा सकते हैं या आप ख़तरे में हैं, तो कृपया अभी अपने इलाक़े का आपातकालीन नंबर मिलाइए। भारत में आप टेली-मानस को 14416 पर (मुफ़्त, किसी भी समय) या आपातकालीन नंबर 112 पर फ़ोन कर सकते हैं। हो सके तो किसी भरोसेमंद व्यक्ति को बताइए कि आप कैसा महसूस कर रहे हैं। आपको यह बोझ अकेले नहीं उठाना है।';

  @override
  String get settingsReminders => 'रिमाइंडर';

  @override
  String get settingsDailyQuote => 'रोज़ का सुविचार';

  @override
  String get settingsDailyQuoteSubtitle => 'हर दिन की शुरुआत एक नए सुविचार से';

  @override
  String get settingsQuoteTime => 'सुविचार का समय';

  @override
  String get settingsHabitCheckIn => 'आदतों की याद';

  @override
  String get settingsHabitCheckInSubtitle => 'तभी, जब कुछ आदतें बाक़ी हों';

  @override
  String get settingsCheckInTime => 'याद दिलाने का समय';

  @override
  String get settingsQuoteTimePicker => 'रोज़ के सुविचार का समय';

  @override
  String get settingsCheckInTimePicker => 'आदतों की याद का समय';

  @override
  String get settingsRemindersNote =>
      'रिमाइंडर इसी फ़ोन पर लगते हैं और बैटरी बचाने के लिए कुछ मिनट देर से आ सकते हैं।';

  @override
  String permissionDenied(String app) {
    return '$app के नोटिफ़िकेशन बंद हैं। रिमाइंडर पाने के लिए फ़ोन की Settings > Apps > $app > Notifications में जाकर इन्हें चालू कीजिए।';
  }

  @override
  String get remindersUnavailable => 'इस डिवाइस पर रिमाइंडर उपलब्ध नहीं हैं।';

  @override
  String linkFailed(String url) {
    return 'ब्राउज़र नहीं खुल सका। पेज का पता: $url';
  }

  @override
  String get settingsAppearance => 'रूप-रंग';

  @override
  String get settingsDarkMode => 'डार्क मोड';

  @override
  String get settingsLanguage => 'भाषा';

  @override
  String get languageSystem => 'फ़ोन की भाषा';

  @override
  String get settingsAbout => 'ऐप के बारे में';

  @override
  String settingsVersion(String version) {
    return 'संस्करण $version';
  }

  @override
  String get settingsPrivacy => 'गोपनीयता नीति';

  @override
  String get settingsTerms => 'उपयोग की शर्तें';

  @override
  String get settingsPrivacyChoices => 'विज्ञापन गोपनीयता विकल्प';

  @override
  String get settingsAi => 'ऑन-डिवाइस AI कोच';

  @override
  String get aiStatusAvailable =>
      'तैयार। जवाब इसी फ़ोन पर बनते हैं और आपके संदेश फ़ोन से बाहर नहीं जाते।';

  @override
  String get aiStatusDownloadable =>
      'AI मॉडल डाउनलोड करने के लिए दबाइए (वाई-फ़ाई बेहतर रहेगा)।';

  @override
  String get aiStatusDownloading => 'AI मॉडल डाउनलोड हो रहा है...';

  @override
  String get aiStatusUnavailable => 'इस फ़ोन पर उपलब्ध नहीं है।';

  @override
  String get aiDownloadFailed =>
      'AI मॉडल डाउनलोड नहीं हो सका। बाद में फिर कोशिश कीजिए।';

  @override
  String get settingsWidget => 'होम स्क्रीन विजेट जोड़ें';

  @override
  String get settingsWidgetSubtitle => 'आज की आदतें और सुविचार एक नज़र में';

  @override
  String get widgetPinUnsupported =>
      'आपका लॉन्चर यहाँ से विजेट जोड़ने नहीं देता। होम स्क्रीन को देर तक दबाकर Widgets चुनिए।';

  @override
  String get proActive => 'सक्रिय। Momentum का साथ देने के लिए धन्यवाद।';

  @override
  String get proUpsell => 'बिना विज्ञापन और लाइव कोच के ज़्यादा जवाब';

  @override
  String get proHeadline => 'Momentum Pro के साथ और आगे बढ़िए';

  @override
  String get proBenefitNoAds => 'पूरे ऐप में कोई विज्ञापन नहीं';

  @override
  String get proBenefitCoach =>
      'मुफ़्त वाली रोज़ की सीमा के बिना लाइव AI कोच (उचित उपयोग की सीमाएँ लागू)';

  @override
  String get proBenefitSupport => 'एक स्वतंत्र ऐप का साथ दीजिए';

  @override
  String get proSubscribe => 'सब्सक्राइब करें';

  @override
  String proPerMonth(String price) {
    return '$price / महीना';
  }

  @override
  String proPerYear(String price) {
    return '$price / साल';
  }

  @override
  String proPerWeek(String price) {
    return '$price / सप्ताह';
  }

  @override
  String get proRestore => 'ख़रीदारी वापस लाएँ';

  @override
  String get proRestoreNone =>
      'इस Google खाते पर कोई सक्रिय सब्सक्रिप्शन नहीं मिला।';

  @override
  String get proRestoreFailed =>
      'ख़रीदारी की जाँच नहीं हो सकी। बाद में फिर कोशिश कीजिए।';

  @override
  String get proUnavailable => 'Momentum Pro अभी इस डिवाइस पर उपलब्ध नहीं है।';

  @override
  String get proPurchaseFailed => 'ख़रीदारी पूरी नहीं हो सकी।';

  @override
  String get proDisclosure =>
      'भुगतान आपके Google Play खाते से लिया जाता है। रद्द करने तक सब्सक्रिप्शन अपने-आप नवीनीकृत होता रहता है। Google Play > Payments & subscriptions में जाकर कभी भी प्रबंधित या रद्द करें।';

  @override
  String get proThanks => 'आप Momentum Pro पर हैं। धन्यवाद!';

  @override
  String get proManage => 'सब्सक्रिप्शन प्रबंधित करें';

  @override
  String get reminderQuoteTitle => 'आज की प्रेरणा';

  @override
  String get reminderHabitTitle => 'आदतों की याद';

  @override
  String reminderHabitsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'आज $count आदतें बाक़ी हैं',
      one: 'आज 1 आदत बाक़ी है',
    );
    return '$_temp0';
  }

  @override
  String reminderKeepStreak(String left, int days) {
    return '$left — अपनी $days दिन की स्ट्रीक बनाए रखिए';
  }

  @override
  String reminderStartStreak(String left) {
    return '$left — आज रात से स्ट्रीक शुरू करना अच्छा रहेगा';
  }

  @override
  String widgetHabits(int done, int total) {
    return 'आज $done/$total आदतें';
  }

  @override
  String widgetStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन',
    );
    return 'सबसे लंबी स्ट्रीक: $_temp0 🔥';
  }
}
