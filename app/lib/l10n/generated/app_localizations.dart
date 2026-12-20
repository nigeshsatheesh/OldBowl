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

  /// No description provided for @routeSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get routeSettingsTitle;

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

  /// No description provided for @routeChatTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask Bowly'**
  String get routeChatTitle;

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
