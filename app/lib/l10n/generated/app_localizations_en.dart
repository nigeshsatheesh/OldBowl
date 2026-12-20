// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Old Bowl';

  @override
  String get languageToggleLabel => 'Language';

  @override
  String get englishLanguage => 'English';

  @override
  String get hindiLanguage => 'Hindi';

  @override
  String get homePlaceholderTitle => 'Namaste! What\'s cooking today?';

  @override
  String get homePlaceholderMessage =>
      'Your bowl is ready for dadi\'s recipes.';

  @override
  String get homeGreeting => 'Namaste!';

  @override
  String get homeGreetingSubtitle => 'What\'s cooking today?';

  @override
  String get homeEmptyHeadline =>
      'Your bowl is empty. Let\'s add dadi\'s first recipe!';

  @override
  String get homeAddRecipe => 'Add dadi\'s recipe';

  @override
  String get mixRecipes => 'Mix recipes';

  @override
  String get homeLoadError =>
      'Bowly couldn\'t load your recipes. Please try again.';

  @override
  String get retry => 'Retry';

  @override
  String get routeAddTitle => 'Add a recipe';

  @override
  String get addRecipeTitle => 'Add dadi\'s recipe';

  @override
  String get addRecipeLanguagePrompt => 'What language did dadi speak?';

  @override
  String get addRecipeRecordHint => 'Tap the mic and let dadi cook';

  @override
  String get addRecipeRecordingHint => 'Tap again when dadi is done';

  @override
  String get addRecipePermissionTitle => 'May we borrow the mic?';

  @override
  String get addRecipePermissionMessage =>
      'Bowly needs microphone access to save dadi\'s kitchen stories.';

  @override
  String get addRecipeAllowMicrophone => 'Let\'s record';

  @override
  String get addRecipeNotNow => 'Not now';

  @override
  String get addRecipeMicrophoneDenied =>
      'Microphone access is off. You can still add an audio file.';

  @override
  String get addRecipeRecordingFailed =>
      'Bowly couldn\'t start the recording. Please try again.';

  @override
  String get addRecipeUploadAudio => 'Or upload audio';

  @override
  String get addRecipeUploadDetails =>
      'MP3, M4A, WAV, AAC or OGG · up to 25 MB';

  @override
  String get addRecipeSelectedAudio => 'Audio ready';

  @override
  String get addRecipeChangeAudio => 'Choose a different file';

  @override
  String get addRecipeAudioTooLarge =>
      'That audio is over 25 MB. Please choose a smaller file.';

  @override
  String get addRecipeUnsupportedAudio =>
      'Please choose an MP3, M4A, WAV, AAC or OGG audio file.';

  @override
  String get addRecipeFilePickerFailed =>
      'Bowly couldn\'t open that audio file. Please try again.';

  @override
  String get addRecipeVideoToggle => 'I also have a video';

  @override
  String get addRecipeUploadVideo => 'Choose a video';

  @override
  String addRecipeVideoUploadDetails(int maxSizeMb) {
    return 'MP4 or MOV · up to $maxSizeMb MB';
  }

  @override
  String get addRecipeSelectedVideo => 'Video ready';

  @override
  String addRecipeVideoTooLarge(int maxSizeMb) {
    return 'That video is over $maxSizeMb MB. Please choose a smaller file.';
  }

  @override
  String get addRecipeUnsupportedVideo =>
      'Please choose an MP4 or MOV video file.';

  @override
  String get addRecipeVideoPickerFailed =>
      'Bowly couldn\'t open that video. Please try again.';

  @override
  String get addRecipeVideoRequired =>
      'Choose a video or switch off the video option first.';

  @override
  String get addRecipeTitleOptional => 'Recipe title (optional)';

  @override
  String get addRecipeTitleHint => 'What does dadi call this dish?';

  @override
  String get addRecipeCookItUp => 'Cook it up!';

  @override
  String get addRecipeAudioRequired => 'Record or choose an audio file first.';

  @override
  String get addRecipeSubmitFailed =>
      'Bowly couldn\'t send that recipe. Please try again.';

  @override
  String get processingTitle => 'Bowly is cooking it up!';

  @override
  String get processingIllustrationLabel => 'A little pot, a lot of love';

  @override
  String get processingStageDenoising => 'Cleaning the kitchen noise';

  @override
  String get processingStageTranscribing => 'Listening to dadi';

  @override
  String get processingStageExtracting => 'Reading the recipe';

  @override
  String get processingStageUncertainty => 'Spotting the \"thoda sa\"s';

  @override
  String get processingStageVerifyingVideo => 'Watching the video…';

  @override
  String get processingStageTranslating => 'Translating';

  @override
  String get processingStageFinalising => 'Plating up';

  @override
  String processingStepCounter(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get processingFooter => 'You can leave, we\'ll keep cooking.';

  @override
  String get processingGoHome => 'Go Home';

  @override
  String get processingFailedTitle => 'The kitchen hit a snag.';

  @override
  String get processingFailedMessage =>
      'Bowly couldn\'t finish this recipe just now.';

  @override
  String get processingTryAgain => 'Try again';

  @override
  String get processingChangeFile => 'Change file';

  @override
  String get processingRetryFailed =>
      'Bowly couldn\'t restart the recipe. Please try again.';

  @override
  String get processingLoadFailed =>
      'Bowly couldn\'t check on this recipe. Please retry.';

  @override
  String get routeSettingsTitle => 'Settings';

  @override
  String get settingsHeaderSubtitle => 'Your kitchen, your rules';

  @override
  String get settingsLanguageTitle => 'Language';

  @override
  String get settingsTasteTitle => 'Taste preferences';

  @override
  String get settingsTasteTextLabel => 'Cooking style note';

  @override
  String get settingsTasteTextHint => 'Home-style, light on ghee';

  @override
  String get settingsSweetness => 'Sweetness';

  @override
  String get settingsSpice => 'Spice level';

  @override
  String get settingsAvoidTitle => 'Avoid ingredients';

  @override
  String get settingsAvoidHint => 'Add ingredient (e.g. peanuts)';

  @override
  String get settingsAddTag => 'Add';

  @override
  String get settingsAboutTitle => 'About Old Bowl';

  @override
  String get settingsLoading => 'Loading your settings';

  @override
  String get settingsLoadFailed =>
      'Bowly couldn\'t load your settings. Please try again.';

  @override
  String get settingsSaveFailed =>
      'Bowly couldn\'t save your settings. Please try again.';

  @override
  String get settingsSaved => 'Your preferences are saved.';

  @override
  String get settingsSaving => 'Saving…';

  @override
  String get settingsLevelUnset => 'Not set';

  @override
  String get settingsLevelMild => 'Mild';

  @override
  String get settingsLevelLow => 'Low';

  @override
  String get settingsLevelMedium => 'Medium';

  @override
  String get settingsLevelHigh => 'High';

  @override
  String settingsSliderValue(String name, String value) {
    return '$name: $value';
  }

  @override
  String get routeReviewTitle => 'Recipe review';

  @override
  String get routeRecipeTitle => 'Recipe';

  @override
  String get routeCookTitle => 'Cook mode';

  @override
  String get cookLoading => 'Getting the kitchen ready…';

  @override
  String get cookLoadFailed =>
      'Bowly couldn\'t open Cook Mode. Please try again.';

  @override
  String cookStepCounter(int step, int total) {
    return 'Step $step/$total';
  }

  @override
  String get cookNoSteps => 'There are no steps for this recipe yet.';

  @override
  String get cookExit => 'Exit Cook Mode';

  @override
  String get cookPreviousStep => 'Previous step';

  @override
  String get cookNextStep => 'Next step';

  @override
  String get cookReplayStep => 'Replay this step';

  @override
  String get cookPlay => 'Play';

  @override
  String get cookPause => 'Pause';

  @override
  String get cookDemoPlayback => 'Demo playback';

  @override
  String get cookVoiceLabel => 'Dadi\'s voice';

  @override
  String cookPlaybackCounter(String elapsed, String total) {
    return '$elapsed / $total';
  }

  @override
  String cookSeekPosition(String time) {
    return 'Playback position $time';
  }

  @override
  String get cookCaptionsOn => 'Captions on';

  @override
  String get cookCaptionsOff => 'Captions off';

  @override
  String get cookCaptionUnavailable => 'No caption for this moment.';

  @override
  String cookIngredientsForStep(int count) {
    return 'Ingredients for this step ($count)';
  }

  @override
  String get cookNoIngredients => 'No ingredients are listed for this step.';

  @override
  String get cookPlaybackFailed =>
      'Bowly couldn\'t play this media. You can still move through the steps.';

  @override
  String get cookProgressSaveFailed =>
      'Bowly couldn\'t save your cooking progress. Please retry.';

  @override
  String get cookWakeLockUnavailable =>
      'The screen may turn off while you cook.';

  @override
  String get routeChatTitle => 'Ask Bowly';

  @override
  String get chatGreeting =>
      'Namaste! Need a swap, taste tweak, or a quick check on your halwa?';

  @override
  String get chatTyping => 'Bowly is stirring…';

  @override
  String get chatQuickMakeLessSweet => 'Make it less sweet';

  @override
  String get chatQuickNoIngredient => 'I don\'t have an ingredient';

  @override
  String get chatQuickCheckDish => 'Check my dish 📸';

  @override
  String get chatQuickWhyStep => 'Why this step?';

  @override
  String chatCurrentStepContext(String step) {
    return 'Current step: $step';
  }

  @override
  String get chatInputHint => 'Ask Bowly anything…';

  @override
  String get chatSendMessage => 'Send message';

  @override
  String get chatPickPhoto => 'Add a dish photo';

  @override
  String get chatPhotoSourceTitle => 'Where should we pick the photo from?';

  @override
  String get chatTakePhoto => 'Take a photo';

  @override
  String get chatChooseGallery => 'Choose from gallery';

  @override
  String get chatPhotoSent => 'Checking your dish';

  @override
  String get chatPhotoStatusOnTrack => 'On track';

  @override
  String get chatPhotoStatusNotSure => 'Not sure';

  @override
  String get chatPhotoStatusCheck => 'Check this';

  @override
  String get chatPhotoOpenStep => 'Open this step';

  @override
  String get chatPhotoUnavailable => 'Photo preview is unavailable.';

  @override
  String get chatChooseIngredient => 'Which ingredient do you need to replace?';

  @override
  String get chatNoIngredients =>
      'This recipe doesn\'t have ingredients to replace yet.';

  @override
  String get chatNoSubstitutions =>
      'Bowly couldn\'t find a good substitute for this ingredient yet.';

  @override
  String chatNoIngredientFor(String ingredient) {
    return 'I don\'t have $ingredient';
  }

  @override
  String chatSubstitutionTitle(String ingredient) {
    return '$ingredient substitution';
  }

  @override
  String get chatTasteTweakTitle => 'Taste tweak';

  @override
  String chatChangeAmount(String name, String from, String to) {
    return '$name $from → $to';
  }

  @override
  String get chatApply => 'Apply';

  @override
  String get chatNotNow => 'Not now';

  @override
  String get chatUseThis => 'Use this';

  @override
  String get chatNotNowAck => 'No changes made. Your recipe stays as it is.';

  @override
  String get chatChangesApplied => 'Your recipe has been updated.';

  @override
  String get chatErrorGeneric =>
      'Bowly couldn\'t finish that. Please try again.';

  @override
  String get chatErrorNetwork =>
      'Bowly can\'t reach the kitchen. Check your connection and retry.';

  @override
  String get chatErrorMissingRecipe =>
      'Bowly couldn\'t find that recipe. Please reopen it.';

  @override
  String get chatPhotoPickFailed =>
      'Bowly couldn\'t open that photo. Please try again.';

  @override
  String get chatMatchedStep => 'Matched step';

  @override
  String get chatUnknownIngredient => 'Ingredient';

  @override
  String get routePlaceholderMessage => 'This kitchen is still being set up.';

  @override
  String get routeBackHome => 'Back to My Bowl';

  @override
  String get ingredientsTab => 'Ingredients';

  @override
  String get stepsTab => 'Steps';

  @override
  String get originalTab => 'Original';

  @override
  String get howWeMixedItTab => 'How we mixed it';

  @override
  String get detailTabComingSoon => 'This part of the recipe is coming soon.';

  @override
  String get playSegment => 'Play segment';

  @override
  String get noRecipeSteps => 'This recipe doesn\'t have any steps yet.';

  @override
  String get originalRecordingTitle => 'Dadi\'s voice note';

  @override
  String recordedIn(String language) {
    return 'Recorded in $language';
  }

  @override
  String get playRecording => 'Play recording';

  @override
  String get pauseRecording => 'Pause recording';

  @override
  String get mockAudioUnavailable =>
      'Playback is turned off for this demo recording.';

  @override
  String get audioReadyNote => 'Play the original recording.';

  @override
  String get audioUnavailable =>
      'A playable recording isn\'t available right now.';

  @override
  String get captionsLabel => 'Captions';

  @override
  String get transcriptHeading => 'What dadi said';

  @override
  String get transcriptUnavailable =>
      'There isn\'t a transcript for this recording yet.';

  @override
  String get mixedSummaryUnavailable =>
      'The recipe summary isn\'t available yet.';

  @override
  String get parentRecipesHeading => 'Recipes in this mix';

  @override
  String get loadingParentRecipes => 'Loading the original recipes';

  @override
  String get parentRecipesLoadFailed =>
      'Bowly couldn\'t load the recipes in this mix.';

  @override
  String get servingsLabel => 'servings';

  @override
  String get customServings => 'Custom';

  @override
  String get startCooking => 'Start cooking';

  @override
  String get askBowly => 'Ask Bowly';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get recipeOptions => 'Recipe options';

  @override
  String get editRecipeTitle => 'Edit title';

  @override
  String get deleteRecipe => 'Delete recipe';

  @override
  String get deleteRecipeConfirmTitle => 'Toss this recipe?';

  @override
  String get deleteRecipeConfirmMessage =>
      'This will remove it from your bowl. Are you sure?';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get requiredField => 'Please add a title.';

  @override
  String get recipeTitleLabel => 'Recipe title';

  @override
  String get invalidServings => 'Enter a whole number greater than zero.';

  @override
  String get quantityLabel => 'Amount';

  @override
  String get ingredientNote => 'Note';

  @override
  String get invalidQuantity => 'Enter a valid amount or leave it blank.';

  @override
  String itemsNeedInput(int count) {
    return '$count items need your input';
  }

  @override
  String get noIngredients => 'This recipe doesn\'t have any ingredients yet.';

  @override
  String get progressSaveFailed => 'Bowly couldn\'t save your checklist.';

  @override
  String get recipeLoadFailed =>
      'Bowly couldn\'t open this recipe. Please try again.';

  @override
  String get recipeActionFailedTitle => 'The kitchen hit a snag.';

  @override
  String get recipeActionFailedMessage =>
      'That change wasn\'t saved. Please try again.';

  @override
  String get translating => 'Translating…';

  @override
  String get translationUnavailable => 'Hindi isn\'t ready — Retry';

  @override
  String get welcomeLogo => 'OLD\nBOWL';

  @override
  String get welcomeTagline => 'Preserving Traditions, One Recipe at a Time';

  @override
  String get welcomeRecordCard => 'Record dadi cooking';

  @override
  String get welcomeCookCard => 'We write it down, you cook it';

  @override
  String get welcomeEnglishChoice => 'English';

  @override
  String get welcomeHindiChoice => 'हिन्दी';

  @override
  String get welcomeNext => 'Next →';

  @override
  String get placeholderTitle => 'Welcome to Old Bowl!';

  @override
  String get placeholderMessage => 'Your family\'s recipes, remembered.';

  @override
  String sortedProgress(int completed, int total) {
    return '$completed of $total sorted';
  }

  @override
  String stageProgressPending(int step) {
    return 'Step $step, pending';
  }

  @override
  String stageProgressCurrent(int step) {
    return 'Step $step, current';
  }

  @override
  String stageProgressCompleted(int step) {
    return 'Step $step, completed';
  }

  @override
  String get feedbackSuccess => 'Success';

  @override
  String get feedbackWarning => 'Needs your attention';

  @override
  String get feedbackError => 'Something went wrong';

  @override
  String get feedbackInfo => 'Information';

  @override
  String get closeLabel => 'Close';

  @override
  String get adjustToTaste => 'Adjust to taste';

  @override
  String get assumed => 'assumed';

  @override
  String get editBaseline => 'Edit baseline';

  @override
  String approximateQuantity(String quantity) {
    return 'about $quantity';
  }

  @override
  String get toTaste => 'to taste';

  @override
  String get unitTsp => 'tsp';

  @override
  String get unitTbsp => 'tbsp';

  @override
  String get unitCup => 'cup';

  @override
  String get unitMl => 'ml';

  @override
  String get unitL => 'l';

  @override
  String get unitG => 'g';

  @override
  String get unitKg => 'kg';

  @override
  String get unitPiece => 'piece';

  @override
  String get unitPinch => 'pinch';

  @override
  String get unitHandful => 'handful';

  @override
  String get unitOther => 'unit';

  @override
  String get increaseServings => 'Increase servings';

  @override
  String get decreaseServings => 'Decrease servings';

  @override
  String get editIngredient => 'Edit ingredient';

  @override
  String markIngredientComplete(String name) {
    return 'Mark $name complete';
  }

  @override
  String markIngredientIncomplete(String name) {
    return 'Mark $name incomplete';
  }

  @override
  String get recipeReady => 'Ready';

  @override
  String get recipeNeedsInput => 'Needs your input';

  @override
  String get recipeCooking => 'Cooking up…';

  @override
  String get recipeFailed => 'Failed';

  @override
  String get navMyBowl => 'My Bowl';

  @override
  String get navAdd => 'Add';

  @override
  String get navSettings => 'Settings';

  @override
  String get openGallery => 'Open widget gallery';

  @override
  String get galleryTitle => 'Widget gallery';

  @override
  String get galleryTextScale => 'Text size';

  @override
  String get galleryButtons => 'BowlyButton';

  @override
  String get galleryCards => 'StickerCard and RecipeCard';

  @override
  String get galleryChips => 'PopChip';

  @override
  String get galleryInputs => 'BowlyInput';

  @override
  String get galleryProgress => 'BowlyProgress and StageProgress';

  @override
  String get galleryFeedback => 'BowlyToast and BowlyDialog';

  @override
  String get galleryNavigation => 'BowlyNavBar';

  @override
  String get galleryQuantities => 'QuantityText and VagueBadge';

  @override
  String get galleryBadges => 'AssumedBadge';

  @override
  String get galleryServings => 'ServingsStepper';

  @override
  String get galleryChecklist => 'ChecklistTile';

  @override
  String get galleryCues => 'CueSticker';

  @override
  String get galleryRecipes => 'RecipeCard statuses';

  @override
  String get galleryEmptyState => 'EmptyState';

  @override
  String get galleryUncertainty => 'UncertaintyCard';

  @override
  String get galleryChat => 'ChatBubble';

  @override
  String get galleryPrimary => 'Primary';

  @override
  String get gallerySecondary => 'Secondary';

  @override
  String get galleryAccent => 'Accent';

  @override
  String get galleryGhost => 'Ghost';

  @override
  String get galleryDisabled => 'Disabled';

  @override
  String get galleryCardLabel => 'A little kitchen joy';

  @override
  String get galleryUnselected => 'Unselected';

  @override
  String get gallerySelected => 'Selected';

  @override
  String get galleryInputHint => 'Add a note';

  @override
  String get galleryInputError => 'Please check this detail.';

  @override
  String get galleryStage => 'Listening to dadi…';

  @override
  String get galleryDialogMessage => 'A small preview of this feedback dialog.';

  @override
  String get playEvidence => 'Hear dadi';

  @override
  String get skip => 'Skip';

  @override
  String get customAmountHint => 'Enter an amount';

  @override
  String get galleryUncertaintyQuestion =>
      'Dadi said “thoda sa”. How much was it?';

  @override
  String get galleryOptionHalfCup => '½ cup';

  @override
  String get galleryOptionThreeQuarterCup => '¾ cup';

  @override
  String get galleryOptionTaste => 'Keep to taste';

  @override
  String get galleryMismatchQuestion =>
      'Dadi said 3 tbsp, but the video looks like about 2. Which one?';

  @override
  String get galleryMismatchAudio => '3 tbsp (audio)';

  @override
  String get galleryMismatchVideo => '2 tbsp (video)';

  @override
  String get galleryFrameLabel => 'Video frame';

  @override
  String get galleryQuantityName => 'Sugar';

  @override
  String get galleryCueVisual => 'Look for a deeper orange colour.';

  @override
  String get galleryCueTime => 'Let it simmer for five minutes.';

  @override
  String get galleryRecipeTitle => 'Dadi’s gajar halwa';

  @override
  String get galleryEmptyHeadline =>
      'Your bowl is empty. Let’s add dadi’s first recipe!';

  @override
  String get galleryEmptyAction => 'Add a recipe';

  @override
  String get galleryChatUser => 'Can I make it less sweet?';

  @override
  String get galleryChatBowly =>
      'Of course! Add a little less sugar, thoda sa at a time.';

  @override
  String get gallerySaved => 'Saved';

  @override
  String get galleryEditApplied => 'Edit action selected';

  @override
  String get backLabel => 'Back';

  @override
  String get galleryToastMessage => 'Shabaash! Your recipe is ready.';

  @override
  String get galleryCarrots => 'Carrots';

  @override
  String get galleryMilk => 'Milk';

  @override
  String get reviewTitle => 'Dadi said thoda sa…';

  @override
  String get reviewNeedsInput => 'Needs your input';

  @override
  String get reviewSaveNext => 'Save & Next →';

  @override
  String get reviewDone => 'Done, see recipe';

  @override
  String get reviewEvidenceUnavailable => 'Transcript snippet unavailable.';

  @override
  String get reviewAudioFailed =>
      'Bowly couldn\'t play that part of the recording.';

  @override
  String get reviewVideoMismatch => 'Video mismatch';

  @override
  String get reviewClip => 'Clip';

  @override
  String get reviewFrameUnavailable => 'Video frame unavailable';

  @override
  String get reviewMismatchMyOwn => 'My own';

  @override
  String reviewMismatchAudioOption(String quantity) {
    return 'Audio: $quantity';
  }

  @override
  String reviewMismatchVideoOption(String quantity) {
    return 'Video: ~$quantity';
  }

  @override
  String reviewMismatchQuestion(
    String audioAmount,
    String ingredient,
    String videoAmount,
  ) {
    return 'Dadi said $audioAmount $ingredient, but the video looks like $videoAmount. Which one?';
  }

  @override
  String reviewMismatchFallbackQuestion(String ingredient) {
    return 'The video appears to show a different amount for $ingredient. Which amount should we use?';
  }

  @override
  String get reviewMismatchIngredientFallback => 'this ingredient';
}
