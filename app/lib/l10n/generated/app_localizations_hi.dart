// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'ओल्ड बाउल';

  @override
  String get languageToggleLabel => 'भाषा';

  @override
  String get englishLanguage => 'अंग्रेज़ी';

  @override
  String get hindiLanguage => 'हिन्दी';

  @override
  String get homePlaceholderTitle => 'नमस्ते! आज क्या पक रहा है?';

  @override
  String get homePlaceholderMessage =>
      'दादी की रेसिपियों के लिए आपका कटोरा तैयार है।';

  @override
  String get homeGreeting => 'नमस्ते!';

  @override
  String get homeGreetingSubtitle => 'आज क्या पक रहा है?';

  @override
  String get homeEmptyHeadline =>
      'आपका कटोरा खाली है। चलिए दादी की पहली रेसिपी जोड़ें!';

  @override
  String get homeAddRecipe => 'दादी की रेसिपी जोड़ें';

  @override
  String get mixRecipes => 'रेसिपियाँ मिलाएँ';

  @override
  String get homeLoadError =>
      'बाउली आपकी रेसिपियाँ नहीं ला सकी। कृपया फिर कोशिश करें।';

  @override
  String get retry => 'फिर कोशिश करें';

  @override
  String get routeAddTitle => 'रेसिपी जोड़ें';

  @override
  String get addRecipeTitle => 'दादी की रेसिपी जोड़ें';

  @override
  String get addRecipeLanguagePrompt => 'दादी ने किस भाषा में बताया?';

  @override
  String get addRecipeRecordHint => 'माइक दबाएँ और दादी की रसोई सुनें';

  @override
  String get addRecipeRecordingHint => 'दादी की बात पूरी हो तो फिर दबाएँ';

  @override
  String get addRecipePermissionTitle => 'माइक उधार देंगी?';

  @override
  String get addRecipePermissionMessage =>
      'दादी की रसोई की बातें सहेजने के लिए बाउली को माइक चाहिए।';

  @override
  String get addRecipeAllowMicrophone => 'रिकॉर्ड करें';

  @override
  String get addRecipeNotNow => 'अभी नहीं';

  @override
  String get addRecipeMicrophoneDenied =>
      'माइक की अनुमति बंद है। आप ऑडियो फ़ाइल जोड़ सकते हैं।';

  @override
  String get addRecipeRecordingFailed =>
      'बाउली रिकॉर्डिंग शुरू नहीं कर सकी। फिर कोशिश करें।';

  @override
  String get addRecipeUploadAudio => 'या ऑडियो अपलोड करें';

  @override
  String get addRecipeUploadDetails => 'MP3, M4A, WAV, AAC या OGG · 25 MB तक';

  @override
  String get addRecipeSelectedAudio => 'ऑडियो तैयार है';

  @override
  String get addRecipeChangeAudio => 'दूसरी फ़ाइल चुनें';

  @override
  String get addRecipeAudioTooLarge =>
      'यह ऑडियो 25 MB से बड़ा है। छोटी फ़ाइल चुनें।';

  @override
  String get addRecipeUnsupportedAudio =>
      'कृपया MP3, M4A, WAV, AAC या OGG ऑडियो चुनें।';

  @override
  String get addRecipeFilePickerFailed =>
      'बाउली यह ऑडियो फ़ाइल नहीं खोल सकी। फिर कोशिश करें।';

  @override
  String get addRecipeVideoToggle => 'मेरे पास एक वीडियो भी है';

  @override
  String get addRecipeUploadVideo => 'वीडियो चुनें';

  @override
  String addRecipeVideoUploadDetails(int maxSizeMb) {
    return 'MP4 या MOV · $maxSizeMb MB तक';
  }

  @override
  String get addRecipeSelectedVideo => 'वीडियो तैयार है';

  @override
  String addRecipeVideoTooLarge(int maxSizeMb) {
    return 'यह वीडियो $maxSizeMb MB से बड़ा है। छोटी फ़ाइल चुनें।';
  }

  @override
  String get addRecipeUnsupportedVideo => 'कृपया MP4 या MOV वीडियो चुनें।';

  @override
  String get addRecipeVideoPickerFailed =>
      'बाउली यह वीडियो नहीं खोल सकी। फिर कोशिश करें।';

  @override
  String get addRecipeVideoRequired =>
      'वीडियो चुनें या वीडियो का विकल्प बंद करें।';

  @override
  String get addRecipeTitleOptional => 'रेसिपी का नाम (ज़रूरी नहीं)';

  @override
  String get addRecipeTitleHint => 'दादी इस पकवान को क्या कहती हैं?';

  @override
  String get addRecipeCookItUp => 'बनाना शुरू करें!';

  @override
  String get addRecipeAudioRequired =>
      'पहले ऑडियो रिकॉर्ड करें या फ़ाइल चुनें।';

  @override
  String get addRecipeSubmitFailed =>
      'बाउली यह रेसिपी भेज नहीं सकी। फिर कोशिश करें।';

  @override
  String get processingTitle => 'बाउली रेसिपी बना रही है!';

  @override
  String get processingIllustrationLabel => 'छोटी-सी हांडी, ढेर सारा प्यार';

  @override
  String get processingStageDenoising => 'रसोई का शोर साफ़ हो रहा है';

  @override
  String get processingStageTranscribing => 'दादी की बात सुन रहे हैं';

  @override
  String get processingStageExtracting => 'रेसिपी पढ़ रहे हैं';

  @override
  String get processingStageUncertainty => '\"थोड़ा सा\" ढूँढ़ रहे हैं';

  @override
  String get processingStageVerifyingVideo => 'वीडियो देख रहे हैं…';

  @override
  String get processingStageTranslating => 'अनुवाद कर रहे हैं';

  @override
  String get processingStageFinalising => 'परोसने की तैयारी';

  @override
  String processingStepCounter(int step, int total) {
    return 'चरण $step, कुल $total में से';
  }

  @override
  String get processingFooter => 'आप जा सकते हैं, हम पकाते रहेंगे।';

  @override
  String get processingGoHome => 'घर जाएँ';

  @override
  String get processingFailedTitle => 'रसोई में थोड़ी गड़बड़ हुई।';

  @override
  String get processingFailedMessage => 'बाउली अभी यह रेसिपी पूरी नहीं कर सकी।';

  @override
  String get processingTryAgain => 'फिर कोशिश करें';

  @override
  String get processingChangeFile => 'फ़ाइल बदलें';

  @override
  String get processingRetryFailed =>
      'बाउली रेसिपी फिर शुरू नहीं कर सकी। फिर कोशिश करें।';

  @override
  String get processingLoadFailed =>
      'बाउली रेसिपी की स्थिति नहीं देख सकी। फिर कोशिश करें।';

  @override
  String get routeSettingsTitle => 'सेटिंग्स';

  @override
  String get settingsHeaderSubtitle => 'आपकी रसोई, आपके नियम';

  @override
  String get settingsLanguageTitle => 'भाषा';

  @override
  String get settingsTasteTitle => 'स्वाद की पसंद';

  @override
  String get settingsTasteTextLabel => 'खाना पकाने की शैली का नोट';

  @override
  String get settingsTasteTextHint => 'घर जैसा स्वाद, घी थोड़ा कम';

  @override
  String get settingsSweetness => 'मिठास';

  @override
  String get settingsSpice => 'मसाले का स्तर';

  @override
  String get settingsAvoidTitle => 'इन सामग्रियों से बचें';

  @override
  String get settingsAvoidHint => 'सामग्री जोड़ें (जैसे मूँगफली)';

  @override
  String get settingsAddTag => 'जोड़ें';

  @override
  String get settingsAboutTitle => 'ओल्ड बाउल के बारे में';

  @override
  String get settingsLoading => 'सेटिंग्स लोड हो रही हैं';

  @override
  String get settingsLoadFailed =>
      'बाउली सेटिंग्स नहीं ला सकी। कृपया फिर कोशिश करें।';

  @override
  String get settingsSaveFailed =>
      'बाउली सेटिंग्स सहेज नहीं सकी। कृपया फिर कोशिश करें।';

  @override
  String get settingsSaved => 'आपकी पसंद सहेज ली गई है।';

  @override
  String get settingsSaving => 'सहेज रहे हैं…';

  @override
  String get settingsLevelUnset => 'तय नहीं';

  @override
  String get settingsLevelMild => 'हल्का';

  @override
  String get settingsLevelLow => 'कम';

  @override
  String get settingsLevelMedium => 'मध्यम';

  @override
  String get settingsLevelHigh => 'ज़्यादा';

  @override
  String settingsSliderValue(String name, String value) {
    return '$name: $value';
  }

  @override
  String get routeReviewTitle => 'रेसिपी की समीक्षा';

  @override
  String get routeRecipeTitle => 'रेसिपी';

  @override
  String get routeCookTitle => 'पकाने का तरीका';

  @override
  String get cookLoading => 'रसोई तैयार हो रही है…';

  @override
  String get cookLoadFailed =>
      'बाउली कुक मोड नहीं खोल सकी। कृपया फिर कोशिश करें।';

  @override
  String cookStepCounter(int step, int total) {
    return 'चरण $step/$total';
  }

  @override
  String get cookNoSteps => 'इस रेसिपी में अभी कोई चरण नहीं है।';

  @override
  String get cookExit => 'कुक मोड से बाहर जाएँ';

  @override
  String get cookPreviousStep => 'पिछला चरण';

  @override
  String get cookNextStep => 'अगला चरण';

  @override
  String get cookReplayStep => 'यह चरण फिर चलाएँ';

  @override
  String get cookPlay => 'चलाएँ';

  @override
  String get cookPause => 'रोकें';

  @override
  String get cookDemoPlayback => 'डेमो प्लेबैक';

  @override
  String get cookVoiceLabel => 'दादी की आवाज़';

  @override
  String cookPlaybackCounter(String elapsed, String total) {
    return '$elapsed / $total';
  }

  @override
  String cookSeekPosition(String time) {
    return 'प्लेबैक समय $time';
  }

  @override
  String get cookCaptionsOn => 'कैप्शन चालू';

  @override
  String get cookCaptionsOff => 'कैप्शन बंद';

  @override
  String get cookCaptionUnavailable => 'इस समय के लिए कैप्शन उपलब्ध नहीं है।';

  @override
  String cookIngredientsForStep(int count) {
    return 'इस चरण की सामग्री ($count)';
  }

  @override
  String get cookNoIngredients => 'इस चरण के लिए कोई सामग्री सूचीबद्ध नहीं है।';

  @override
  String get cookPlaybackFailed =>
      'बाउली यह मीडिया नहीं चला सकी। आप फिर भी चरण बदल सकते हैं।';

  @override
  String get cookProgressSaveFailed =>
      'बाउली पकाने की प्रगति सहेज नहीं सकी। कृपया फिर कोशिश करें।';

  @override
  String get cookWakeLockUnavailable => 'पकाते समय स्क्रीन बंद हो सकती है।';

  @override
  String get routeChatTitle => 'बाउली से पूछें';

  @override
  String get chatGreeting =>
      'नमस्ते! हलवे के लिए अदला-बदली, स्वाद में बदलाव या झटपट जाँच चाहिए?';

  @override
  String get chatTyping => 'बाउली चला रही है…';

  @override
  String get chatQuickMakeLessSweet => 'कम मीठा करें';

  @override
  String get chatQuickNoIngredient => 'मेरे पास एक सामग्री नहीं है';

  @override
  String get chatQuickCheckDish => 'मेरे पकवान की जाँच करें 📸';

  @override
  String get chatQuickWhyStep => 'यह चरण क्यों?';

  @override
  String chatCurrentStepContext(String step) {
    return 'वर्तमान चरण: $step';
  }

  @override
  String get chatInputHint => 'बाउली से कुछ भी पूछें…';

  @override
  String get chatSendMessage => 'संदेश भेजें';

  @override
  String get chatPickPhoto => 'पकवान की तस्वीर जोड़ें';

  @override
  String get chatPhotoSourceTitle => 'तस्वीर कहाँ से लें?';

  @override
  String get chatTakePhoto => 'तस्वीर लें';

  @override
  String get chatChooseGallery => 'गैलरी से चुनें';

  @override
  String get chatPhotoSent => 'आपके पकवान की जाँच हो रही है';

  @override
  String get chatPhotoStatusOnTrack => 'सब ठीक चल रहा है';

  @override
  String get chatPhotoStatusNotSure => 'पक्का नहीं';

  @override
  String get chatPhotoStatusCheck => 'इसे जाँचें';

  @override
  String get chatPhotoOpenStep => 'यह चरण खोलें';

  @override
  String get chatPhotoUnavailable => 'तस्वीर का पूर्वावलोकन उपलब्ध नहीं है।';

  @override
  String get chatChooseIngredient => 'आप किस सामग्री की जगह कुछ और चाहते हैं?';

  @override
  String get chatNoIngredients =>
      'इस रेसिपी में बदलने के लिए अभी कोई सामग्री नहीं है।';

  @override
  String get chatNoSubstitutions =>
      'बाउली को अभी इस सामग्री का अच्छा विकल्प नहीं मिला।';

  @override
  String chatNoIngredientFor(String ingredient) {
    return 'मेरे पास $ingredient नहीं है';
  }

  @override
  String chatSubstitutionTitle(String ingredient) {
    return '$ingredient का विकल्प';
  }

  @override
  String get chatTasteTweakTitle => 'स्वाद में बदलाव';

  @override
  String chatChangeAmount(String name, String from, String to) {
    return '$name $from → $to';
  }

  @override
  String get chatApply => 'लागू करें';

  @override
  String get chatNotNow => 'अभी नहीं';

  @override
  String get chatUseThis => 'यह चुनें';

  @override
  String get chatNotNowAck => 'कोई बदलाव नहीं किया। आपकी रेसिपी पहले जैसी है।';

  @override
  String get chatChangesApplied => 'आपकी रेसिपी अपडेट कर दी गई है।';

  @override
  String get chatErrorGeneric => 'बाउली यह नहीं कर सकी। कृपया फिर कोशिश करें।';

  @override
  String get chatErrorNetwork =>
      'बाउली रसोई तक नहीं पहुँच सकी। इंटरनेट जाँचकर फिर कोशिश करें।';

  @override
  String get chatErrorMissingRecipe =>
      'बाउली को यह रेसिपी नहीं मिली। कृपया इसे फिर खोलें।';

  @override
  String get chatPhotoPickFailed =>
      'बाउली यह तस्वीर नहीं खोल सकी। फिर कोशिश करें।';

  @override
  String get chatMatchedStep => 'मिला हुआ चरण';

  @override
  String get chatUnknownIngredient => 'सामग्री';

  @override
  String get routePlaceholderMessage => 'यह रसोई अभी तैयार हो रही है।';

  @override
  String get routeBackHome => 'मेरे कटोरे पर लौटें';

  @override
  String get ingredientsTab => 'सामग्री';

  @override
  String get stepsTab => 'कदम';

  @override
  String get originalTab => 'मूल';

  @override
  String get howWeMixedItTab => 'हमने कैसे मिलाया';

  @override
  String get detailTabComingSoon => 'रेसिपी का यह हिस्सा जल्द आ रहा है।';

  @override
  String get playSegment => 'खंड चलाएँ';

  @override
  String get noRecipeSteps => 'इस रेसिपी में अभी पकाने के चरण नहीं हैं।';

  @override
  String get originalRecordingTitle => 'दादी की आवाज़';

  @override
  String recordedIn(String language) {
    return '$language में रिकॉर्ड किया गया';
  }

  @override
  String get playRecording => 'रिकॉर्डिंग चलाएँ';

  @override
  String get pauseRecording => 'रिकॉर्डिंग रोकें';

  @override
  String get mockAudioUnavailable =>
      'इस डेमो रिकॉर्डिंग का ऑडियो नहीं चल सकता।';

  @override
  String get audioReadyNote => 'दादी की मूल रिकॉर्डिंग चलाएँ।';

  @override
  String get audioUnavailable => 'अभी चलाने योग्य रिकॉर्डिंग उपलब्ध नहीं है।';

  @override
  String get captionsLabel => 'कैप्शन';

  @override
  String get transcriptHeading => 'दादी ने क्या कहा';

  @override
  String get transcriptUnavailable =>
      'इस रिकॉर्डिंग का ट्रांसक्रिप्ट अभी उपलब्ध नहीं है।';

  @override
  String get mixedSummaryUnavailable => 'रेसिपी का सारांश अभी उपलब्ध नहीं है।';

  @override
  String get parentRecipesHeading => 'इस मिश्रण की रेसिपियाँ';

  @override
  String get loadingParentRecipes => 'मूल रेसिपियाँ लोड हो रही हैं';

  @override
  String get parentRecipesLoadFailed =>
      'बाउली इस मिश्रण की रेसिपियाँ नहीं ला सकी।';

  @override
  String get servingsLabel => 'लोगों के लिए';

  @override
  String get customServings => 'अपनी संख्या';

  @override
  String get startCooking => 'पकाना शुरू करें';

  @override
  String get askBowly => 'बाउली से पूछें';

  @override
  String get comingSoon => 'जल्द आ रहा है';

  @override
  String get recipeOptions => 'रेसिपी विकल्प';

  @override
  String get editRecipeTitle => 'शीर्षक बदलें';

  @override
  String get deleteRecipe => 'रेसिपी हटाएँ';

  @override
  String get deleteRecipeConfirmTitle => 'यह रेसिपी हटाएँ?';

  @override
  String get deleteRecipeConfirmMessage =>
      'यह आपके कटोरे से हट जाएगी। क्या आप पक्का चाहते हैं?';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get save => 'सहेजें';

  @override
  String get requiredField => 'कृपया शीर्षक लिखें।';

  @override
  String get recipeTitleLabel => 'रेसिपी का शीर्षक';

  @override
  String get invalidServings => 'शून्य से बड़ी पूरी संख्या लिखें।';

  @override
  String get quantityLabel => 'मात्रा';

  @override
  String get ingredientNote => 'नोट';

  @override
  String get invalidQuantity => 'सही मात्रा लिखें या खाली छोड़ें।';

  @override
  String itemsNeedInput(int count) {
    return '$count चीज़ों में आपकी मदद चाहिए';
  }

  @override
  String get noIngredients => 'इस रेसिपी में अभी सामग्री नहीं है।';

  @override
  String get progressSaveFailed => 'बाउली आपकी सूची सहेज नहीं सकी।';

  @override
  String get recipeLoadFailed =>
      'बाउली यह रेसिपी नहीं खोल सकी। फिर कोशिश करें।';

  @override
  String get recipeActionFailedTitle => 'रसोई में थोड़ी गड़बड़ हुई।';

  @override
  String get recipeActionFailedMessage =>
      'बदलाव सहेजा नहीं गया। कृपया फिर कोशिश करें।';

  @override
  String get translating => 'अनुवाद हो रहा है…';

  @override
  String get translationUnavailable => 'हिन्दी तैयार नहीं है — फिर कोशिश करें';

  @override
  String get welcomeLogo => 'ओल्ड\nबाउल';

  @override
  String get welcomeTagline => 'हर रेसिपी के साथ परंपराएँ सँजोएँ';

  @override
  String get welcomeRecordCard => 'दादी के साथ खाना बनाते हुए रिकॉर्ड करें';

  @override
  String get welcomeCookCard => 'हम लिखेंगे, आप पकाइए';

  @override
  String get welcomeEnglishChoice => 'English';

  @override
  String get welcomeHindiChoice => 'हिन्दी';

  @override
  String get welcomeNext => 'आगे →';

  @override
  String get placeholderTitle => 'ओल्ड बाउल में आपका स्वागत है!';

  @override
  String get placeholderMessage =>
      'आपके परिवार की रेसिपियाँ, हमेशा याद रहेंगी।';

  @override
  String sortedProgress(int completed, int total) {
    return '$total में से $completed पूरे';
  }

  @override
  String stageProgressPending(int step) {
    return 'चरण $step, बाकी';
  }

  @override
  String stageProgressCurrent(int step) {
    return 'चरण $step, अभी';
  }

  @override
  String stageProgressCompleted(int step) {
    return 'चरण $step, पूरा';
  }

  @override
  String get feedbackSuccess => 'सफल';

  @override
  String get feedbackWarning => 'ध्यान दें';

  @override
  String get feedbackError => 'कुछ गड़बड़ हुई';

  @override
  String get feedbackInfo => 'जानकारी';

  @override
  String get closeLabel => 'बंद करें';

  @override
  String get adjustToTaste => 'स्वादानुसार';

  @override
  String get assumed => 'अनुमानित';

  @override
  String get editBaseline => 'आधार बदलें';

  @override
  String approximateQuantity(String quantity) {
    return 'लगभग $quantity';
  }

  @override
  String get toTaste => 'स्वादानुसार';

  @override
  String get unitTsp => 'छोटा चम्मच';

  @override
  String get unitTbsp => 'बड़ा चम्मच';

  @override
  String get unitCup => 'कप';

  @override
  String get unitMl => 'मि.ली.';

  @override
  String get unitL => 'लीटर';

  @override
  String get unitG => 'ग्राम';

  @override
  String get unitKg => 'कि.ग्रा.';

  @override
  String get unitPiece => 'नग';

  @override
  String get unitPinch => 'चुटकी';

  @override
  String get unitHandful => 'मुट्ठी';

  @override
  String get unitOther => 'इकाई';

  @override
  String get increaseServings => 'लोगों की संख्या बढ़ाएँ';

  @override
  String get decreaseServings => 'लोगों की संख्या घटाएँ';

  @override
  String get editIngredient => 'सामग्री बदलें';

  @override
  String markIngredientComplete(String name) {
    return '$name को पूरा चिह्नित करें';
  }

  @override
  String markIngredientIncomplete(String name) {
    return '$name को अधूरा चिह्नित करें';
  }

  @override
  String get recipeReady => 'तैयार';

  @override
  String get recipeNeedsInput => 'आपकी मदद चाहिए';

  @override
  String get recipeCooking => 'बन रही है…';

  @override
  String get recipeFailed => 'असफल';

  @override
  String get navMyBowl => 'मेरा कटोरा';

  @override
  String get navAdd => 'जोड़ें';

  @override
  String get navSettings => 'सेटिंग्स';

  @override
  String get openGallery => 'विजेट गैलरी खोलें';

  @override
  String get galleryTitle => 'विजेट गैलरी';

  @override
  String get galleryTextScale => 'अक्षर का आकार';

  @override
  String get galleryButtons => 'बाउली बटन';

  @override
  String get galleryCards => 'स्टिकर कार्ड और रेसिपी कार्ड';

  @override
  String get galleryChips => 'पॉप चिप';

  @override
  String get galleryInputs => 'बाउली इनपुट';

  @override
  String get galleryProgress => 'बाउली प्रगति';

  @override
  String get galleryFeedback => 'बाउली संदेश और संवाद';

  @override
  String get galleryNavigation => 'बाउली नेविगेशन बार';

  @override
  String get galleryQuantities => 'मात्रा और स्वाद बैज';

  @override
  String get galleryBadges => 'अनुमानित मात्रा बैज';

  @override
  String get galleryServings => 'लोगों की संख्या';

  @override
  String get galleryChecklist => 'सामग्री सूची';

  @override
  String get galleryCues => 'पकाने के संकेत';

  @override
  String get galleryRecipes => 'रेसिपी की स्थितियाँ';

  @override
  String get galleryEmptyState => 'खाली सूची';

  @override
  String get galleryUncertainty => 'अनिश्चितता कार्ड';

  @override
  String get galleryChat => 'बातचीत के संदेश';

  @override
  String get galleryPrimary => 'मुख्य';

  @override
  String get gallerySecondary => 'द्वितीयक';

  @override
  String get galleryAccent => 'विशेष';

  @override
  String get galleryGhost => 'सादा';

  @override
  String get galleryDisabled => 'निष्क्रिय';

  @override
  String get galleryCardLabel => 'रसोई की थोड़ी खुशी';

  @override
  String get galleryUnselected => 'नहीं चुना';

  @override
  String get gallerySelected => 'चुना हुआ';

  @override
  String get galleryInputHint => 'नोट लिखें';

  @override
  String get galleryInputError => 'कृपया यह जानकारी जाँचें।';

  @override
  String get galleryStage => 'दादी को सुन रहे हैं…';

  @override
  String get galleryDialogMessage => 'यह संवाद का एक छोटा नमूना है।';

  @override
  String get playEvidence => 'दादी को सुनें';

  @override
  String get skip => 'छोड़ें';

  @override
  String get customAmountHint => 'मात्रा लिखें';

  @override
  String get galleryUncertaintyQuestion => 'दादी ने “थोड़ा सा” कहा। कितना?';

  @override
  String get galleryOptionHalfCup => '½ कप';

  @override
  String get galleryOptionThreeQuarterCup => '¾ कप';

  @override
  String get galleryOptionTaste => 'स्वादानुसार रखें';

  @override
  String get galleryMismatchQuestion =>
      'दादी ने 3 चम्मच कहा, पर वीडियो में लगभग 2 दिख रहे हैं। कौन सा रखें?';

  @override
  String get galleryMismatchAudio => '3 बड़ा चम्मच (ऑडियो)';

  @override
  String get galleryMismatchVideo => '2 बड़ा चम्मच (वीडियो)';

  @override
  String get galleryFrameLabel => 'वीडियो फ़्रेम';

  @override
  String get galleryQuantityName => 'चीनी';

  @override
  String get galleryCueVisual => 'गाजर का रंग गहरा होने तक भूनें।';

  @override
  String get galleryCueTime => 'पाँच मिनट तक धीमी आँच पर पकाएँ।';

  @override
  String get galleryRecipeTitle => 'दादी का गाजर का हलवा';

  @override
  String get galleryEmptyHeadline =>
      'आपका कटोरा खाली है। चलिए दादी की पहली रेसिपी जोड़ें!';

  @override
  String get galleryEmptyAction => 'रेसिपी जोड़ें';

  @override
  String get galleryChatUser => 'क्या इसे कम मीठा बना सकते हैं?';

  @override
  String get galleryChatBowly =>
      'बिलकुल! थोड़ी कम चीनी डालें, थोड़ा-थोड़ा करके।';

  @override
  String get gallerySaved => 'सहेजा गया';

  @override
  String get galleryEditApplied => 'बदलाव चुना गया';

  @override
  String get backLabel => 'वापस';

  @override
  String get galleryToastMessage => 'शाबाश! आपकी रेसिपी तैयार है।';

  @override
  String get galleryCarrots => 'गाजर';

  @override
  String get galleryMilk => 'दूध';

  @override
  String get reviewTitle => 'दादी ने थोड़ा सा कहा…';

  @override
  String get reviewNeedsInput => 'आपकी मदद चाहिए';

  @override
  String get reviewSaveNext => 'सहेजें और आगे →';

  @override
  String get reviewDone => 'हो गया, रेसिपी देखें';

  @override
  String get reviewEvidenceUnavailable =>
      'ट्रांसक्रिप्ट का अंश उपलब्ध नहीं है।';

  @override
  String get reviewAudioFailed => 'बाउली रिकॉर्डिंग का यह हिस्सा नहीं चला सकी।';

  @override
  String get reviewVideoMismatch => 'वीडियो में अंतर';

  @override
  String get reviewClip => 'क्लिप';

  @override
  String get reviewFrameUnavailable => 'वीडियो फ़्रेम उपलब्ध नहीं है';

  @override
  String get reviewMismatchMyOwn => 'अपनी मात्रा';

  @override
  String reviewMismatchAudioOption(String quantity) {
    return 'ऑडियो: $quantity';
  }

  @override
  String reviewMismatchVideoOption(String quantity) {
    return 'वीडियो: लगभग $quantity';
  }

  @override
  String reviewMismatchQuestion(
    String audioAmount,
    String ingredient,
    String videoAmount,
  ) {
    return 'दादी ने $audioAmount $ingredient कहा, पर वीडियो में $videoAmount दिख रहे हैं। कौन सा रखें?';
  }

  @override
  String reviewMismatchFallbackQuestion(String ingredient) {
    return 'वीडियो में $ingredient की मात्रा अलग दिखाई देती है। कौन सी मात्रा रखें?';
  }

  @override
  String get reviewMismatchIngredientFallback => 'यह सामग्री';
}
