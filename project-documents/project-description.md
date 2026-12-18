# Old Bowl

**Tagline:** Preserving Traditions, One Recipe at a Time.

## Problem Statement

Record your dadi making *gajar ka halwa* and turn her running commentary into a recipe a first-timer can follow. Preserve the important sensory cues, such as how the carrots should look before the milk goes in.

**The hard part:** Lining up what she says with what she does, especially when “thoda sa” comes with a gesture the microphone cannot capture.

**Specified technologies:** Amazon Transcribe, Strands Agents, and Amazon S3.

---

## Project Features

### 1. Audio-Based Recipe Conversion

- Allow users to record or upload an audio file containing a cooking recipe.
- Apply AI-based noise reduction to remove background noise and improve audio clarity.
- Convert the audio into text using speech-to-text technology.
- Identify important keywords and organise the recipe into structured sections or bullet points.
- Extract ingredients, quantities, measurements, and cooking instructions.

**Example**

Audio:
> “We need two carrots, three onions, and one tablespoon of butter.”

AI-generated output:
- 2 carrots
- 3 onions
- 1 tablespoon of butter

### 2. Interactive AI Cooking Chatbot

- Provide an interactive chatbot where users can ask questions about the cooking process.
- Allow users to upload photos of their dishes to check whether they are following the correct cooking procedure.
- Generate personalised suggestions based on the user's taste preferences.

**Example**

User preference:
> “I like butter chicken, but I don't prefer a very sweet taste.”

Possible AI suggestions:
- Reduce the amount of sugar.
- Reduce the quantity of cream, if appropriate for the recipe.
- Balance the sweetness using suitable spices.

Additional capabilities:
- Suggest alternative ingredient measurements based on user preferences.
- Recommend suitable substitutes when an ingredient is unavailable.

### 3. Creative Recipe Combination — Grandma's Recipes (Optional)

- Allow users to combine two favourite recipes, especially traditional family recipes passed down by their grandmothers.
- Use AI to suggest a new recipe by combining the selected recipes.
- Allow users to customise ingredients and measurements based on their preferences.

### 4. Audio and Video-Based Recipe Analysis

- Allow users to upload cooking videos along with audio.
- Apply AI-based noise reduction to the audio.
- Generate captions and convert spoken instructions into text.
- Analyse selected video frames to identify and verify visible ingredients.
- Extract or estimate ingredient quantities from audio and visual evidence.
- Compare spoken instructions with visual observations and flag possible discrepancies for user confirmation.

**Example**

- Audio instruction: 3 tablespoons of butter.
- Video analysis: approximately 2 tablespoons of butter appear to be added.
- AI identifies the possible mismatch and alerts the user.
- The user can review the evidence and confirm the appropriate measurement.

### 5. Video-Based Time and Process Assistance

- Use video timestamps and frame analysis to identify cooking stages.
- Reduce the need for users to repeatedly pause and rewind cooking videos.
- Display relevant instructions at the appropriate cooking stage.
- Help users follow the recipe without constantly switching between the video and written instructions.

### 6. Ingredient Checklist and Serving Size Calculator

- Automatically generate an ingredient checklist.
- Allow users to tick off ingredients as they add them.
- Provide adjustable serving sizes.
- Recalculate ingredient quantities based on the selected number of servings.

**Example**

If a recipe is originally designed for 2 people, users can change the serving size to 4 people, and the system recalculates the ingredient measurements accordingly.

### 7. Language Preferences

- Provide English and Hindi as language options.
- Convert audio instructions into the user's preferred language.
- Display captions, ingredients, and cooking instructions in the selected language.

---

## Project Workflow

### 1. User Input

- Allow users to record or upload cooking audio as the primary input.
- Optionally allow users to upload a cooking video.
- Let users select their preferred language: English or Hindi.

### 2. Media Processing

- Store uploaded media in Amazon S3.
- Apply noise reduction using FFmpeg and RNNoise.
- If a video is provided, extract its audio and selected timestamped frames.

### 3. Speech Recognition

- Use Amazon Transcribe to convert cooking audio into text.
- Preserve the original spoken instructions so that the recipe retains the cook's wording and context.

### 4. Recipe Extraction

- Use a Strands Agent with an Amazon Bedrock-compatible LLM.
- Identify ingredients, quantities, measurements, and cooking steps.
- Organise the extracted information into a structured recipe.

### 5. Uncertainty Detection

- Identify missing quantities, vague expressions, unclear instructions, and inconsistencies.
- Ask the user for clarification or preferences instead of inventing information.
- Preserve important sensory cues, such as changes in colour, texture, smell, and consistency.

### 6. Video Verification (Optional)

- Analyse selected video frames using a vision model to identify visible ingredients and cooking stages.
- Compare visual observations with spoken instructions.
- Flag possible discrepancies and ask the user to confirm them.

### 7. Recipe Generation

- Generate the final structured recipe with:
  - Ingredients and measurements
  - Step-by-step cooking instructions
  - Relevant timestamps
  - Sensory cues
  - Uncertainty indicators
- Translate the recipe into the selected language when required.

### 8. Interactive Cooking Assistance

Provide the following capabilities:
- AI cooking chatbot
- Photo-based cooking progress checks
- Ingredient checklist
- Serving-size calculator
- Ingredient substitutions
- Taste-based customisation
- Timestamp-linked cooking guidance
- Optional recipe combination

### 9. Storage and Retrieval

- Save structured recipes and user preferences in MongoDB Atlas.
- Retain original audio and video files in Amazon S3.
- Retrieve stored recipes for future viewing and cooking assistance.

---

## Technology Stack

| Layer / Purpose | Technology |
|---|---|
| Mobile application | Flutter (Dart) |
| Backend API | Python, FastAPI |
| Agent orchestration | Strands Agents |
| Speech-to-text | Amazon Transcribe |
| AI / language model | Amazon Bedrock |
| Media processing | FFmpeg, RNNoise |
| Media storage | Amazon S3 |
| Database | MongoDB Atlas |

