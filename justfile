set windows-shell := ["powershell.exe", "-NoLogo", "-NoProfile", "-NonInteractive", "-Command"]

[doc("List available recipes")]
default:
    @just --list

[doc("Resolve Dart dependencies")]
setup:
    dart pub get

[doc("Explain why this package has no build artifact")]
build:
    @echo "imghash is a Dart library; there is no standalone build. Try: dart run example/imghash_example.dart"

[doc("Analyze and check Dart formatting without modifying files")]
check:
    dart analyze --fatal-infos
    dart format --output=none --set-exit-if-changed .

[doc("Format Dart source")]
fmt:
    dart format .

[doc("Run the full test suite through Tuna")]
[unix]
test:
    "$HOME/.local/bin/tuna" --port 49783 -- dart test

[doc("Run the full test suite through Tuna")]
[windows]
test:
    $ErrorActionPreference = 'Stop'; & "$env:LOCALAPPDATA\Tuna\bin\tuna.exe" --port 49783 -- cmd.exe /d /c dart test; exit $LASTEXITCODE

alias verify := test

[doc("Verify and benchmark luminance on the JIT and AOT VMs through Tuna")]
[unix]
bench:
    "$HOME/.local/bin/tuna" --port 49783 -- dart run tool/benchmark.dart luminance run --yes

[doc("Verify and benchmark luminance on the JIT and AOT VMs through Tuna")]
[windows]
bench:
    $ErrorActionPreference = 'Stop'; & "$env:LOCALAPPDATA\Tuna\bin\tuna.exe" --port 49783 -- cmd.exe /d /c dart run tool/benchmark.dart luminance run --yes; exit $LASTEXITCODE
