import 'package:app/data/models/enums.dart';
import 'package:app/data/recipe_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'mock recipe jobs progress and finish in the needs-review state',
    () async {
      var now = DateTime.utc(2026, 1, 1);
      final repository = MockRecipeRepository(now: () => now);
      final created = await repository.createRecipe(
        audioPath: 'dadi.m4a',
        language: 'hi',
        title: 'दाल',
      );
      final jobId = created['job_id']! as String;
      final recipeId = created['recipe_id']! as String;

      final first = await repository.getJob(jobId);
      expect(first.stage, JobStage.denoising);
      expect(first.status, JobStatus.running);
      expect(first.hasVideo, isFalse);

      now = now.add(const Duration(seconds: 5));
      final middle = await repository.getJob(jobId);
      expect(middle.stage, JobStage.extracting);
      expect(middle.progressPct, 33);

      now = now.add(const Duration(seconds: 10));
      final finished = await repository.getJob(jobId);
      expect(finished.stage, JobStage.done);
      expect(finished.status, JobStatus.succeeded);
      expect(finished.progressPct, 100);
      expect(
        (await repository.getRecipe(recipeId)).status,
        RecipeStatus.needs_review,
      );
    },
  );

  test('video jobs expose the verifying-video stage', () async {
    var now = DateTime.utc(2026, 1, 1);
    final repository = MockRecipeRepository(now: () => now);
    final created = await repository.createRecipe(
      audioPath: 'dadi.m4a',
      videoPath: 'dadi.mov',
      language: 'en',
    );

    now = now.add(const Duration(seconds: 9));
    final job = await repository.getJob(created['job_id']! as String);

    expect(job.hasVideo, isTrue);
    expect(job.stage, JobStage.verifying_video);
  });
}
