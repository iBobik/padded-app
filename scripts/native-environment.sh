#!/bin/bash
set -eu
if [ "$#" -ne 1 ]; then echo 'usage: native-environment.sh OUTPUT_ROOT' >&2; exit 2; fi
python3 -B - "$1" <<'PY'
import json, pathlib, subprocess, sys
root = pathlib.Path(sys.argv[1]).absolute()
root.mkdir(parents=True, exist_ok=True)
commands = [
    ['xcodebuild', '-version'], ['xcodebuild', '-showsdks'],
    ['xcrun', '--find', 'swift'], ['swift', '--version'],
    ['xcrun', '--sdk', 'macosx', '--show-sdk-path'],
    ['xcrun', '--sdk', 'macosx', '--show-sdk-version'],
]
records = []
for command in commands:
    try:
        p = subprocess.run(command, capture_output=True, text=True, timeout=30)
        records.append(dict(command=command, exitStatus=p.returncode, stdout=p.stdout, stderr=p.stderr))
    except (OSError, subprocess.TimeoutExpired) as error:
        records.append(dict(command=command, exitStatus=127, stdout='', stderr=str(error)))
ready = sys.platform == 'darwin' and all(r['exitStatus'] == 0 and r['stdout'].strip() for r in records)
sdk = records[4]['stdout'].strip()
ready = ready and pathlib.Path(sdk).is_dir()
receipt = dict(schemaVersion=1, status='ready' if ready else 'blocked', selectedSDK=sdk, commands=records)
(root / 'environment.json').write_text(json.dumps(receipt, indent=2) + '\n')
print(root / 'environment.json')
if not ready:
    print('NATIVE-EVIDENCE-BLOCKED: installed-tool readiness; see environment.json', file=sys.stderr)
sys.exit(0 if ready else 1)
PY
