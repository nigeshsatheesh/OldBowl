import 'enums.dart';

export 'enums.dart';

typedef JsonMap = Map<String, dynamic>;

T enumFromJson<T extends Enum>(List<T> values, Object? value, String field) {
  for (final item in values) {
    if (item.name == value) return item;
  }
  throw FormatException('Invalid $field: $value');
}

DateTime? _dateFromJson(Object? value) =>
    value == null ? null : DateTime.parse(value as String);

String? _dateToJson(DateTime? value) => value?.toUtc().toIso8601String();

class LocalizedText {
  const LocalizedText({required this.en, this.hi});

  final String? en;
  final String? hi;

  factory LocalizedText.fromJson(JsonMap json) =>
      LocalizedText(en: json['en'] as String?, hi: json['hi'] as String?);

  JsonMap toJson() => {'en': en, 'hi': hi};
}

class Quantity {
  const Quantity({
    this.value,
    required this.unit,
    this.qualifier,
    this.source,
    this.vagueText,
  });

  final num? value;
  final Unit unit;
  final Qualifier? qualifier;
  final QuantitySource? source;
  final String? vagueText;

  factory Quantity.fromJson(JsonMap json) => Quantity(
    value: json['value'] as num?,
    unit: enumFromJson(Unit.values, json['unit'], 'unit'),
    qualifier: json['qualifier'] == null
        ? null
        : enumFromJson(Qualifier.values, json['qualifier'], 'qualifier'),
    source: json['source'] == null
        ? null
        : enumFromJson(QuantitySource.values, json['source'], 'source'),
    vagueText: json['vague_text'] as String?,
  );

  JsonMap toJson() => {
    'value': value,
    'unit': unit.name,
    if (qualifier != null) 'qualifier': qualifier!.name,
    if (source != null) 'source': source!.name,
    if (vagueText != null) 'vague_text': vagueText,
  };
}

class Ingredient {
  const Ingredient({
    required this.id,
    required this.name,
    required this.quantity,
    this.rawPhrase,
    this.note,
    this.timestampS,
    this.optional = false,
    this.uncertaintyIds = const [],
  });

  final String id;
  final LocalizedText name;
  final Quantity quantity;
  final String? rawPhrase;
  final LocalizedText? note;
  final double? timestampS;
  final bool optional;
  final List<String> uncertaintyIds;

  factory Ingredient.fromJson(JsonMap json) => Ingredient(
    id: json['id'] as String,
    name: LocalizedText.fromJson(json['name'] as JsonMap),
    quantity: Quantity.fromJson(json['quantity'] as JsonMap),
    rawPhrase: json['raw_phrase'] as String?,
    note: json['note'] == null
        ? null
        : LocalizedText.fromJson(json['note'] as JsonMap),
    timestampS: (json['timestamp_s'] as num?)?.toDouble(),
    optional: json['optional'] as bool? ?? false,
    uncertaintyIds: List<String>.from(json['uncertainty_ids'] as List? ?? []),
  );

  JsonMap toJson() => {
    'id': id,
    'name': name.toJson(),
    'quantity': quantity.toJson(),
    'raw_phrase': rawPhrase,
    'note': note?.toJson(),
    'timestamp_s': timestampS,
    'optional': optional,
    'uncertainty_ids': uncertaintyIds,
  };
}

class Step {
  const Step({
    required this.id,
    required this.order,
    required this.text,
    this.cue,
    this.cueType,
    this.stage,
    this.startS,
    this.endS,
    this.ingredientIds = const [],
    this.uncertaintyIds = const [],
  });

  final String id;
  final int order;
  final LocalizedText text;
  final LocalizedText? cue;
  final CueType? cueType;
  final Stage? stage;
  final double? startS;
  final double? endS;
  final List<String> ingredientIds;
  final List<String> uncertaintyIds;

  factory Step.fromJson(JsonMap json) => Step(
    id: json['id'] as String,
    order: json['order'] as int,
    text: LocalizedText.fromJson(json['text'] as JsonMap),
    cue: json['cue'] == null
        ? null
        : LocalizedText.fromJson(json['cue'] as JsonMap),
    cueType: json['cue_type'] == null
        ? null
        : enumFromJson(CueType.values, json['cue_type'], 'cue_type'),
    stage: json['stage'] == null
        ? null
        : enumFromJson(Stage.values, json['stage'], 'stage'),
    startS: (json['start_s'] as num?)?.toDouble(),
    endS: (json['end_s'] as num?)?.toDouble(),
    ingredientIds: List<String>.from(json['ingredient_ids'] as List? ?? []),
    uncertaintyIds: List<String>.from(json['uncertainty_ids'] as List? ?? []),
  );

  JsonMap toJson() => {
    'id': id,
    'order': order,
    'text': text.toJson(),
    'cue': cue?.toJson(),
    'cue_type': cueType?.name,
    'stage': stage?.name,
    'start_s': startS,
    'end_s': endS,
    'ingredient_ids': ingredientIds,
    'uncertainty_ids': uncertaintyIds,
  };
}

class UncertaintyOption {
  const UncertaintyOption({
    required this.id,
    required this.label,
    required this.value,
    this.source,
  });

  final String id;
  final LocalizedText label;
  final Quantity value;
  final QuantitySource? source;

  factory UncertaintyOption.fromJson(JsonMap json) => UncertaintyOption(
    id: json['id'] as String,
    label: LocalizedText.fromJson(json['label'] as JsonMap),
    value: Quantity.fromJson(json['value'] as JsonMap),
    source: json['source'] == null
        ? null
        : enumFromJson(QuantitySource.values, json['source'], 'source'),
  );

  JsonMap toJson() => {
    'id': id,
    'label': label.toJson(),
    'value': value.toJson(),
    'source': source?.name,
  };
}

class UncertaintyTarget {
  const UncertaintyTarget({required this.kind, required this.id});

  final String kind;
  final String id;

  factory UncertaintyTarget.fromJson(JsonMap json) =>
      UncertaintyTarget(kind: json['kind'] as String, id: json['id'] as String);

  JsonMap toJson() => {'kind': kind, 'id': id};
}

class UncertaintyEvidence {
  const UncertaintyEvidence({this.segmentId, this.timestampS, this.frameTS});

  final String? segmentId;
  final double? timestampS;
  final double? frameTS;

  factory UncertaintyEvidence.fromJson(JsonMap json) => UncertaintyEvidence(
    segmentId: json['segment_id'] as String?,
    timestampS: (json['timestamp_s'] as num?)?.toDouble(),
    frameTS: (json['frame_t_s'] as num?)?.toDouble(),
  );

  JsonMap toJson() => {
    'segment_id': segmentId,
    'timestamp_s': timestampS,
    'frame_t_s': frameTS,
  };
}

class UncertaintyResolution {
  const UncertaintyResolution({this.optionId, this.custom, this.resolvedAt});

  final String? optionId;
  final Quantity? custom;
  final DateTime? resolvedAt;

  factory UncertaintyResolution.fromJson(JsonMap json) => UncertaintyResolution(
    optionId: json['option_id'] as String?,
    custom: json['custom'] == null
        ? null
        : Quantity.fromJson(json['custom'] as JsonMap),
    resolvedAt: _dateFromJson(json['resolved_at']),
  );

  JsonMap toJson() => {
    'option_id': optionId,
    'custom': custom?.toJson(),
    'resolved_at': _dateToJson(resolvedAt),
  };
}

class Uncertainty {
  const Uncertainty({
    required this.id,
    required this.type,
    required this.state,
    required this.target,
    required this.question,
    this.options = const [],
    this.evidence,
    this.resolution,
  });

  final String id;
  final UncertaintyType type;
  final UncertaintyState state;
  final UncertaintyTarget target;
  final LocalizedText question;
  final List<UncertaintyOption> options;
  final UncertaintyEvidence? evidence;
  final UncertaintyResolution? resolution;

  factory Uncertainty.fromJson(JsonMap json) => Uncertainty(
    id: json['id'] as String,
    type: enumFromJson(UncertaintyType.values, json['type'], 'type'),
    state: enumFromJson(UncertaintyState.values, json['state'], 'state'),
    target: UncertaintyTarget.fromJson(json['target'] as JsonMap),
    question: LocalizedText.fromJson(json['question'] as JsonMap),
    options: (json['options'] as List? ?? [])
        .map((item) => UncertaintyOption.fromJson(item as JsonMap))
        .toList(),
    evidence: json['evidence'] == null
        ? null
        : UncertaintyEvidence.fromJson(json['evidence'] as JsonMap),
    resolution: json['resolution'] == null
        ? null
        : UncertaintyResolution.fromJson(json['resolution'] as JsonMap),
  );

  JsonMap toJson() => {
    'id': id,
    'type': type.name,
    'state': state.name,
    'target': target.toJson(),
    'question': question.toJson(),
    'options': options.map((item) => item.toJson()).toList(),
    'evidence': evidence?.toJson(),
    'resolution': resolution?.toJson(),
  };
}

class TranscriptSegment {
  const TranscriptSegment({
    required this.id,
    required this.startS,
    required this.endS,
    required this.text,
    this.confidence,
    this.translations,
  });

  final String id;
  final double startS;
  final double endS;
  final String text;
  final double? confidence;
  final LocalizedText? translations;

  factory TranscriptSegment.fromJson(JsonMap json) => TranscriptSegment(
    id: json['id'] as String,
    startS: (json['start_s'] as num).toDouble(),
    endS: (json['end_s'] as num).toDouble(),
    text: json['text'] as String,
    confidence: (json['confidence'] as num?)?.toDouble(),
    translations: json['translations'] == null
        ? null
        : LocalizedText.fromJson(json['translations'] as JsonMap),
  );

  JsonMap toJson() => {
    'id': id,
    'start_s': startS,
    'end_s': endS,
    'text': text,
    'confidence': confidence,
    'translations': translations?.toJson(),
  };
}

class Transcript {
  const Transcript({
    required this.languageCode,
    required this.text,
    this.segments = const [],
  });

  final String languageCode;
  final String text;
  final List<TranscriptSegment> segments;

  factory Transcript.fromJson(JsonMap json) => Transcript(
    languageCode: json['language_code'] as String,
    text: json['text'] as String,
    segments: (json['segments'] as List? ?? [])
        .map((item) => TranscriptSegment.fromJson(item as JsonMap))
        .toList(),
  );

  JsonMap toJson() => {
    'language_code': languageCode,
    'text': text,
    'segments': segments.map((item) => item.toJson()).toList(),
  };
}

class FrameEstimate {
  const FrameEstimate({required this.ingredientId, required this.text});

  final String ingredientId;
  final String text;

  factory FrameEstimate.fromJson(JsonMap json) => FrameEstimate(
    ingredientId: json['ingredient_id'] as String,
    text: json['text'] as String,
  );

  JsonMap toJson() => {'ingredient_id': ingredientId, 'text': text};
}

class Frame {
  const Frame({
    required this.tS,
    required this.s3Key,
    this.stage,
    this.observedIngredients = const [],
    this.estimatedQuantities = const [],
  });

  final double tS;
  final String s3Key;
  final Stage? stage;
  final List<String> observedIngredients;
  final List<FrameEstimate> estimatedQuantities;

  factory Frame.fromJson(JsonMap json) => Frame(
    tS: (json['t_s'] as num).toDouble(),
    s3Key: json['s3_key'] as String,
    stage: json['stage'] == null
        ? null
        : enumFromJson(Stage.values, json['stage'], 'stage'),
    observedIngredients: List<String>.from(
      json['observed_ingredients'] as List? ?? [],
    ),
    estimatedQuantities: (json['estimated_quantities'] as List? ?? [])
        .map((item) => FrameEstimate.fromJson(item as JsonMap))
        .toList(),
  );

  JsonMap toJson() => {
    't_s': tS,
    's3_key': s3Key,
    'stage': stage?.name,
    'observed_ingredients': observedIngredients,
    'estimated_quantities': estimatedQuantities
        .map((item) => item.toJson())
        .toList(),
  };
}

class Media {
  const Media({
    this.audioS3Key,
    this.cleanAudioS3Key,
    this.videoS3Key,
    this.durationS,
    this.frames = const [],
    this.captions = const {},
  });

  final String? audioS3Key;
  final String? cleanAudioS3Key;
  final String? videoS3Key;
  final double? durationS;
  final List<Frame> frames;
  final Map<String, String> captions;

  factory Media.fromJson(JsonMap json) => Media(
    audioS3Key: json['audio_s3_key'] as String?,
    cleanAudioS3Key: json['clean_audio_s3_key'] as String?,
    videoS3Key: json['video_s3_key'] as String?,
    durationS: (json['duration_s'] as num?)?.toDouble(),
    frames: (json['frames'] as List? ?? [])
        .map((item) => Frame.fromJson(item as JsonMap))
        .toList(),
    captions: Map<String, String>.from(json['captions'] as Map? ?? {}),
  );

  JsonMap toJson() => {
    'audio_s3_key': audioS3Key,
    'clean_audio_s3_key': cleanAudioS3Key,
    'video_s3_key': videoS3Key,
    'duration_s': durationS,
    'frames': frames.map((item) => item.toJson()).toList(),
    'captions': captions,
  };
}

class UserOverride {
  const UserOverride({
    this.ingredientId,
    required this.field,
    required this.value,
    this.at,
  });

  final String? ingredientId;
  final String field;
  final Object? value;
  final DateTime? at;

  factory UserOverride.fromJson(JsonMap json) => UserOverride(
    ingredientId: json['ingredient_id'] as String?,
    field: json['field'] as String,
    value: json['value'],
    at: _dateFromJson(json['at']),
  );

  JsonMap toJson() => {
    'ingredient_id': ingredientId,
    'field': field,
    'value': value,
    'at': _dateToJson(at),
  };
}

class Recipe {
  const Recipe({
    required this.id,
    this.deviceId,
    required this.kind,
    this.parentRecipeIds = const [],
    required this.status,
    required this.title,
    this.summary,
    required this.sourceLanguage,
    required this.displayLanguage,
    required this.baseServings,
    this.baseServingsAssumed = false,
    this.media,
    this.transcript,
    this.ingredients = const [],
    this.steps = const [],
    this.uncertainties = const [],
    this.userOverrides = const [],
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String? deviceId;
  final RecipeKind kind;
  final List<String> parentRecipeIds;
  final RecipeStatus status;
  final LocalizedText title;
  final LocalizedText? summary;
  final String sourceLanguage;
  final String displayLanguage;
  final int baseServings;
  final bool baseServingsAssumed;
  final Media? media;
  final Transcript? transcript;
  final List<Ingredient> ingredients;
  final List<Step> steps;
  final List<Uncertainty> uncertainties;
  final List<UserOverride> userOverrides;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Recipe.fromJson(JsonMap json) => Recipe(
    id: (json['id'] ?? json['_id']) as String,
    deviceId: json['device_id'] as String?,
    kind: enumFromJson(RecipeKind.values, json['kind'], 'kind'),
    parentRecipeIds: List<String>.from(
      json['parent_recipe_ids'] as List? ?? [],
    ),
    status: enumFromJson(RecipeStatus.values, json['status'], 'status'),
    title: LocalizedText.fromJson(json['title'] as JsonMap),
    summary: json['summary'] == null
        ? null
        : LocalizedText.fromJson(json['summary'] as JsonMap),
    sourceLanguage: json['source_language'] as String,
    displayLanguage: json['display_language'] as String,
    baseServings: json['base_servings'] as int,
    baseServingsAssumed: json['base_servings_assumed'] as bool? ?? false,
    media: json['media'] == null
        ? null
        : Media.fromJson(json['media'] as JsonMap),
    transcript: json['transcript'] == null
        ? null
        : Transcript.fromJson(json['transcript'] as JsonMap),
    ingredients: (json['ingredients'] as List? ?? [])
        .map((item) => Ingredient.fromJson(item as JsonMap))
        .toList(),
    steps: (json['steps'] as List? ?? [])
        .map((item) => Step.fromJson(item as JsonMap))
        .toList(),
    uncertainties: (json['uncertainties'] as List? ?? [])
        .map((item) => Uncertainty.fromJson(item as JsonMap))
        .toList(),
    userOverrides: (json['user_overrides'] as List? ?? [])
        .map((item) => UserOverride.fromJson(item as JsonMap))
        .toList(),
    createdAt: _dateFromJson(json['created_at']),
    updatedAt: _dateFromJson(json['updated_at']),
  );

  JsonMap toJson() => {
    'id': id,
    'device_id': deviceId,
    'kind': kind.name,
    'parent_recipe_ids': parentRecipeIds,
    'status': status.name,
    'title': title.toJson(),
    'summary': summary?.toJson(),
    'source_language': sourceLanguage,
    'display_language': displayLanguage,
    'base_servings': baseServings,
    'base_servings_assumed': baseServingsAssumed,
    'media': media?.toJson(),
    'transcript': transcript?.toJson(),
    'ingredients': ingredients.map((item) => item.toJson()).toList(),
    'steps': steps.map((item) => item.toJson()).toList(),
    'uncertainties': uncertainties.map((item) => item.toJson()).toList(),
    'user_overrides': userOverrides.map((item) => item.toJson()).toList(),
    'created_at': _dateToJson(createdAt),
    'updated_at': _dateToJson(updatedAt),
  };
}

class RecipeSummary {
  const RecipeSummary({
    required this.id,
    required this.title,
    required this.status,
    required this.kind,
    required this.displayLanguage,
    required this.ingredientCount,
    required this.stepCount,
    required this.hasVideo,
    required this.openUncertainties,
    this.createdAt,
  });

  final String id;
  final LocalizedText title;
  final RecipeStatus status;
  final RecipeKind kind;
  final String displayLanguage;
  final int ingredientCount;
  final int stepCount;
  final bool hasVideo;
  final int openUncertainties;
  final DateTime? createdAt;

  factory RecipeSummary.fromJson(JsonMap json) => RecipeSummary(
    id: (json['id'] ?? json['_id']) as String,
    title: LocalizedText.fromJson(json['title'] as JsonMap),
    status: enumFromJson(RecipeStatus.values, json['status'], 'status'),
    kind: enumFromJson(RecipeKind.values, json['kind'], 'kind'),
    displayLanguage: json['display_language'] as String,
    ingredientCount: json['ingredient_count'] as int,
    stepCount: json['step_count'] as int,
    hasVideo: json['has_video'] as bool,
    openUncertainties: json['open_uncertainties'] as int,
    createdAt: _dateFromJson(json['created_at']),
  );

  JsonMap toJson() => {
    'id': id,
    'title': title.toJson(),
    'status': status.name,
    'kind': kind.name,
    'display_language': displayLanguage,
    'ingredient_count': ingredientCount,
    'step_count': stepCount,
    'has_video': hasVideo,
    'open_uncertainties': openUncertainties,
    'created_at': _dateToJson(createdAt),
  };
}

class JobError {
  const JobError({required this.code, required this.message});

  final String code;
  final String message;

  factory JobError.fromJson(JsonMap json) => JobError(
    code: json['code'] as String,
    message: json['message'] as String,
  );

  JsonMap toJson() => {'code': code, 'message': message};
}

class JobStageLog {
  const JobStageLog({
    required this.stage,
    this.startedAt,
    this.endedAt,
    this.durationMs,
  });

  final JobStage stage;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final int? durationMs;

  factory JobStageLog.fromJson(JsonMap json) => JobStageLog(
    stage: enumFromJson(JobStage.values, json['stage'], 'stage'),
    startedAt: _dateFromJson(json['started_at']),
    endedAt: _dateFromJson(json['ended_at']),
    durationMs: json['duration_ms'] as int?,
  );

  JsonMap toJson() => {
    'stage': stage.name,
    'started_at': _dateToJson(startedAt),
    'ended_at': _dateToJson(endedAt),
    'duration_ms': durationMs,
  };
}

class Job {
  const Job({
    required this.id,
    required this.recipeId,
    required this.status,
    required this.stage,
    required this.progressPct,
    this.hasVideo = false,
    this.error,
    this.stageLog = const [],
    this.createdAt,
    this.updatedAt,
    this.finishedAt,
  });

  final String id;
  final String recipeId;
  final JobStatus status;
  final JobStage stage;
  final int progressPct;
  final bool hasVideo;
  final JobError? error;
  final List<JobStageLog> stageLog;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? finishedAt;

  factory Job.fromJson(JsonMap json) => Job(
    id: (json['id'] ?? json['_id']) as String,
    recipeId: json['recipe_id'] as String,
    status: enumFromJson(JobStatus.values, json['status'], 'status'),
    stage: enumFromJson(JobStage.values, json['stage'], 'stage'),
    progressPct: json['progress_pct'] as int,
    hasVideo: json['has_video'] as bool? ?? false,
    error: json['error'] == null
        ? null
        : JobError.fromJson(json['error'] as JsonMap),
    stageLog: (json['stage_log'] as List? ?? [])
        .map((item) => JobStageLog.fromJson(item as JsonMap))
        .toList(),
    createdAt: _dateFromJson(json['created_at']),
    updatedAt: _dateFromJson(json['updated_at']),
    finishedAt: _dateFromJson(json['finished_at']),
  );

  JsonMap toJson() => {
    'id': id,
    'recipe_id': recipeId,
    'status': status.name,
    'stage': stage.name,
    'progress_pct': progressPct,
    'has_video': hasVideo,
    'error': error?.toJson(),
    'stage_log': stageLog.map((item) => item.toJson()).toList(),
    'created_at': _dateToJson(createdAt),
    'updated_at': _dateToJson(updatedAt),
    'finished_at': _dateToJson(finishedAt),
  };
}

class RecipeProgress {
  const RecipeProgress({
    required this.servings,
    this.checkedIngredientIds = const [],
    this.currentStepId,
    this.updatedAt,
  });

  final int servings;
  final List<String> checkedIngredientIds;
  final String? currentStepId;
  final DateTime? updatedAt;

  factory RecipeProgress.fromJson(JsonMap json) => RecipeProgress(
    servings: json['servings'] as int,
    checkedIngredientIds: List<String>.from(
      json['checked_ingredient_ids'] as List? ?? [],
    ),
    currentStepId: json['current_step_id'] as String?,
    updatedAt: _dateFromJson(json['updated_at']),
  );

  JsonMap toJson() => {
    'servings': servings,
    'checked_ingredient_ids': checkedIngredientIds,
    'current_step_id': currentStepId,
    'updated_at': _dateToJson(updatedAt),
  };
}

class UserPreferences {
  const UserPreferences({
    this.tasteText,
    this.sweetness,
    this.spice,
    this.avoid = const [],
  });

  final String? tasteText;
  final String? sweetness;
  final String? spice;
  final List<String> avoid;

  factory UserPreferences.fromJson(JsonMap json) => UserPreferences(
    tasteText: json['taste_text'] as String?,
    sweetness: json['sweetness'] as String?,
    spice: json['spice'] as String?,
    avoid: List<String>.from(json['avoid'] as List? ?? []),
  );

  JsonMap toJson() => {
    'taste_text': tasteText,
    'sweetness': sweetness,
    'spice': spice,
    'avoid': avoid,
  };
}

class User {
  const User({
    this.id,
    required this.language,
    required this.preferences,
    this.createdAt,
    this.updatedAt,
  });

  final String? id;
  final String language;
  final UserPreferences preferences;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory User.fromJson(JsonMap json) => User(
    id: (json['id'] ?? json['_id']) as String?,
    language: json['language'] as String,
    preferences: UserPreferences.fromJson(
      json['preferences'] as JsonMap? ?? <String, dynamic>{},
    ),
    createdAt: _dateFromJson(json['created_at']),
    updatedAt: _dateFromJson(json['updated_at']),
  );

  JsonMap toJson() => {
    'id': id,
    'language': language,
    'preferences': preferences.toJson(),
    'created_at': _dateToJson(createdAt),
    'updated_at': _dateToJson(updatedAt),
  };
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    this.photoS3Key,
    this.quickReplies = const [],
    this.at,
  });

  final String id;
  final String role;
  final String text;
  final String? photoS3Key;
  final List<String> quickReplies;
  final DateTime? at;

  factory ChatMessage.fromJson(JsonMap json) => ChatMessage(
    id: json['id'] as String,
    role: json['role'] as String,
    text: json['text'] as String,
    photoS3Key: json['photo_s3_key'] as String?,
    quickReplies: List<String>.from(json['quick_replies'] as List? ?? []),
    at: _dateFromJson(json['at']),
  );

  JsonMap toJson() => {
    'id': id,
    'role': role,
    'text': text,
    'photo_s3_key': photoS3Key,
    'quick_replies': quickReplies,
    'at': _dateToJson(at),
  };
}

class PhotoFeedback {
  const PhotoFeedback({
    this.onTrack,
    this.matchedStepId,
    this.observations = const [],
    this.advice,
  });

  final bool? onTrack;
  final String? matchedStepId;
  final List<LocalizedText> observations;
  final LocalizedText? advice;

  factory PhotoFeedback.fromJson(JsonMap json) => PhotoFeedback(
    onTrack: json['on_track'] as bool?,
    matchedStepId: json['matched_step_id'] as String?,
    observations: (json['observations'] as List? ?? [])
        .map((item) => LocalizedText.fromJson(item as JsonMap))
        .toList(),
    advice: json['advice'] == null
        ? null
        : LocalizedText.fromJson(json['advice'] as JsonMap),
  );

  JsonMap toJson() => {
    'on_track': onTrack,
    'matched_step_id': matchedStepId,
    'observations': observations.map((item) => item.toJson()).toList(),
    'advice': advice?.toJson(),
  };
}

class ChatReply {
  const ChatReply({
    required this.sessionId,
    required this.messageId,
    required this.reply,
    this.quickReplies = const [],
    this.photoFeedback,
  });

  final String sessionId;
  final String messageId;
  final LocalizedText reply;
  final List<LocalizedText> quickReplies;
  final PhotoFeedback? photoFeedback;

  factory ChatReply.fromJson(JsonMap json) => ChatReply(
    sessionId: json['session_id'] as String,
    messageId: json['message_id'] as String,
    reply: LocalizedText.fromJson(json['reply'] as JsonMap),
    quickReplies: (json['quick_replies'] as List? ?? [])
        .map((item) => LocalizedText.fromJson(item as JsonMap))
        .toList(),
    photoFeedback: json['photo_feedback'] == null
        ? null
        : PhotoFeedback.fromJson(json['photo_feedback'] as JsonMap),
  );

  JsonMap toJson() => {
    'session_id': sessionId,
    'message_id': messageId,
    'reply': reply.toJson(),
    'quick_replies': quickReplies.map((item) => item.toJson()).toList(),
    'photo_feedback': photoFeedback?.toJson(),
  };
}

class CustomiseChange {
  const CustomiseChange({
    required this.ingredientId,
    required this.change,
    this.from,
    this.to,
    required this.reason,
  });

  final String ingredientId;
  final String change;
  final Quantity? from;
  final Quantity? to;
  final LocalizedText reason;

  factory CustomiseChange.fromJson(JsonMap json) => CustomiseChange(
    ingredientId: json['ingredient_id'] as String,
    change: json['change'] as String,
    from: json['from'] == null
        ? null
        : Quantity.fromJson(json['from'] as JsonMap),
    to: json['to'] == null ? null : Quantity.fromJson(json['to'] as JsonMap),
    reason: LocalizedText.fromJson(json['reason'] as JsonMap),
  );

  JsonMap toJson() => {
    'ingredient_id': ingredientId,
    'change': change,
    'from': from?.toJson(),
    'to': to?.toJson(),
    'reason': reason.toJson(),
  };
}

class CustomiseResult {
  const CustomiseResult({
    required this.summary,
    this.changes = const [],
    required this.applyHint,
  });

  final LocalizedText summary;
  final List<CustomiseChange> changes;
  final String applyHint;

  factory CustomiseResult.fromJson(JsonMap json) => CustomiseResult(
    summary: LocalizedText.fromJson(json['summary'] as JsonMap),
    changes: (json['changes'] as List? ?? [])
        .map((item) => CustomiseChange.fromJson(item as JsonMap))
        .toList(),
    applyHint: json['apply_hint'] as String,
  );

  JsonMap toJson() => {
    'summary': summary.toJson(),
    'changes': changes.map((item) => item.toJson()).toList(),
    'apply_hint': applyHint,
  };
}

class SubstitutionOption {
  const SubstitutionOption({
    required this.name,
    required this.quantity,
    required this.impact,
  });

  final LocalizedText name;
  final Quantity quantity;
  final LocalizedText impact;

  factory SubstitutionOption.fromJson(JsonMap json) => SubstitutionOption(
    name: LocalizedText.fromJson(json['name'] as JsonMap),
    quantity: Quantity.fromJson(json['quantity'] as JsonMap),
    impact: LocalizedText.fromJson(json['impact'] as JsonMap),
  );

  JsonMap toJson() => {
    'name': name.toJson(),
    'quantity': quantity.toJson(),
    'impact': impact.toJson(),
  };
}

class SubstitutionResult {
  const SubstitutionResult({
    required this.ingredientId,
    this.options = const [],
  });

  final String ingredientId;
  final List<SubstitutionOption> options;

  factory SubstitutionResult.fromJson(JsonMap json) => SubstitutionResult(
    ingredientId: json['ingredient_id'] as String,
    options: (json['options'] as List? ?? [])
        .map((item) => SubstitutionOption.fromJson(item as JsonMap))
        .toList(),
  );

  JsonMap toJson() => {
    'ingredient_id': ingredientId,
    'options': options.map((item) => item.toJson()).toList(),
  };
}

class ScaleIngredient {
  const ScaleIngredient({
    required this.id,
    required this.quantity,
    this.displayHint,
  });

  final String id;
  final Quantity quantity;
  final String? displayHint;

  factory ScaleIngredient.fromJson(JsonMap json) => ScaleIngredient(
    id: json['id'] as String,
    quantity: Quantity.fromJson(json['quantity'] as JsonMap),
    displayHint: json['display_hint'] as String?,
  );

  JsonMap toJson() => {
    'id': id,
    'quantity': quantity.toJson(),
    'display_hint': displayHint,
  };
}

class ScaleResult {
  const ScaleResult({
    required this.servings,
    required this.baseServings,
    required this.baseServingsAssumed,
    this.ingredients = const [],
  });

  final int servings;
  final int baseServings;
  final bool baseServingsAssumed;
  final List<ScaleIngredient> ingredients;

  factory ScaleResult.fromJson(JsonMap json) => ScaleResult(
    servings: json['servings'] as int,
    baseServings: json['base_servings'] as int,
    baseServingsAssumed: json['base_servings_assumed'] as bool,
    ingredients: (json['ingredients'] as List? ?? [])
        .map((item) => ScaleIngredient.fromJson(item as JsonMap))
        .toList(),
  );

  JsonMap toJson() => {
    'servings': servings,
    'base_servings': baseServings,
    'base_servings_assumed': baseServingsAssumed,
    'ingredients': ingredients.map((item) => item.toJson()).toList(),
  };
}
