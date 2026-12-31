# Luminance benchmark

From the repository root, run `just setup` once, then:

```sh
just bench
```

This admits one [Tuna](../README.md#package-checks) job for generation, JIT
verification and measurement, AOT compilation, and AOT verification and
measurement, in that order. Both verification steps must pass for the command
to succeed. The command replaces `jit.csv` and `aot.csv` under
`.dart_tool/luminance_benchmark/` and prints their paths as JSON. Use
`dart run tool/benchmark.dart luminance run --help` for CLI options or
`dart run tool/benchmark.dart luminance run --dry-run` to see the sequence
without running it or writing files.

**Environments outside the shared-broker policy only** (for example another
contributor's machine that has no shared tuna broker), run the same sequence
directly. A missing runner or unavailable broker on a machine covered by the
policy is a blocker, not a reason to run directly:

```sh
dart run tool/benchmark.dart luminance run --yes
```

`prepare.dart` generates the driver and private comparison copies of the PDQ
library under `.dart_tool/luminance_benchmark/`. The baseline reconstructs the
original luminance loop; the LUT, store, and SIMD copies substitute their
respective loops. The `hoisted` variant uses the actual production luminance
kernel and `Pdq.calculate`. Regenerate after changing production code,
benchmark kernels, or the driver template.

The five variants are the original float32 arithmetic, per-channel float32 LUTs,
LUTs with the final rounding performed by the output store, the latter with
branch/index hoisting, and four-pixel `Float32x4` arithmetic including byte
gathers. All retain the intermediate rounding between the two additions.
The LUTs occupy 3 KiB per isolate, excluding object overhead.

Verification compares every float32 output bit, including the actual production
kernel, for all 16,777,216 RGB triples, all reference fixture inputs, and 300
seeded randomized grayscale/RGB/RGBA images with padding, odd widths, and
nonzero buffer-view offsets. Each variant also checks hash and quality for the
reference fixtures and randomized images.

Measurements use seeded random packed RGB/RGBA input at 64x64, 512x512,
1920x1080, and 4000x3000. Isolated conversion reuses its output allocation;
`calculate` includes all normal allocations and consumes both hash and quality.
Input generation, verification, initialization, and compilation are not timed.
Each case/variant warms up for at least 500 ms, then collects 11 samples with
adaptive batches targeting 100 ms (at least one full invocation). Variants are
shuffled and interleaved within each case. CSV includes median, p10, p90, min,
and max milliseconds per invocation.

Override `WARMUP_MS`, `SAMPLE_MS`, or `SAMPLES` to adjust the run. Run only one
benchmark at a time in each checkout. These are native VM measurements: the
`dart:io` driver does not itself measure Android Flutter performance.

On macOS and Linux, use `VARIANTS=baseline,hoisted just bench` for a focused
measurement. In Windows PowerShell, set `$env:VARIANTS = 'baseline,hoisted'`
before running `just bench`. Both still run the full verification.
See [RESULTS.md](RESULTS.md) for the recorded evaluation and its limitations.
