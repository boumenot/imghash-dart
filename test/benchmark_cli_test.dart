import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

void main() {
  final script = File('tool/benchmark.dart').absolute.path;
  late Directory workingDirectory;

  setUp(() {
    workingDirectory = Directory.systemTemp.createTempSync('imghash-bench-');
    addTearDown(() => workingDirectory.deleteSync(recursive: true));
  });

  Future<ProcessResult> runBenchmark(List<String> args) => Process.run(
        Platform.resolvedExecutable,
        [script, 'luminance', 'run', ...args],
        workingDirectory: workingDirectory.path,
      );

  test('dry run reports both verification steps and writes nothing', () async {
    final result = await runBenchmark(['--dry-run']);

    expect(result.exitCode, 0, reason: '${result.stderr}');
    final plan = jsonDecode(result.stdout as String) as Map<String, dynamic>;
    final steps = (plan['steps'] as List<dynamic>).cast<Map<String, dynamic>>();
    for (final (runtime, filename) in [
      ('JIT', 'jit.csv'),
      ('AOT', 'aot.csv')
    ]) {
      final measurement =
          steps.indexWhere((step) => step['runtime'] == runtime);
      expect(measurement, greaterThan(0));
      expect(steps[measurement]['output'], endsWith('/$filename'));
      expect(steps[measurement - 1]['argv'], contains('--verify'));
    }
    expect(workingDirectory.listSync(), isEmpty);
  });

  test('a real run requires explicit confirmation', () async {
    final result = await runBenchmark([]);

    expect(result.exitCode, isNot(0));
    expect(result.stderr, contains('luminance run --yes'));
    expect(workingDirectory.listSync(), isEmpty);
  });
}
