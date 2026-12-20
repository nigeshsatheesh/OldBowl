import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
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
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Old Bowl'**
  String get appTitle;

  /// No description provided for @languageToggleLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageToggleLabel;

  /// No description provided for @englishLanguage.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get englishLanguage;

  /// No description provided for @hindiLanguage.
  ///
  /// In en, this message translates to:
  /// **'Hindi'**
  String get hindiLanguage;

  /// No description provided for @homePlaceholderTitle.
  ///
  /// In en, this message translates to:
  /// **'Namaste! What\'s cooking today?'**
  String get homePlaceholderTitle;

  /// No description provided for @homePlaceholderMessage.
  ///
  /// In en, this message translates to:
  /// **'Your bowl is ready for dadi\'s recipes.'**
  String get homePlaceholderMessage;

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Namaste!'**
  String get homeGreeting;

  /// No description provided for @homeGreetingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What\'s cooking today?'**
  String get homeGreetingSubtitle;

  /// No description provided for @homeEmptyHeadline.
  ///
  /// In en, this message translates to:
  /// **'Your bowl is empty. Let\'s add dadi\'s first recipe!'**
  String get homeEmptyHeadline;

  /// No description provided for @homeAddRecipe.
  ///
  /// In en, this message translates to:
  /// **'Add dadi\'s recipe'**
  String get homeAddRecipe;

  /// No description provided for @mixRecipes.
  ///
  /// In en, this message translates to:
  /// **'Mix recipes'**
  String get mixRecipes;

  /// No description provided for @homeLoadError.
  ///
  /// In en, this message translates to:
  /// **'Bowly couldn\'t load your recipes. Please try again.'**
  String get homeLoadError;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @routeAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a recipe'**
  String get routeAddTitle;

  /// No description provided for @addRecipeTitle.
  ///
  /// In en, this message translates to:
  /// **'Add dadi\'s recipe'**
  String get addRecipeTitle;

  /// No description provided for @addRecipeLanguagePrompt.
  ///
  /// In en, this message translates to:
  /// **'What language did dadi speak?'**
  String get addRecipeLanguagePrompt;

  /// No description provided for @addRecipeRecordHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the mic and let dadi cook'**
  String get addRecipeRecordHint;

  /// No description provided for @addRecipeRecordingHint.
  ///
  /// In en, this message translates to:
  /// **'Tap again when dadi is done'**
  String get addRecipeRecordingHint;

  /// No description provided for @addRecipePermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'May we borrow the mic?'**
  String get addRecipePermissionTitle;

  /// No description provided for @addRecipePermissionMessage.
  ///
  /// In en, this message translates to:
  /// **'Bowly needs microphone access to save dadi\'s kitchen stories.'**
  String get addRecipePermissionMessage;

  /// No description provided for @addRecipeAllowMicrophone.
  ///
  /// In en, this message translates to:
  /// **'Let\'s record'**
  String get addRecipeAllowMicrophone;

  /// No description provided for @addRecipeNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get addRecipeNotNow;

  /// No description provided for @addRecipeMicrophoneDenied.
  ///
  /// In en, this message translates to:
  /// **'Microphone access is off. You can still add an audio file.'**
  String get addRecipeMicrophoneDenied;

  /// No description provided for @addRecipeRecordingFailed.
  ///
  /// In en, this message translates to:
  /// **'Bowly couldn\'t start the recording. Please try again.'**
  String get addRecipeRecordingFailed;

  /// No description provided for @addRecipeUploadAudio.
  ///
  /// In en, this message translates to:
  /// **'Or upload audio'**
  String get addRecipeUploadAudio;

  /// No description provided for @addRecipeUploadDetails.
  ///
  /// In en, this message translates to:
  /// **'MP3, M4A, WAV, AAC or OGG · up to 25 MB'**
  String get addRecipeUploadDetails;

  /// No description provided for @addRecipeSelectedAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio ready'**
  String get addRecipeSelectedAudio;

  /// No description provided for @addRecipeChangeAudio.
  ///
  /// In en, this message translates to:
  /// **'Choose a different file'**
  String get addRecipeChangeAudio;

  /// No description provided for @addRecipeAudioTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That audio is over 25 MB. Please choose a smaller file.'**
  String get addRecipeAudioTooLarge;

  /// No description provided for @addRecipeUnsupportedAudio.
  ///
  /// In en, this message translates to:
  /// **'Please choose an MP3, M4A, WAV, AAC or OGG audio file.'**
  String get addRecipeUnsupportedAudio;

  /// No description provided for @addRecipeFilePickerFailed.
  ///
  /// In en, this message translates to:
  /// **'Bowly couldn\'t open that audio file. Please try again.'**
  String get addRecipeFilePickerFailed;

  /// No description provided for @addRecipeVideoToggle.
  ///
  /// In en, this message translates to:
  /// **'I also have a video'**
  String get addRecipeVideoToggle;

  /// No description provided for @addRecipeUploadVideo.
  ///
  /// In en, this message translates to:
  /// **'Choose a video'**
  String get addRecipeUploadVideo;

  /// No description provided for @addRecipeVideoUploadDetails.
  ///
  /// In en, this message translates to:
  /// **'MP4 or MOV · up to {maxSizeMb} MB'**
  String addRecipeVideoUploadDetails(int maxSizeMb);

  /// No description provided for @addRecipeSelectedVideo.
  ///
  /// In en, this message translates to:
  /// **'Video ready'**
  String get addRecipeSelectedVideo;

  /// No description provided for @addRecipeVideoTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That video is over {maxSizeMb} MB. Please choose a smaller file.'**
  String addRecipeVideoTooLarge(int maxSizeMb);

  /// No description provided for @addRecipeUnsupportedVideo.
  ///
  /// In en, this message translates to:
  /// **'Please choose an MP4 or MOV video file.'**
  String get addRecipeUnsupportedVideo;

  /// No description provided for @addRecipeVideoPickerFailed.
  ///
  /// In en, this message translates to:
  /// **'Bowly couldn\'t open that video. Please try again.'**
  String get addRecipeVideoPickerFailed;

  /// No description provided for @addRecipeVideoRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a video or switch off the video option first.'**
  String get addRecipeVideoRequired;

  /// No description provided for @addRecipeTitleOptional.
  ///
  /// In en, this message translates to:
  /// **'Recipe title (optional)'**
  String get addRecipeTitleOptional;

  /// No description provided for @addRecipeTitleHint.
  ///
  /// In en, this message translates to:
  /// **'What does dadi call this dish?'**
  String get addRecipeTitleHint;

  /// No description provided for @addRecipeCookItUp.
  ///
  /// In en, this message translates to:
  /// **'Cook it up!'**
  String get addRecipeCookItUp;

  /// No description provided for @addRecipeAudioRequired.
  ///
  /// In en, this message translates to:
  /// **'Record or choose an audio file first.'**
  String get addRecipeAudioRequired;

  /// No description provided for @addRecipeSubmitFailed.
  ///
  /// In en, this message translates to:
  /// **'Bowly couldn\'t send that recipe. Please try again.'**
  String get addRecipeSubmitFailed;

  /// No description provided for @processingTitle.
  ///
  /// In en, this message translates to:
  /// **'Bowly is cooking it up!'**
  String get processingTitle;

  /// No description provided for @processingIllustrationLabel.
  ///
  /// In en, this message translates to:
  /// **'A little pot, a lot of love'**
  String get processingIllustrationLabel;

  /// No description provided for @processingStageDenoising.
  ///
  /// In en, this message translates to:
  /// **'Cleaning the kitchen noise'**
  String get processingStageDenoising;

  /// No description provided for @processingStageTranscribing.
  ///
  /// In en, this message translates to:
  /// **'Listening to dadi'**
  String get processingStageTranscribing;

  /// No description provided for @processingStageExtracting.
  ///
  /// In en, this message translates to:
  /// **'Reading the recipe'**
  String get processingStageExtracting;

  /// No description provided for @processingStageUncertainty.
  ///
  /// In en, this message translates to:
  /// **'Spotting the \"thoda sa\"s'**
  String get processingStageUncertainty;

  /// No description provided for @processingStageVerifyingVideo.
  ///
  /// In en, this message translates to:
  /// **'Watching the video…'**
  String get processingStageVerifyingVideo;

  /// No description provided for @processingStageTranslating.
  ///
  /// In en, this message translates to:
  /// **'Translating'**
  String get processingStageTranslating;

  /// No description provided for @processingStageFinalising.
  ///
  /// In en, this message translates to:
  /// **'Plating up'**
  String get processingStageFinalising;

  /// No description provided for @processingStepCounter.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String processingStepCounter(int step, int total);

  /// No description provided for @processingFooter.
  ///
  /// In en, this message translates to:
  /// **'You can leave, we\'ll keep cooking.'**
  String get processingFooter;

  /// No description provided for @processingGoHome.
  ///
  /// In en, this message translates to:
  /// **'Go Home'**
  String get processingGoHome;

  /// No description provided for @processingFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'The kitchen hit a snag.'**
  String get processingFailedTitle;

  /// No description provided for @processingFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Bowly couldn\'t finish this recipe just now.'**
  String get processingFailedMessage;

  /// No description provided for @processingTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get processingTryAgain;

  /// No description provided for @processingChangeFile.
  ///
  /// In en, this message translates to:
  /// **'Change file'**
  String get processingChangeFile;

  /// No description provided for @processingRetryFailed.
  ///
  /// In en, this message translates to:
  /// **'Bowly couldn\'t restart the recipe. Please try again.'**
  String get processingRetryFailed;

  /// No description provided for @processingLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Bowly couldn\'t check on this recipe. Please retry.'**
  String get processingLoadFailed;

  /// No description provided for @routeSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get routeSettingsTitle;

  /// No description provided for @settingsHeaderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your kitchen, your rules'**
  String get settingsHeaderSubtitle;

  /// No description provided for @settingsLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguageTitle;

  /// No description provided for @settingsTasteTitle.
  ///
  /// In en, this message translates to:
  /// **'Taste preferences'**
  String get settingsTasteTitle;

  /// No description provided for @settingsTasteTextLabel.
  ///
  /// In en, this message translates to:
  /// **'Cooking style note'**
  String get settingsTasteTextLabel;

  /// No description provided for @settingsTasteTextHint.
  ///
  /// In en, this message translates to:
  /// **'Home-style, light on ghee'**
  String get settingsTasteTextHint;

  /// No description provided for @settingsSweetness.
  ///
  /// In en, this message translates to:
  /// **'Sweetness'**
  String get settingsSweetness;

  /// No description provided for @settingsSpice.
  ///
  /// In en, this message translates to:
  /// **'Spice level'**
  String get settingsSpice;

  /// No description provided for @settingsAvoidTitle.
  ///
  /// In en, this message translates to:
  /// **'Avoid ingredients'**
  String get settingsAvoidTitle;

  /// No description provided for @settingsAvoidHint.
  ///
  /// In en, this message translates to:
  /// **'Add ingredient (e.g. peanuts)'**
  String get settingsAvoidHint;

  /// No description provided for @settingsAddTag.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get settingsAddTag;

  /// No description provided for @settingsAboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About Old Bowl'**
  String get settingsAboutTitle;

  /// No description provided for @settingsLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your settings'**
  String get settingsLoading;

  /// No description provided for @settingsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Bowly couldn\'t load your settings. Please try again.'**
  String get settingsLoadFailed;

  /// No description provided for @settingsSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Bowly couldn\'t save your settings. Please try again.'**
  String get settingsSaveFailed;

  /// No description provided for @settingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Your preferences are saved.'**
  String get settingsSaved;

  /// No description provided for @settingsSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get settingsSaving;

  /// No description provided for @settingsLevelUnset.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get settingsLevelUnset;

  /// No description provided for @settingsLevelMild.
  ///
  /// In en, this message translates to:
  /// **'Mild'**
  String get settingsLevelMild;

  /// No description provided for @settingsLevelLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get settingsLevelLow;

  /// No description provided for @settingsLevelMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get settingsLevelMedium;

  /// No description provided for @settingsLevelHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get settingsLevelHigh;

  /// No description provided for @settingsSliderValue.
  ///
  /// In en, this message translates to:
  /// **'{name}: {value}'**
  String settingsSliderValue(String name, String value);

  /// No description provided for @routeReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Recipe review'**
  String get routeReviewTitle;

  /// No description provided for @routeRecipeTitle.
  ///
  /// In en, this message translates to:
  /// **'Recipe'**
  String get routeRecipeTitle;

  /// No description provided for @routeCookTitle.
  ///
  /// In en, this message translates to:
  /// **'Cook mode'**
  String get routeCookTitle;

  /// No description provided for @cookLoading.
  ///
  /// In en, this message translates to:
  /// **'Getting the kitchen ready…'**
  String get cookLoading;

  /// No description provided for @cookLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Bowly couldn\'t open Cook Mode. Please try again.'**
  String get cookLoadFailed;

  /// No description provided for @cookStepCounter.
  ///
  /// In en, this message translates to:
  /// **'Step {step}/{total}'**
  String cookStepCounter(int step, int total);

  /// No description provided for @cookNoSteps.
  ///
  /// In en, this message translates to:
  /// **'There are no steps for this recipe yet.'**
  String get cookNoSteps;

  /// No description provided for @cookExit.
  ///
  /// In en, this message translates to:
  /// **'Exit Cook Mode'**
  String get cookExit;

  /// No description provided for @cookPreviousStep.
  ///
  /// In en, this message translates to:
  /// **'Previous step'**
  String get cookPreviousStep;

  /// No description provided for @cookNextStep.
  ///
  /// In en, this message translates to:
  /// **'Next step'**
  String get cookNextStep;

  /// No description provided for @cookReplayStep.
  ///
  /// In en, this message translates to:
  /// **'Replay this step'**
  String get cookReplayStep;

  /// No description provided for @cookPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get cookPlay;

  /// No description provided for @cookPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get cookPause;

  /// No description provided for @cookDemoPlayback.
  ///
  /// In en, this message translates to:
  /// **'Demo playback'**
  String get cookDemoPlayback;

  /// No description provided for @cookVoiceLabel.
  ///
  /// In en, this message translates to:
  /// **'Dadi\'s voice'**
  String get cookVoiceLabel;

  /// No description provided for @cookPlaybackCounter.
  ///
  /// In en, this message translates to:
  /// **'{elapsed} / {total}'**
  String cookPlaybackCounter(String elapsed, String total);

  /// No description provided for @cookSeekPosition.
  ///
  /// In en, this message translates to:
  /// **'Playback position {time}'**
  String cookSeekPosition(String time);

  /// No description provided for @cookCaptionsOn.
  ///
  /// In en, this message translates to:
  /// **'Captions on'**
  String get cookCaptionsOn;

  /// No description provided for @cookCaptionsOff.
  ///
  /// In en, this message translates to:
  /// **'Captions off'**
  String get cookCaptionsOff;

  /// No description provided for @cookCaptionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No caption for this moment.'**
  String get cookCaptionUnavailable;

  /// No description provided for @cookIngredientsForStep.
  ///
  /// In en, this message translates to:
  /// **'Ingredients for this step ({count})'**
  String cookIngredientsForStep(int count);

  /// No description provided for @cookNoIngredients.
  ///
  /// In en, this message translates to:
  /// **'No ingredients are listed for this step.'**
  String get cookNoIngredients;

  /// No description provided for @cookPlaybackFailed.
  ///
  /// In en, this message translates to:
  /// **'Bowly couldn\'t play this media. You can still move through the steps.'**
  String get cookPlaybackFailed;

  /// No description provided for @cookProgressSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Bowly couldn\'t save your cooking progress. Please retry.'**
  String get cookProgressSaveFailed;

  /// No description provided for @cookWakeLockUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The screen may turn off while you cook.'**
  String get cookWakeLockUnavailable;

  /// No description provided for @routeChatTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask Bowly'**
  String get routeChatTitle;

  /// No description provided for @chatGreeting.
  ///
  /// In en, this message translates to:
  /// **'Namaste! Need a swap, taste tweak, or a quick check on your halwa?'**
  String get chatGreeting;

  /// No description provided for @chatTyping.
  ///
  /// In en, this message translates to:
  /// **'Bowly is stirring…'**
  String get chatTyping;

  /// No description provided for @chatQuickMakeLessSweet.
  ///
  /// In en, this message translates to:
  /// **'Make it less sweet'**
  String get chatQuickMakeLessSweet;

  /// No description provided for @chatQuickNoIngredient.
  ///
  /// In en, this message translates to:
  /// **'I don\'t have an ingredient'**
  String get chatQuickNoIngredient;

  /// No description provided for @chatQuickCheckDish.
  ///
  /// In en, this message translates to:
  /// **'Check my dish 📸'**
  String get chatQuickCheckDish;

  /// No description provided for @chatQuickWhyStep.
  ///
  /// In en, this message translates to:
  /// **'Why this step?'**
  String get chatQuickWhyStep;

  /// No description provided for @chatCurrentStepContext.
  ///
  /// In en, this message translates to:
  /// **'Current step: {step}'**
  String chatCurrentStepContext(String step);

  /// No description provided for @chatInputHint.
  ///
  /// In en, this message translates to:
  /// **'Ask Bowly anything…'**
  String get chatInputHint;

  /// No description provided for @chatSendMessage.
  ///
  /// In en, this message translates to:
  /// **'Send message'**
  String get chatSendMessage;

  /// No description provided for @chatPickPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add a dish photo'**
  String get chatPickPhoto;

  /// No description provided for @chatPhotoSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'Where should we pick the photo from?'**
  String get chatPhotoSourceTitle;

  /// No description provided for @chatTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get chatTakePhoto;

  /// No description provided for @chatChooseGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get chatChooseGallery;

  /// No description provided for @chatPhotoSent.
  ///
  /// In en, this message translates to:
  /// **'Checking your dish'**
  String get chatPhotoSent;

  /// No description provided for @chatPhotoStatusOnTrack.
  ///
  /// In en, this message translates to:
  /// **'On track'**
  String get chatPhotoStatusOnTrack;

  /// No description provided for @chatPhotoStatusNotSure.
  ///
  /// In en, this message translates to:
  /// **'Not sure'**
  String get chatPhotoStatusNotSure;

  /// No description provided for @chatPhotoStatusCheck.
  ///
  /// In en, this message translates to:
  /// **'Check this'**
  String get chatPhotoStatusCheck;

  /// No description provided for @chatPhotoOpenStep.
  ///
  /// In en, this message translates to:
  /// **'Open this step'**
  String get chatPhotoOpenStep;

  /// No description provided for @chatPhotoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Photo preview is unavailable.'**
  String get chatPhotoUnavailable;

  /// No description provided for @chatChooseIngredient.
  ///
  /// In en, this message translates to:
  /// **'Which ingredient do you need to replace?'**
  String get chatChooseIngredient;

  /// No description provided for @chatNoIngredients.
  ///
  /// In en, this message translates to:
  /// **'This recipe doesn\'t have ingredients to replace yet.'**
  String get chatNoIngredients;

  /// No description provided for @chatNoSubstitutions.
  ///
  /// In en, this message translates to:
  /// **'Bowly couldn\'t find a good substitute for this ingredient yet.'**
  String get chatNoSubstitutions;

  /// No description provided for @chatNoIngredientFor.
  ///
  /// In en, this message translates to:
  /// **'I don\'t have {ingredient}'**
  String chatNoIngredientFor(String ingredient);

  /// No description provided for @chatSubstitutionTitle.
  ///
  /// In en, this message translates to:
  /// **'{ingredient} substitution'**
  String chatSubstitutionTitle(String ingredient);

  /// No description provided for @chatTasteTweakTitle.
  ///
  /// In en, this message translates to:
  /// **'Taste tweak'**
  String get chatTasteTweakTitle;

  /// No description provided for @chatChangeAmount.
  ///
  /// In en, this message translates to:
  /// **'{name} {from} → {to}'**
  String chatChangeAmount(String name, String from, String to);

  /// No description provided for @chatApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get chatApply;

  /// No description provided for @chatNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get chatNotNow;

  /// No description provided for @chatUseThis.
  ///
  /// In en, this message translates to:
  /// **'Use this'**
  String get chatUseThis;

  /// No description provided for @chatNotNowAck.
  ///
  /// In en, this message translates to:
  /// **'No changes made. Your recipe stays as it is.'**
  String get chatNotNowAck;

  /// No description provided for @chatChangesApplied.
  ///
  /// In en, this message translates to:
  /// **'Your recipe has been updated.'**
  String get chatChangesApplied;

  /// No description provided for @chatErrorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Bowly couldn\'t finish that. Please try again.'**
  String get chatErrorGeneric;

  /// No description provided for @chatErrorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Bowly can\'t reach the kitchen. Check your connection and retry.'**
  String get chatErrorNetwork;

  /// No description provided for @chatErrorMissingRecipe.
  ///
  /// In en, this message translates to:
  /// **'Bowly couldn\'t find that recipe. Please reopen it.'**
  String get chatErrorMissingRecipe;

  /// No description provided for @chatPhotoPickFailed.
  ///
  /// In en, this message translates to:
  /// **'Bowly couldn\'t open that photo. Please try again.'**
  String get chatPhotoPickFailed;

  /// No description provided for @chatMatchedStep.
  ///
  /// In en, this message translates to:
  /// **'Matched step'**
  String get chatMatchedStep;

  /// No description provided for @chatUnknownIngredient.
  ///
  /// In en, this message translates to:
  /// **'Ingredient'**
  String get chatUnknownIngredient;

  /// No description provided for @routePlaceholderMessage.
  ///
  /// In en, this message translates to:
  /// **'This kitchen is still being set up.'**
  String get routePlaceholderMessage;

  /// No description provided for @routeBackHome.
  ///
  /// In en, this message translates to:
  /// **'Back to My Bowl'**
  String get routeBackHome;

  /// No description provided for @ingredientsTab.
  ///
  /// In en, this message translates to:
  /// **'Ingredients'**
  String get ingredientsTab;

  /// No description provided for @stepsTab.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get stepsTab;

  /// No description provided for @originalTab.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get originalTab;

  /// No description provided for @howWeMixedItTab.
  ///
  /// In en, this message translates to:
  /// **'How we mixed it'**
  String get howWeMixedItTab;

  /// No description provided for @detailTabComingSoon.
  ///
  /// In en, this message translates to:
  /// **'This part of the recipe is coming soon.'**
  String get detailTabComingSoon;

  /// No description provided for @playSegment.
  ///
  /// In en, this message translates to:
  /// **'Play segment'**
  String get playSegment;

  /// No description provided for @noRecipeSteps.
  ///
  /// In en, this message translates to:
  /// **'This recipe doesn\'t have any steps yet.'**
  String get noRecipeSteps;

  /// No description provided for @originalRecordingTitle.
  ///
  /// In en, this message translates to:
  /// **'Dadi\'s voice note'**
  String get originalRecordingTitle;

  /// No description provided for @recordedIn.
  ///
  /// In en, this message translates to:
  /// **'Recorded in {language}'**
  String recordedIn(String language);

  /// No description provided for @playRecording.
  ///
  /// In en, this message translates to:
  /// **'Play recording'**
  String get playRecording;

  /// No description provided for @pauseRecording.
  ///
  /// In en, this message translates to:
  /// **'Pause recording'**
  String get pauseRecording;

  /// No description provided for @mockAudioUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Playback is turned off for this demo recording.'**
  String get mockAudioUnavailable;

  /// No description provided for @audioReadyNote.
  ///
  /// In en, this message translates to:
  /// **'Play the original recording.'**
  String get audioReadyNote;

  /// No description provided for @audioUnavailable.
  ///
  /// In en, this message translates to:
  /// **'A playable recording isn\'t available right now.'**
  String get audioUnavailable;

  /// No description provided for @captionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Captions'**
  String get captionsLabel;

  /// No description provided for @transcriptHeading.
  ///
  /// In en, this message translates to:
  /// **'What dadi said'**
  String get transcriptHeading;

  /// No description provided for @transcriptUnavailable.
  ///
  /// In en, this message translates to:
  /// **'There isn\'t a transcript for this recording yet.'**
  String get transcriptUnavailable;

  /// No description provided for @mixedSummaryUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The recipe summary isn\'t available yet.'**
  String get mixedSummaryUnavailable;

  /// No description provided for @parentRecipesHeading.
  ///
  /// In en, this message translates to:
  /// **'Recipes in this mix'**
  String get parentRecipesHeading;

  /// No description provided for @loadingParentRecipes.
  ///
  /// In en, this message translates to:
  /// **'Loading the original recipes'**
  String get loadingParentRecipes;

  /// No description provided for @parentRecipesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Bowly couldn\'t load the recipes in this mix.'**
  String get parentRecipesLoadFailed;

  /// No description provided for @servingsLabel.
  ///
  /// In en, this message translates to:
  /// **'servings'**
  String get servingsLabel;

  /// No description provided for @customServings.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get customServings;

  /// No description provided for @startCooking.
  ///
  /// In en, this message translates to:
  /// **'Start cooking'**
  String get startCooking;

  /// No description provided for @askBowly.
  ///
  /// In en, this message translates to:
  /// **'Ask Bowly'**
  String get askBowly;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @recipeOptions.
  ///
  /// In en, this message translates to:
  /// **'Recipe options'**
  String get recipeOptions;

  /// No description provided for @editRecipeTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit title'**
  String get editRecipeTitle;

  /// No description provided for @deleteRecipe.
  ///
  /// In en, this message translates to:
  /// **'Delete recipe'**
  String get deleteRecipe;

  /// No description provided for @deleteRecipeConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Toss this recipe?'**
  String get deleteRecipeConfirmTitle;

  /// No description provided for @deleteRecipeConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'This will remove it from your bowl. Are you sure?'**
  String get deleteRecipeConfirmMessage;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @requiredField.
  ///
  /// In en, this message translates to:
  /// **'Please add a title.'**
  String get requiredField;

  /// No description provided for @recipeTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Recipe title'**
  String get recipeTitleLabel;

  /// No description provided for @invalidServings.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number greater than zero.'**
  String get invalidServings;

  /// No description provided for @quantityLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get quantityLabel;

  /// No description provided for @ingredientNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get ingredientNote;

  /// No description provided for @invalidQuantity.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount or leave it blank.'**
  String get invalidQuantity;

  /// No description provided for @itemsNeedInput.
  ///
  /// In en, this message translates to:
  /// **'{count} items need your input'**
  String itemsNeedInput(int count);

  /// No description provided for @noIngredients.
  ///
  /// In en, this message translates to:
  /// **'This recipe doesn\'t have any ingredients yet.'**
  String get noIngredients;

  /// No description provided for @progressSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Bowly couldn\'t save your checklist.'**
  String get progressSaveFailed;

  /// No description provided for @recipeLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Bowly couldn\'t open this recipe. Please try again.'**
  String get recipeLoadFailed;

  /// No description provided for @recipeActionFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'The kitchen hit a snag.'**
  String get recipeActionFailedTitle;

  /// No description provided for @recipeActionFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'That change wasn\'t saved. Please try again.'**
  String get recipeActionFailedMessage;

  /// No description provided for @translating.
  ///
  /// In en, this message translates to:
  /// **'Translating…'**
  String get translating;

  /// No description provided for @translationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Hindi isn\'t ready — Retry'**
  String get translationUnavailable;

  /// No description provided for @welcomeLogo.
  ///
  /// In en, this message translates to:
  /// **'OLD\nBOWL'**
  String get welcomeLogo;

  /// No description provided for @welcomeTagline.
  ///
  /// In en, this message translates to:
  /// **'Preserving Traditions, One Recipe at a Time'**
  String get welcomeTagline;

  /// No description provided for @welcomeRecordCard.
  ///
  /// In en, this message translates to:
  /// **'Record dadi cooking'**
  String get welcomeRecordCard;

  /// No description provided for @welcomeCookCard.
  ///
  /// In en, this message translates to:
  /// **'We write it down, you cook it'**
  String get welcomeCookCard;

  /// No description provided for @welcomeEnglishChoice.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get welcomeEnglishChoice;

  /// No description provided for @welcomeHindiChoice.
  ///
  /// In en, this message translates to:
  /// **'हिन्दी'**
  String get welcomeHindiChoice;

  /// No description provided for @welcomeNext.
  ///
  /// In en, this message translates to:
  /// **'Next →'**
  String get welcomeNext;

  /// No description provided for @placeholderTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Old Bowl!'**
  String get placeholderTitle;

  /// No description provided for @placeholderMessage.
  ///
  /// In en, this message translates to:
  /// **'Your family\'s recipes, remembered.'**
  String get placeholderMessage;

  /// No description provided for @sortedProgress.
  ///
  /// In en, this message translates to:
  /// **'{completed} of {total} sorted'**
  String sortedProgress(int completed, int total);

  /// No description provided for @stageProgressPending.
  ///
  /// In en, this message translates to:
  /// **'Step {step}, pending'**
  String stageProgressPending(int step);

  /// No description provided for @stageProgressCurrent.
  ///
  /// In en, this message translates to:
  /// **'Step {step}, current'**
  String stageProgressCurrent(int step);

  /// No description provided for @stageProgressCompleted.
  ///
  /// In en, this message translates to:
  /// **'Step {step}, completed'**
  String stageProgressCompleted(int step);

  /// No description provided for @feedbackSuccess.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get feedbackSuccess;

  /// No description provided for @feedbackWarning.
  ///
  /// In en, this message translates to:
  /// **'Needs your attention'**
  String get feedbackWarning;

  /// No description provided for @feedbackError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get feedbackError;

  /// No description provided for @feedbackInfo.
  ///
  /// In en, this message translates to:
  /// **'Information'**
  String get feedbackInfo;

  /// No description provided for @closeLabel.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeLabel;

  /// No description provided for @adjustToTaste.
  ///
  /// In en, this message translates to:
  /// **'Adjust to taste'**
  String get adjustToTaste;

  /// No description provided for @assumed.
  ///
  /// In en, this message translates to:
  /// **'assumed'**
  String get assumed;

  /// No description provided for @editBaseline.
  ///
  /// In en, this message translates to:
  /// **'Edit baseline'**
  String get editBaseline;

  /// No description provided for @approximateQuantity.
  ///
  /// In en, this message translates to:
  /// **'about {quantity}'**
  String approximateQuantity(String quantity);

  /// No description provided for @toTaste.
  ///
  /// In en, this message translates to:
  /// **'to taste'**
  String get toTaste;

  /// No description provided for @unitTsp.
  ///
  /// In en, this message translates to:
  /// **'tsp'**
  String get unitTsp;

  /// No description provided for @unitTbsp.
  ///
  /// In en, this message translates to:
  /// **'tbsp'**
  String get unitTbsp;

  /// No description provided for @unitCup.
  ///
  /// In en, this message translates to:
  /// **'cup'**
  String get unitCup;

  /// No description provided for @unitMl.
  ///
  /// In en, this message translates to:
  /// **'ml'**
  String get unitMl;

  /// No description provided for @unitL.
  ///
  /// In en, this message translates to:
  /// **'l'**
  String get unitL;

  /// No description provided for @unitG.
  ///
  /// In en, this message translates to:
  /// **'g'**
  String get unitG;

  /// No description provided for @unitKg.
  ///
  /// In en, this message translates to:
  /// **'kg'**
  String get unitKg;

  /// No description provided for @unitPiece.
  ///
  /// In en, this message translates to:
  /// **'piece'**
  String get unitPiece;

  /// No description provided for @unitPinch.
  ///
  /// In en, this message translates to:
  /// **'pinch'**
  String get unitPinch;

  /// No description provided for @unitHandful.
  ///
  /// In en, this message translates to:
  /// **'handful'**
  String get unitHandful;

  /// No description provided for @unitOther.
  ///
  /// In en, this message translates to:
  /// **'unit'**
  String get unitOther;

  /// No description provided for @increaseServings.
  ///
  /// In en, this message translates to:
  /// **'Increase servings'**
  String get increaseServings;

  /// No description provided for @decreaseServings.
  ///
  /// In en, this message translates to:
  /// **'Decrease servings'**
  String get decreaseServings;

  /// No description provided for @editIngredient.
  ///
  /// In en, this message translates to:
  /// **'Edit ingredient'**
  String get editIngredient;

  /// No description provided for @markIngredientComplete.
  ///
  /// In en, this message translates to:
  /// **'Mark {name} complete'**
  String markIngredientComplete(String name);

  /// No description provided for @markIngredientIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Mark {name} incomplete'**
  String markIngredientIncomplete(String name);

  /// No description provided for @recipeReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get recipeReady;

  /// No description provided for @recipeNeedsInput.
  ///
  /// In en, this message translates to:
  /// **'Needs your input'**
  String get recipeNeedsInput;

  /// No description provided for @recipeCooking.
  ///
  /// In en, this message translates to:
  /// **'Cooking up…'**
  String get recipeCooking;

  /// No description provided for @recipeFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get recipeFailed;

  /// No description provided for @navMyBowl.
  ///
  /// In en, this message translates to:
  /// **'My Bowl'**
  String get navMyBowl;

  /// No description provided for @navAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get navAdd;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @openGallery.
  ///
  /// In en, this message translates to:
  /// **'Open widget gallery'**
  String get openGallery;

  /// No description provided for @galleryTitle.
  ///
  /// In en, this message translates to:
  /// **'Widget gallery'**
  String get galleryTitle;

  /// No description provided for @galleryTextScale.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get galleryTextScale;

  /// No description provided for @galleryButtons.
  ///
  /// In en, this message translates to:
  /// **'BowlyButton'**
  String get galleryButtons;

  /// No description provided for @galleryCards.
  ///
  /// In en, this message translates to:
  /// **'StickerCard and RecipeCard'**
  String get galleryCards;

  /// No description provided for @galleryChips.
  ///
  /// In en, this message translates to:
  /// **'PopChip'**
  String get galleryChips;

  /// No description provided for @galleryInputs.
  ///
  /// In en, this message translates to:
  /// **'BowlyInput'**
  String get galleryInputs;

  /// No description provided for @galleryProgress.
  ///
  /// In en, this message translates to:
  /// **'BowlyProgress and StageProgress'**
  String get galleryProgress;

  /// No description provided for @galleryFeedback.
  ///
  /// In en, this message translates to:
  /// **'BowlyToast and BowlyDialog'**
  String get galleryFeedback;

  /// No description provided for @galleryNavigation.
  ///
  /// In en, this message translates to:
  /// **'BowlyNavBar'**
  String get galleryNavigation;

  /// No description provided for @galleryQuantities.
  ///
  /// In en, this message translates to:
  /// **'QuantityText and VagueBadge'**
  String get galleryQuantities;

  /// No description provided for @galleryBadges.
  ///
  /// In en, this message translates to:
  /// **'AssumedBadge'**
  String get galleryBadges;

  /// No description provided for @galleryServings.
  ///
  /// In en, this message translates to:
  /// **'ServingsStepper'**
  String get galleryServings;

  /// No description provided for @galleryChecklist.
  ///
  /// In en, this message translates to:
  /// **'ChecklistTile'**
  String get galleryChecklist;

  /// No description provided for @galleryCues.
  ///
  /// In en, this message translates to:
  /// **'CueSticker'**
  String get galleryCues;

  /// No description provided for @galleryRecipes.
  ///
  /// In en, this message translates to:
  /// **'RecipeCard statuses'**
  String get galleryRecipes;

  /// No description provided for @galleryEmptyState.
  ///
  /// In en, this message translates to:
  /// **'EmptyState'**
  String get galleryEmptyState;

  /// No description provided for @galleryUncertainty.
  ///
  /// In en, this message translates to:
  /// **'UncertaintyCard'**
  String get galleryUncertainty;

  /// No description provided for @galleryChat.
  ///
  /// In en, this message translates to:
  /// **'ChatBubble'**
  String get galleryChat;

  /// No description provided for @galleryPrimary.
  ///
  /// In en, this message translates to:
  /// **'Primary'**
  String get galleryPrimary;

  /// No description provided for @gallerySecondary.
  ///
  /// In en, this message translates to:
  /// **'Secondary'**
  String get gallerySecondary;

  /// No description provided for @galleryAccent.
  ///
  /// In en, this message translates to:
  /// **'Accent'**
  String get galleryAccent;

  /// No description provided for @galleryGhost.
  ///
  /// In en, this message translates to:
  /// **'Ghost'**
  String get galleryGhost;

  /// No description provided for @galleryDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get galleryDisabled;

  /// No description provided for @galleryCardLabel.
  ///
  /// In en, this message translates to:
  /// **'A little kitchen joy'**
  String get galleryCardLabel;

  /// No description provided for @galleryUnselected.
  ///
  /// In en, this message translates to:
  /// **'Unselected'**
  String get galleryUnselected;

  /// No description provided for @gallerySelected.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get gallerySelected;

  /// No description provided for @galleryInputHint.
  ///
  /// In en, this message translates to:
  /// **'Add a note'**
  String get galleryInputHint;

  /// No description provided for @galleryInputError.
  ///
  /// In en, this message translates to:
  /// **'Please check this detail.'**
  String get galleryInputError;

  /// No description provided for @galleryStage.
  ///
  /// In en, this message translates to:
  /// **'Listening to dadi…'**
  String get galleryStage;

  /// No description provided for @galleryDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'A small preview of this feedback dialog.'**
  String get galleryDialogMessage;

  /// No description provided for @playEvidence.
  ///
  /// In en, this message translates to:
  /// **'Hear dadi'**
  String get playEvidence;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @customAmountHint.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount'**
  String get customAmountHint;

  /// No description provided for @galleryUncertaintyQuestion.
  ///
  /// In en, this message translates to:
  /// **'Dadi said “thoda sa”. How much was it?'**
  String get galleryUncertaintyQuestion;

  /// No description provided for @galleryOptionHalfCup.
  ///
  /// In en, this message translates to:
  /// **'½ cup'**
  String get galleryOptionHalfCup;

  /// No description provided for @galleryOptionThreeQuarterCup.
  ///
  /// In en, this message translates to:
  /// **'¾ cup'**
  String get galleryOptionThreeQuarterCup;

  /// No description provided for @galleryOptionTaste.
  ///
  /// In en, this message translates to:
  /// **'Keep to taste'**
  String get galleryOptionTaste;

  /// No description provided for @galleryMismatchQuestion.
  ///
  /// In en, this message translates to:
  /// **'Dadi said 3 tbsp, but the video looks like about 2. Which one?'**
  String get galleryMismatchQuestion;

  /// No description provided for @galleryMismatchAudio.
  ///
  /// In en, this message translates to:
  /// **'3 tbsp (audio)'**
  String get galleryMismatchAudio;

  /// No description provided for @galleryMismatchVideo.
  ///
  /// In en, this message translates to:
  /// **'2 tbsp (video)'**
  String get galleryMismatchVideo;

  /// No description provided for @galleryFrameLabel.
  ///
  /// In en, this message translates to:
  /// **'Video frame'**
  String get galleryFrameLabel;

  /// No description provided for @galleryQuantityName.
  ///
  /// In en, this message translates to:
  /// **'Sugar'**
  String get galleryQuantityName;

  /// No description provided for @galleryCueVisual.
  ///
  /// In en, this message translates to:
  /// **'Look for a deeper orange colour.'**
  String get galleryCueVisual;

  /// No description provided for @galleryCueTime.
  ///
  /// In en, this message translates to:
  /// **'Let it simmer for five minutes.'**
  String get galleryCueTime;

  /// No description provided for @galleryRecipeTitle.
  ///
  /// In en, this message translates to:
  /// **'Dadi’s gajar halwa'**
  String get galleryRecipeTitle;

  /// No description provided for @galleryEmptyHeadline.
  ///
  /// In en, this message translates to:
  /// **'Your bowl is empty. Let’s add dadi’s first recipe!'**
  String get galleryEmptyHeadline;

  /// No description provided for @galleryEmptyAction.
  ///
  /// In en, this message translates to:
  /// **'Add a recipe'**
  String get galleryEmptyAction;

  /// No description provided for @galleryChatUser.
  ///
  /// In en, this message translates to:
  /// **'Can I make it less sweet?'**
  String get galleryChatUser;

  /// No description provided for @galleryChatBowly.
  ///
  /// In en, this message translates to:
  /// **'Of course! Add a little less sugar, thoda sa at a time.'**
  String get galleryChatBowly;

  /// No description provided for @gallerySaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get gallerySaved;

  /// No description provided for @galleryEditApplied.
  ///
  /// In en, this message translates to:
  /// **'Edit action selected'**
  String get galleryEditApplied;

  /// No description provided for @backLabel.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get backLabel;

  /// No description provided for @galleryToastMessage.
  ///
  /// In en, this message translates to:
  /// **'Shabaash! Your recipe is ready.'**
  String get galleryToastMessage;

  /// No description provided for @galleryCarrots.
  ///
  /// In en, this message translates to:
  /// **'Carrots'**
  String get galleryCarrots;

  /// No description provided for @galleryMilk.
  ///
  /// In en, this message translates to:
  /// **'Milk'**
  String get galleryMilk;

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Dadi said thoda sa…'**
  String get reviewTitle;

  /// No description provided for @reviewNeedsInput.
  ///
  /// In en, this message translates to:
  /// **'Needs your input'**
  String get reviewNeedsInput;

  /// No description provided for @reviewSaveNext.
  ///
  /// In en, this message translates to:
  /// **'Save & Next →'**
  String get reviewSaveNext;

  /// No description provided for @reviewDone.
  ///
  /// In en, this message translates to:
  /// **'Done, see recipe'**
  String get reviewDone;

  /// No description provided for @reviewEvidenceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Transcript snippet unavailable.'**
  String get reviewEvidenceUnavailable;

  /// No description provided for @reviewAudioFailed.
  ///
  /// In en, this message translates to:
  /// **'Bowly couldn\'t play that part of the recording.'**
  String get reviewAudioFailed;

  /// No description provided for @reviewVideoMismatch.
  ///
  /// In en, this message translates to:
  /// **'Video mismatch'**
  String get reviewVideoMismatch;

  /// No description provided for @reviewClip.
  ///
  /// In en, this message translates to:
  /// **'Clip'**
  String get reviewClip;

  /// No description provided for @reviewFrameUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Video frame unavailable'**
  String get reviewFrameUnavailable;

  /// No description provided for @reviewMismatchMyOwn.
  ///
  /// In en, this message translates to:
  /// **'My own'**
  String get reviewMismatchMyOwn;

  /// No description provided for @reviewMismatchAudioOption.
  ///
  /// In en, this message translates to:
  /// **'Audio: {quantity}'**
  String reviewMismatchAudioOption(String quantity);

  /// No description provided for @reviewMismatchVideoOption.
  ///
  /// In en, this message translates to:
  /// **'Video: ~{quantity}'**
  String reviewMismatchVideoOption(String quantity);

  /// No description provided for @reviewMismatchQuestion.
  ///
  /// In en, this message translates to:
  /// **'Dadi said {audioAmount} {ingredient}, but the video looks like {videoAmount}. Which one?'**
  String reviewMismatchQuestion(
    String audioAmount,
    String ingredient,
    String videoAmount,
  );

  /// No description provided for @reviewMismatchFallbackQuestion.
  ///
  /// In en, this message translates to:
  /// **'The video appears to show a different amount for {ingredient}. Which amount should we use?'**
  String reviewMismatchFallbackQuestion(String ingredient);

  /// No description provided for @reviewMismatchIngredientFallback.
  ///
  /// In en, this message translates to:
  /// **'this ingredient'**
  String get reviewMismatchIngredientFallback;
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
      <String>['en', 'hi'].contains(locale.languageCode);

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
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
