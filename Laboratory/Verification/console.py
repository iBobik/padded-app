#!/usr/bin/env python3
"""T004: build and exercise the actual unsigned Safe app in exclusive scratch.
No root/M001/project Verify; no native target, signing or authorization effects.
All current sources, tools, raw output, bitmaps and red/interrupted proof survive.
"""
import json
import copy
from collections import Counter
from pathlib import Path
import plistlib
import re
import shutil
import sys
import tempfile

sys.dont_write_bytecode = True
from readiness import Blocked, TEMP, check, environment, run, sha
from safe_scope import APP, PURE, inspect, inspect_linked, insist, inventory

ROOT = Path(__file__).resolve().parents[1]


def verify_coverage(checks, captures):
    # Independent inventory of the original Safe walkthrough, not the app's menu.
    scenarios = {
        'positive', 'configuration', 'signature', 'restored-consent', 'native',
        'missing-enrollment', 'wrong-clone', 'wrong-run', 'stale-endpoint', 'replay',
        'rollback', 'empty-guid', 'unknown-guid', 'changed-key', 'unknown-key',
        'duplicate', 'replacement-denied', 'replacement', 'disk-short', 'ram-short',
        'unsupported', 'samples', 'threshold', 'overflow', 'missing-component', 'malformed',
    } | {n + '.' + s for n in ['preparation', 'terms', 'readiness', 'signing', 'consent']
         for s in ['missing', 'denied', 'revoked', 'unknown']}
    milestones = Counter('scenario-' + s.replace('.', '-') for s in scenarios)
    milestones.update([
        'empty', 'loaded-synthetic', 'captured-full-baseline', 'all-components-diverged',
        'full-restore', 'repeat-restore', 'two-clone-namespaces', 'real-lock-contention-refused',
        'omitted-required-evidence-error', 'prior-red-and-interrupted-discovered', 'final-reloaded-console',
    ])
    milestones.update('interrupt-' + op + '-' + stage for op in ['retention', 'restore']
                      for stage in ['incomplete', 'reloaded-discovery', 'recovered'])
    milestones.update('loading-' + op for op in [
        'load', 'capture', 'diverge', 'restore', 'repeat', 'clone-b', 'contention',
        'omitted-evidence', 'interrupt-retention', 'interrupt-restore', 'discover',
    ])
    milestones.update({'loading-evaluate': len(scenarios), 'loading-reload': 3, 'loading-recover': 2})
    observations = {
        'empty-and-native-controls-disabled-with-no-target-action',
        'actual-full-copy-capture-all-components-diverge-restore-repeat-preserve',
        'two-independent-actual-clone-and-result-namespaces-real-lock-contention',
        'omitted-required-evidence-refused-not-green',
        'interrupt-retention:reload-discover-preserve-recover',
        'interrupt-restore:reload-discover-preserve-recover',
        'new-window-reload-retains-three-prior-red-and-two-interrupted-snapshots',
    }
    insist(observations <= set(checks), 'required walkthrough observation missing')
    for kind, required, observed in [
        ('scenario check', Counter('scenario:' + s for s in scenarios),
         Counter(c for c in checks if c.startswith('scenario:'))),
        ('capture', milestones, Counter(c['name'] for c in captures)),
    ]:
        for name, count in required.items():
            if observed[name] < count:
                raise Blocked('missing ' + kind + ': ' + name)
        insist(observed == required, 'unexpected ' + kind + ' coverage')


def missing_case_controls(checks, captures):
    controls = []
    for reason, changed_checks, changed_captures in [
        ('missing scenario check: scenario:disk-short', [c for c in checks if c != 'scenario:disk-short'], captures),
        ('missing capture: scenario-disk-short', checks, [c for c in captures if c['name'] != 'scenario-disk-short']),
    ]:
        try:
            verify_coverage(changed_checks, changed_captures)
        except Blocked as error:
            insist(str(error) == reason, 'incorrect missing-case rejection: ' + str(error))
            controls.append(str(error))
        else:
            raise Blocked('missing-case control accepted: ' + reason)
    return controls


def main():
    insist(sys.version_info >= (3, 9) and TEMP.is_dir(), 'Python >=3.9 and approved temporary parent required')
    scratch = Path(tempfile.mkdtemp(prefix='padded-m002-t004-', dir=TEMP))
    print('T004 retained evidence: ' + str(scratch), flush=True)
    result = dict(schemaVersion=1, status='blocked', evidenceClass='model/own-view', nativeAcceptance='SC1–SC4 unverified',
                  sourceRoot=str(ROOT), scratch=str(scratch), commands=[],
                  limits=dict(jobs=2, buildSeconds=240, walkthroughSeconds=150, outputBytesPerCommand=8388608, retainedBytes=2200000000),
                  scope='Exact Safe app/pure package/build/linked/output closure and actual own-window controls/bitmaps only',
                  limitations=['No VM, native provenance, capacity, permission, isolation or durability acceptance',
                               'Temporary result retention is not a lab persistent store or backup',
                               'Trusted installed compilers/AppKit are not syscall-sandboxed; no OS-wide absence/security claim'])
    try:
        source = scratch / 'source'; source.mkdir()
        inputs = APP + PURE + ['Package.swift', 'Sources/LabTransactions/README.md']
        for folder in ['Contracts', 'Tests/LabContractsTests', 'Tests/LabTransactionsTests']:
            inputs += [str(p.relative_to(ROOT)) for p in (ROOT / folder).rglob('*') if p.is_file()]
        inputs += ['PaddedLaboratory.xcodeproj/project.pbxproj', 'PaddedLaboratory.xcodeproj/xcshareddata/xcschemes/PaddedLaboratorySafe.xcscheme']
        inputs += ['Verification/' + name for name in ['console.py', 'safe_scope.py', 'readiness.py']]
        for rel in sorted(inputs):
            path = ROOT / rel
            insist(path.is_file() and not path.is_symlink(), 'regular source required ' + rel)
            dest = source / rel; dest.parent.mkdir(parents=True, exist_ok=True); shutil.copyfile(path, dest)
        result['sourceInventory'] = inventory(source)
        # Actual current app readiness precedes either dependent build.
        ready_path = scratch / 'readiness'; ready_path.mkdir()
        ready = check('app', ready_path); result['readiness'] = ready
        build = scratch / 'build'; build.mkdir()
        env = environment(build); env['SDKROOT'] = ready['sdk']

        def command(args, name, timeout=30, custom_env=None, cwd=None):
            log = scratch / (name + '.log')
            record = run([str(a) for a in args], cwd or build, custom_env or env, log, timeout)
            record['output'] = log.name; result['commands'].append(record)
            insist(not record['timedOut'] and not record['remainingProcessGroup'], 'owned group timeout/leftover: ' + name)
            return record, log.read_text(errors='replace')

        parsed = scratch / 'project.json'
        record, _ = command(['/usr/bin/plutil', '-convert', 'json', '-o', parsed, source / 'PaddedLaboratory.xcodeproj/project.pbxproj'], 'project-parse')
        insist(record['exitStatus'] == 0, 'project parse failed')
        result['safeGraph'] = inspect(source, json.loads(parsed.read_text()))
        # The package uses implicit source discovery. Check the actual live
        # directories too, so a new unlisted file cannot disappear in the copy
        # and produce a passing but incomplete graph inventory.
        insist(inspect(ROOT, json.loads(parsed.read_text())) == result['safeGraph'], 'live/copied Safe graph differs')
        project_data = json.loads(parsed.read_text())
        graph_controls = []
        for variant in ['native-dependency', 'script-phase', 'signing', 'native-source']:
            changed = copy.deepcopy(project_data)
            objects = changed['objects']
            target = objects['E00000000000000000000001']
            if variant == 'native-dependency':
                target['dependencies'].append('forbidden-native-dependency')
            elif variant == 'script-phase':
                objects['forbidden-script'] = dict(isa='PBXShellScriptBuildPhase', files=[])
                target['buildPhases'].append('forbidden-script')
            elif variant == 'signing':
                objects['E00000000000000000000005']['buildSettings']['CODE_SIGNING_ALLOWED'] = 'YES'
            else:
                objects['B00000000000000000000001']['path'] = 'Native/Forbidden.swift'
            try:
                inspect(source, changed)
            except Blocked:
                graph_controls.append(dict(variant=variant, rejected=True))
            else:
                raise Blocked('unsafe Safe build graph negative accepted: ' + variant)
        sibling = copy.deepcopy(project_data)
        sibling['objects']['unlinked-sibling-control'] = dict(isa='PBXNativeTarget', name='UnlinkedBoundaryControl', buildPhases=[])
        insist(inspect(source, sibling) == result['safeGraph'], 'unreachable sibling changed Safe graph')
        result['safeGraphControls'] = dict(rejected=graph_controls, unreachableSiblingDoesNotChangeSafeGraph=True)
        derived = build / 'derived'
        xargs = [ready['xcodebuild'], '-project', source / 'PaddedLaboratory.xcodeproj', '-scheme', 'PaddedLaboratorySafe',
                 '-configuration', 'Safe', '-derivedDataPath', derived, '-clonedSourcePackagesDirPath', build / 'packages',
                 '-disableAutomaticPackageResolution', '-skipPackageUpdates', '-jobs', '2',
                 'CODE_SIGNING_ALLOWED=NO', 'CODE_SIGNING_REQUIRED=NO', 'CODE_SIGN_IDENTITY=',
                 'ONLY_ACTIVE_ARCH=YES',
                 'COMPILER_INDEX_STORE_ENABLE=NO', 'SWIFT_ENABLE_EXPLICIT_MODULES=NO',
                 'CLANG_MODULE_CACHE_PATH=' + env['CLANG_MODULE_CACHE_PATH']]
        record, text = command(xargs + ['build'], 'app-build', 240)
        insist(record['exitStatus'] == 0 and '** BUILD SUCCEEDED **' in text, 'actual Safe app build failed')
        insist(not re.search(r'^\s*(?:CodeSign |/usr/bin/codesign )', text, re.M), 'unexpected signing command')
        result['buildGraphRaw'] = text
        app = derived / 'Build/Products/Safe/PaddedLaboratorySafe.app'
        executable = app / 'Contents/MacOS/PaddedLaboratorySafe'
        insist(executable.is_file() and not (app / 'Contents/_CodeSignature').exists(), 'missing actual unsigned app')
        with (app / 'Contents/Info.plist').open('rb') as stream:
            info = plistlib.load(stream)
        insist(info['CFBundleIdentifier'] == 'io.padded.laboratory.safe' and info['CFBundleExecutable'] == 'PaddedLaboratorySafe', 'wrong built app identity')
        result['appInfo'] = info
        result['appProductInventory'] = inventory(app)
        # Explicit file lists and link command closure from the real build, not
        # a hand-maintained claim that the app happened to use the selected files.
        filelists = list(derived.rglob('*.SwiftFileList'))
        swift_inputs = set()
        for path in filelists:
            for line in path.read_text().splitlines():
                # Xcode canonicalizes /private/var to /var in its source lists.
                # Compare resolved existing files, never accept a different root.
                item = Path(line.strip('"')).resolve(strict=True)
                if item.suffix == '.swift':
                    insist(source in item.parents, 'Swift source outside copied closure')
                    swift_inputs.add(str(item.relative_to(source)))
        insist(swift_inputs == set(APP + PURE), 'actual compiled source closure differs: ' + repr(sorted(swift_inputs)))
        result['compiledSwiftInputs'] = sorted(swift_inputs)
        links = {str(p.relative_to(scratch)): p.read_text() for p in derived.rglob('*.LinkFileList')}
        insist(links, 'actual link input lists missing')
        result['linkFileLists'] = links
        record, libraries = command(['/usr/bin/otool', '-L', executable], 'linked-libraries')
        insist(record['exitStatus'] == 0, 'otool failed')
        record, symbols = command(['/usr/bin/nm', '-u', executable], 'linked-symbols')
        insist(record['exitStatus'] == 0, 'nm failed')
        result['linkedClosure'] = inspect_linked(libraries, symbols)
        result['executableSHA256'] = sha(executable)
        # A separate actual pure package build, sharing no app-derived cache.
        pure = scratch / 'pure'; pure.mkdir()
        penv = environment(pure); penv['SDKROOT'] = ready['sdk']
        args = [ready['swift'], 'build', '-v', '--package-path', source, '--build-system', 'native', '--scratch-path', pure / 'products',
                '--cache-path', pure / 'cache', '--config-path', pure / 'config', '--security-path', pure / 'security',
                '--disable-sandbox', '--disable-automatic-resolution', '--jobs', '2']
        record, text = command(args, 'pure-build', 180, penv, pure)
        insist(record['exitStatus'] == 0 and 'Build complete!' in text, 'pure package build failed')
        result['pureProductInventory'] = inventory(pure, generated=True)

        def walkthrough(name, red=None):
            home = scratch / name; home.mkdir()
            run_env = environment(home)
            for folder, key in [('fixtures', 'LAB_CONSOLE_ROOT'), ('evidence', 'LAB_CONSOLE_OUTPUT')]:
                path = home / folder; path.mkdir(mode=0o700); run_env[key] = str(path)
            if red:
                run_env['LAB_CONSOLE_RED_CONTROL'] = red
            record, text = command([executable, '--walkthrough'], name, 150, run_env, home)
            proof_path = home / 'evidence/walkthrough.json'
            insist(proof_path.is_file(), name + ' missing rendered proof: ' + text[-1000:])
            proof = json.loads(proof_path.read_text())
            insist(proof['executableSHA256'] == result['executableSHA256'], 'walkthrough executed wrong binary')
            insist(proof['actions'] and proof['captures'], 'empty rendered walkthrough')
            for capture in proof['captures']:
                image = home / 'evidence' / capture['image']
                insist(image.is_file() and sha(image) == capture['imageSHA256'] and image.stat().st_size == capture['byteCount'], 'missing bitmap closure')
                insist(capture['nonuniformByteValues'] > 8 and capture['pixelsWide'] > 0, 'blank bitmap')
                insist(capture['labels'] and capture['controls'], 'missing actual label/control visibility inventory')
                insist(all(not c['enabled'] for c in capture['controls'] if c['id'].startswith('native-')), 'enabled native control')
                insist(any('NATIVE-UNVERIFIED' in label['text'] for label in capture['labels']), 'missing native limit')
            if red:
                insist(record['exitStatus'] != 0 and proof['status'] == 'blocked' and proof['failure'].startswith('walkthrough.'), 'deliberate red did not fail executed checks')
            else:
                insist(record['exitStatus'] == 0 and proof['status'] == 'pass', 'own-view failed: ' + proof['failure'])
                verify_coverage(proof['checks'], proof['captures'])
                result['missingCaseControls'] = missing_case_controls(proof['checks'], proof['captures'])
                required = {'load', 'previous', 'next', 'evaluate', 'capture', 'diverge', 'restore', 'repeat', 'clone-b', 'contention', 'interrupt-retention', 'interrupt-restore', 'recover', 'discover', 'reload', 'omitted-evidence'}
                # Both scenario directions must really be operable, not merely drawn.
                insist(required <= {a['id'] for a in proof['actions']}, 'required actual control action missing')
                insist(any(c['state'] == 'loading' for c in proof['captures']) and any(c['state'] == 'empty' for c in proof['captures']), 'empty/loading render missing')
                retained = json.loads((home / 'evidence/retained-result-hashes.json').read_text())
                for rel, digest in retained.items():
                    insist(sha(home / 'fixtures' / rel) == digest, 'retained transaction bytes changed')
                insist(any('/clone-a/' in p for p in retained) and any('/clone-b/' in p for p in retained), 'two result namespaces missing')
                insist(sum(p.endswith('/prior.json') for p in retained) == 4, 'prior red results missing')
                insist(any(p.endswith('receipt-retentionPrepared.json') for p in retained) and any(p.endswith('receipt-staged.json') for p in retained), 'interruption evidence missing')
            return dict(path=str(proof_path), sha256=sha(proof_path), actions=len(proof['actions']), captures=len(proof['captures']), checks=proof['checks'], failure=proof['failure'])

        result['walkthrough'] = walkthrough('current')
        result['redControls'] = {variant: walkthrough(variant, variant) for variant in ['reject-all', 'allow-all']}
        # Current tools actually referenced by verbose build commands, plus the
        # shims and executables already hashed in each command/readiness record.
        observed = set()
        for log in scratch.glob('*.log'):
            for match in re.finditer(r'(?:^|[\s"])(/Applications/[^\s"]+/usr/bin/[A-Za-z0-9_.-]+)', log.read_text(errors='replace')):
                path = Path(match.group(1))
                if path.is_file():
                    observed.add(path)
        result['observedBuildToolHashes'] = {str(path): sha(path) for path in sorted(observed)}
        result['status'] = 'pass'
    except (AssertionError, OSError, ValueError, KeyError, Blocked) as error:
        result['error'] = str(error) or type(error).__name__
    finally:
        try:
            files = inventory(scratch, exclude=('result.json', 'output-inventory.json'), generated=True)
            result['retainedBytes'] = sum(record.get('byteCount', 0) for record in files.values())
            insist(result['retainedBytes'] <= result['limits']['retainedBytes'], 'retained bytes exceeded')
            output = scratch / 'output-inventory.json'
            output.write_text(json.dumps(files, indent=2, sort_keys=True) + '\n')
            result['outputInventorySHA256'] = sha(output)
        except (OSError, Blocked) as error:
            result.update(status='blocked', inventoryError=str(error))
        result['remainingOwnedProcesses'] = any(record['remainingProcessGroup'] for record in result['commands'])
        (scratch / 'result.json').write_text(json.dumps(result, indent=2, sort_keys=True) + '\n')
    print('T004 ' + result['status'] + '; model-only/native-unverified; ' + str(scratch / 'result.json'), flush=True)
    if result['status'] != 'pass':
        print(result.get('error', result.get('inventoryError', 'blocked')), file=sys.stderr)
    return 0 if result['status'] == 'pass' else 1


if __name__ == '__main__':
    raise SystemExit(main())
