#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TEMP_BASE="${TMPDIR:-/private/tmp}"
if [ -d "$TEMP_BASE/opencode" ]; then TEMP_BASE="$TEMP_BASE/opencode"; fi
OUTPUT="$(mktemp -d "$TEMP_BASE/padded-foundation.XXXXXXXX")"
echo "Foundation artifacts: $OUTPUT"
STEP=environment
finish() {
    status=$?
    python3 -B - "$OUTPUT" "$status" "$STEP" <<'PY'
import json, pathlib, sys
root = pathlib.Path(sys.argv[1])
(root / 'foundation-result.json').write_text(json.dumps(dict(schemaVersion=1,
    status='pass' if sys.argv[2] == '0' else 'blocked', exitStatus=int(sys.argv[2]), lastStep=sys.argv[3],
    artifacts=str(root), scope='T001 only; synthetic model and native own-view prerequisite, not product acceptance'), indent=2) + '\n')
PY
    if [ "$status" -ne 0 ]; then echo "NATIVE-EVIDENCE-BLOCKED: $STEP; artifacts: $OUTPUT" >&2; fi
}
trap finish EXIT
cd "$ROOT"
bash scripts/native-environment.sh "$OUTPUT/environment"
mkdir -p "$OUTPUT/cache" "$OUTPUT/config" "$OUTPUT/security" "$OUTPUT/modules"
export CLANG_MODULE_CACHE_PATH="$OUTPUT/modules"
export SWIFTPM_MODULECACHE_OVERRIDE="$OUTPUT/modules"
export SDKROOT="$(python3 -B -c 'import json,sys; print(json.load(open(sys.argv[1]))["selectedSDK"])' "$OUTPUT/environment/environment.json")"
FLAGS=(--scratch-path "$OUTPUT/build" --cache-path "$OUTPUT/cache" --config-path "$OUTPUT/config" --security-path "$OUTPUT/security" --disable-sandbox)
STEP=compile-NativeSurfaceProbe
swift build "${FLAGS[@]}" --product NativeSurfaceProbe > "$OUTPUT/build.log" 2>&1
BIN="$(swift build "${FLAGS[@]}" --show-bin-path)"
STEP=execute-native-render-button-fullscreen
python3 -B - "$BIN/NativeSurfaceProbe" "$OUTPUT/native" <<'PY'
import pathlib, subprocess, sys
output = pathlib.Path(sys.argv[2]); output.mkdir(parents=True)
try:
    with (output / 'execution.log').open('w') as log:
        result = subprocess.run([sys.argv[1], str(output)], stdout=log, stderr=subprocess.STDOUT, timeout=30)
    sys.exit(result.returncode)
except subprocess.TimeoutExpired:
    print('NATIVE-EVIDENCE-BLOCKED: probe process timeout', file=sys.stderr)
    sys.exit(1)
PY
STEP=DomainCoreTests
swift test "${FLAGS[@]}" --filter DomainCoreTests > "$OUTPUT/tests.log" 2>&1
STEP=required-evidence-inventory
python3 -B - "$OUTPUT" <<'PY'
import hashlib, json, pathlib, sys
root = pathlib.Path(sys.argv[1])
tests = (root / 'tests.log').read_text()
required = {
    'FixtureMatrixTests': [
        'testFixtureMatrixAllSixStatusesXMLAndExplicitBinaryE9E10E11N5',
        'testFixtureMatrixEveryMissingAndWrongWriterTypeBothEncodings',
        'testFixtureMatrixDuplicateSerializedKeysXMLAndBinaryBeforeLossyDecode',
        'testFixtureMatrixUnknownVersionsIdentityAndHistoricalUnverified',
        'testFixtureMatrixSourceTrustAnnotationsAndReceiptCleanupDebt',
        'testFixtureMatrixPendingBindingsAvailabilityAndConflictsE9',
        'testFixtureMatrixMalformedBoundedAndTruncatedInput',
    ],
    'RuntimeTests': [
        'testOrderedGatesIndependentAxesAndDuplicateConnection', 'testScenarioFailureMatrixAndNoTokenAcrossFailedGate',
        'testReconnectProfileOverlayAndRetainedWork', 'testEvidenceBindingsReplayAndMalformedArguments',
        'testInputOriginGenerationAndLossRaces', 'testGeometryCornersNegativeOriginOutsideAndOverflow',
        'testCodableSeamAndNegativeOriginCommand',
    ],
}
for suite, names in required.items():
    for name in names:
        assert f"Test Case '-[DomainCoreTests.{suite} {name}]' passed (" in tests, f'missing executed evidence: {suite}.{name}'
native = json.loads((root / 'native/native-probe.json').read_text())
assert native['status'] == 'pass'
assert set(native['steps']) == {
    'main-thread-NSApplication-NSWindow-NSHostingView', 'drawn-framebuffer-and-nonblank-own-view-bitmaps',
    'real-NSButton-hitTest-performClick-target-action', 'fullscreen-enter-completed', 'fullscreen-exit-completed'}
for image in ['framebuffer.png', 'hosting.png', 'window.png']:
    assert (root / 'native' / image).read_bytes().startswith(b'\x89PNG\r\n\x1a\n')
files = sorted(p for p in pathlib.Path('Fixtures/Legacy').iterdir() if p.is_file())
hashes = {str(p): hashlib.sha256(p.read_bytes()).hexdigest() for p in files}
(root / 'fixture-input-hashes.json').write_text(json.dumps(hashes, indent=2) + '\n')
(root / 'executed-test-inventory.json').write_text(json.dumps(required, indent=2) + '\n')
PY
STEP=complete
echo "Foundation Verify passed; retained artifacts: $OUTPUT"
