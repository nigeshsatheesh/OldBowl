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
  String get routeSettingsTitle => 'Settings';

  @override
  String get routeReviewTitle => 'Recipe review';

  @override
  String get routeRecipeTitle => 'Recipe';

  @override
  String get routeCookTitle => 'Cook mode';

  @override
  String get routeChatTitle => 'Ask Bowly';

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
}
