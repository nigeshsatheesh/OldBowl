import 'package:app/core/flags.dart';
import 'package:app/l10n/generated/app_localizations_en.dart';
import 'package:app/l10n/generated/app_localizations_hi.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('video size details and warning use the shared MB limit', () {
    expect(
      AppLocalizationsEn().addRecipeVideoUploadDetails(kMaxVideoMb),
      'MP4 or MOV · up to 100 MB',
    );
    expect(
      AppLocalizationsEn().addRecipeVideoTooLarge(kMaxVideoMb),
      'That video is over 100 MB. Please choose a smaller file.',
    );
    expect(
      AppLocalizationsHi().addRecipeVideoUploadDetails(kMaxVideoMb),
      'MP4 या MOV · 100 MB तक',
    );
    expect(
      AppLocalizationsHi().addRecipeVideoTooLarge(kMaxVideoMb),
      'यह वीडियो 100 MB से बड़ा है। छोटी फ़ाइल चुनें।',
    );
  });
}
