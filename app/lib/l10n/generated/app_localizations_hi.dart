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
  String get routeSettingsTitle => 'सेटिंग्स';

  @override
  String get routeReviewTitle => 'रेसिपी की समीक्षा';

  @override
  String get routeRecipeTitle => 'रेसिपी';

  @override
  String get routeCookTitle => 'पकाने का तरीका';

  @override
  String get routeChatTitle => 'बाउली से पूछें';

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
}
