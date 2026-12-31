import 'dart:convert';
import 'dart:io';

import '../benchmark/kernels.dart' as kernels;

const _usage = 'dart run tool/benchmark.dart luminance run';
const _outputDirectory = '.dart_tool/luminance_benchmark';

Future<void> main(List<String> args) async {
  switch (args) {
    case [] || ['--help']:
      stdout
          .writeln('Usage: dart run tool/benchmark.dart <benchmark> <action>\n'
              'Benchmarks: luminance\nExample: $_usage --help');
    case ['luminance'] || ['luminance', '--help']:
      stdout.writeln('Usage: dart run tool/benchmark.dart luminance <action>\n'
          'Actions: run (verify and measure the JIT and AOT variants)\n'
          'Example: $_usage --dry-run');
    case ['luminance', 'run', '--help']:
      stdout.writeln('''
Usage: $_usage [--dry-run | --yes]
  --dry-run  Print the execution plan as JSON without running it.
  --yes      Run and replace jit.csv and aot.csv in $_outputDirectory.
Environment: VARIANTS, WARMUP_MS, SAMPLE_MS, SAMPLES (see benchmark/README.md).
Example on a shared-Tuna machine: just bench
Example without running a benchmark: $_usage --dry-run''');
    case ['luminance', 'run', '--dry-run']:
      stdout
          .writeln(jsonEncode({'steps': _steps().map((s) => s.plan).toList()}));
    case ['luminance', 'run', '--yes']:
      try {
        _validateEnvironment();
        exitCode = await _run(_steps());
      } on FormatException catch (error) {
        _usageError(error.message);
      } on ProcessException catch (error) {
        _runError(error);
      } on FileSystemException catch (error) {
        _runError(error);
      }
    case ['luminance', 'run']:
      _usageError('A real run requires --yes to replace the CSV results.');
    default:
      _usageError('Unknown benchmark, action, or option.');
  }
}

void _usageError(String message) {
  stderr.writeln('$message\nExample: just bench (CLI: $_usage --yes)');
  exitCode = 64;
}

void _runError(Object error) {
  stderr.writeln(
    '$error\nRun from the repository root with: just setup && just bench',
  );
  exitCode = 1;
}

void _validateEnvironment() {
  final environment = Platform.environment;
  for (final (name, minimum) in [
    ('WARMUP_MS', 0),
    ('SAMPLE_MS', 1),
    ('SAMPLES', 1)
  ]) {
    final value = environment[name];
    if (value != null && (int.tryParse(value) ?? -1) < minimum) {
      throw FormatException('$name must be an integer >= $minimum.');
    }
  }
  final variants = environment['VARIANTS'];
  if (variants != null &&
      variants
          .split(',')
          .any((variant) => !kernels.kernels.containsKey(variant))) {
    throw FormatException('VARIANTS must be a comma-separated selection of '
        '${kernels.kernels.keys.join(', ')}.');
  }
}

class _Step {
  const _Step(this.argv, {this.runtime, this.output});

  final List<String> argv;
  final String? runtime;
  final String? output;

  Map<String, Object?> get plan => {
        'argv': this.argv,
        if (this.runtime != null) 'runtime': this.runtime,
        if (this.output != null) 'output': this.output,
      };
}

List<_Step> _steps() {
  final dart = Platform.resolvedExecutable;
  const driver = '$_outputDirectory/luminance.dart';
  final aot = File('$_outputDirectory/aot${Platform.isWindows ? '.exe' : ''}')
      .absolute
      .path;
  return [
    _Step([dart, 'run', 'benchmark/prepare.dart']),
    _Step([dart, 'run', driver, '--verify']),
    _Step([dart, 'run', driver],
        runtime: 'JIT', output: '$_outputDirectory/jit.csv'),
    _Step([dart, 'compile', 'exe', driver, '-o', aot]),
    _Step([aot, '--verify']),
    _Step([aot], runtime: 'AOT', output: '$_outputDirectory/aot.csv'),
  ];
}

Future<int> _run(List<_Step> steps) async {
  final measurements = <String, String>{};
  for (final step in steps) {
    stderr.writeln(step.argv.join(' '));
    final runtime = step.runtime;
    final result = await Process.run(
      step.argv.first,
      step.argv.sublist(1),
      environment: runtime == null ? null : {'RUNTIME': runtime},
    );
    stderr.write(result.stderr);
    final output = step.output;
    if (result.exitCode != 0) {
      stderr
        ..write(result.stdout)
        ..writeln(
            'Benchmark step exited ${result.exitCode}. Retry: just bench');
      return result.exitCode;
    }
    if (output == null) {
      stderr.write(result.stdout);
    } else {
      measurements[output] = result.stdout as String;
    }
  }
  for (final entry in measurements.entries) {
    File(entry.key).writeAsStringSync(entry.value);
  }
  stdout.writeln(jsonEncode({'csv': measurements.keys.toList()}));
  return 0;
}
