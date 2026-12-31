set windows-shell := ["powershell.exe", "-NoLogo", "-NoProfile", "-NonInteractive", "-Command"]

[unix]
set positional-arguments

windows_arg := '^[-A-Za-z0-9._/:=\\]+$'

[doc("List available recipes")]
default:
    @just --list

[doc("Resolve Dart dependencies")]
[unix]
setup *args:
    dart pub get "$@"

[doc("Resolve Dart dependencies")]
[windows]
[arg("args", pattern=windows_arg)]
setup *args:
    $ErrorActionPreference = 'Stop'; dart pub get {{ args }}; exit $LASTEXITCODE

[doc("Explain why this package has no build artifact")]
build:
    @echo "imghash is a Dart library; there is no standalone build. Try: dart run example/imghash_example.dart"

[doc("Analyze and check Dart formatting without modifying files")]
check:
    dart analyze --fatal-infos
    dart format --output=none --set-exit-if-changed .

[doc("Format Dart source")]
[unix]
fmt *args:
    if [ "$#" -eq 0 ]; then set -- .; fi; \
        dart format "$@"

[doc("Format Dart source")]
[windows]
[arg("args", pattern=windows_arg)]
fmt *args:
    $ErrorActionPreference = 'Stop'; dart format {{ if args == "" { "." } else { args } }}; exit $LASTEXITCODE

[doc("Run Dart tests through Tuna")]
[unix]
test *args:
    "$HOME/.local/bin/tuna" --port 49783 -- dart test "$@"

[doc("Run Dart tests through Tuna")]
[windows]
[arg("args", pattern=windows_arg)]
test *args:
    $ErrorActionPreference = 'Stop'; & "$env:LOCALAPPDATA\Tuna\bin\tuna.exe" --port 49783 -- cmd.exe /d /c dart test {{ args }}; exit $LASTEXITCODE

alias verify := test

[doc("Verify and benchmark luminance on the JIT and AOT VMs through Tuna")]
[unix]
bench *args:
    if [ "$#" -eq 0 ]; then set -- --yes; fi; \
        "$HOME/.local/bin/tuna" --port 49783 -- dart run tool/benchmark.dart luminance run "$@"

[doc("Verify and benchmark luminance on the JIT and AOT VMs through Tuna")]
[windows]
[arg("args", pattern=windows_arg)]
bench *args:
    $ErrorActionPreference = 'Stop'; & "$env:LOCALAPPDATA\Tuna\bin\tuna.exe" --port 49783 -- cmd.exe /d /c dart run tool/benchmark.dart luminance run {{ if args == "" { "--yes" } else { args } }}; exit $LASTEXITCODE
