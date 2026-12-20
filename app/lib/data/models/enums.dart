// The enum identifiers intentionally mirror the API's snake_case values.
// ignore_for_file: constant_identifier_names

enum RecipeStatus { processing, needs_review, ready, failed }

enum RecipeKind { recorded, combined }

enum JobStatus { queued, running, succeeded, failed }

enum JobStage {
  queued,
  uploaded,
  denoising,
  transcribing,
  extracting,
  detecting_uncertainty,
  verifying_video,
  translating,
  finalising,
  done,
}

enum Unit {
  tsp,
  tbsp,
  cup,
  ml,
  l,
  g,
  kg,
  piece,
  pinch,
  handful,
  to_taste,
  other,
}

enum Qualifier { exact, approx, vague, missing }

enum QuantitySource { audio, video, user, agent_suggestion }

enum CueType { visual, smell, sound, texture, time, other }

enum Stage {
  prep,
  heat,
  saute,
  add_liquid,
  simmer,
  reduce,
  season,
  finish,
  serve,
  other,
}

enum UncertaintyType {
  missing_quantity,
  vague_quantity,
  unclear_step,
  inconsistency,
  audio_video_mismatch,
}

enum UncertaintyState { open, resolved, skipped }
