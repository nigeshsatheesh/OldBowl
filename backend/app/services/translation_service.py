from google import genai
from app.core.config import settings

client = genai.Client(api_key=settings.GEMINI_API_KEY)


def translate_text(text: str, target_language: str) -> str:
    if not text:
        return text

    language_name = {
        "en": "English",
        "hi": "Hindi"
    }.get(target_language)

    if not language_name:
        raise ValueError("Unsupported target language")

    prompt = f"""
    Translate the following recipe text into {language_name}.

    Rules:
    - You MUST translate the text into Hindi.
    - Use Hindi in Devanagari script.
    - Do not return English sentences.
    - Preserve the original meaning.
    - Do not change quantities, measurements, or numbers.
    - Preserve proper nouns and brand names.
    - Return only the translated text.

    Text:
    {text}
    """

    response = client.models.generate_content(
        model="gemini-3.5-flash-lite",
        contents=prompt
    )

    if not response.text:
        raise RuntimeError("Gemini returned an empty translation")

    return response.text.strip()