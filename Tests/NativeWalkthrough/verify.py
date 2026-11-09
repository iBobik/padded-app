"""Fixed local build/test driver. No project Verify during task implementation.

Only installed tools, committed local packages and own generated app views.
All mutable build/proof/evidence outputs use an exclusive explicit scratch root.
The parent remains the authority for base-plus-only-task isolated verification.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import signal
import shutil
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[2]
TEMP = (Path(subprocess.check_output(['/usr/bin/getconf', 'DARWIN_USER_TEMP_DIR'],
        env={'PATH': '/usr/bin:/bin'}, text=True, timeout=5).strip()).resolve() / 'opencode')


def write(path, data):
    with path.open('x') as stream:
        json.dump(data, stream, indent=2, sort_keys=True)
        stream.write('\n')


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def run(args, output, name, timeout, env):
    # No arbitrary executable adapter: callers are fixed below; tool argv is
    # additionally restricted here. No shell=True, user command or endpoint.
    allowed = {'/bin/bash', '/usr/bin/xcodebuild', '/usr/bin/otool', '/usr/bin/nm', sys.executable}
    own_app = output / 'PaddedSynthetic.app/Contents/MacOS/PaddedSynthetic'
    if args[0] not in allowed and args[0] != str(own_app):
        raise ValueError('undeclared build/probe command')
    started = time.monotonic()
    with (output / (name + '.log')).open('xb') as log:
        child = subprocess.Popen(args, cwd=ROOT, env=env, stdout=log, stderr=subprocess.STDOUT, start_new_session=True)
        try:
            code = child.wait(timeout=timeout)
        finally:
            # Give nested reviewed proof drivers a chance to reap their own
            # bounded compiler/case groups on cancellation, then force cleanup.
            try:
                os.killpg(child.pid, signal.SIGTERM)
            except ProcessLookupError:
                pass
            try:
                child.wait(timeout=10)
            except subprocess.TimeoutExpired:
                pass
            try:
                os.killpg(child.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
            child.wait()
            write(output / (name + '.command.json'), dict(arguments=args, exitCode=child.returncode,
                  elapsedSeconds=time.monotonic() - started, wallLimitSeconds=timeout,
                  processGroupID=child.pid, processGroupCleaned=True))
    if code != 0:
        raise ValueError(name + ' exit ' + str(code) + '; ' + str(output / (name + '.log')))
    return (output / (name + '.log')).read_text()


def project_inventory(output):
    # Ship-only: require all source inputs tracked, explicit resource/scheme/build
    # references and both independent package test inventories, not auto-discovery
    # that silently passes if a deliverable disappears.
    import importlib.util
    spec = importlib.util.spec_from_file_location('scope', ROOT / 'scripts/check-no-effects.py')
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    files = module.inventory()
    tracked = set(subprocess.check_output(['git', 'ls-files'], cwd=ROOT, text=True).splitlines())
    if not set(files) <= tracked:
        raise ValueError('untracked declared ship inputs: ' + str(set(files) - tracked))
    pbx = (ROOT / 'PaddedSynthetic.xcodeproj/project.pbxproj').read_text()
    required = [p for p in files if p.endswith('.swift') and p.startswith(('App/', 'Tests/NativeWalkthrough/', 'Tests/SafetyBoundary/'))]
    required += ['docs/candidate-audit.md', 'docs/native-proof-gates.md', 'docs/proof-provenance.json']
    if any(p not in pbx for p in required) or 'XCLocalSwiftPackageReference' not in pbx or 'productName = DomainCore' not in pbx:
        raise ValueError('missing explicit app source/resource/local-product linkage')
    if set(p.name for p in (ROOT / 'Tests/DomainCoreTests').glob('*.swift')) != {'RuntimeTests.swift', 'FixtureMatrixTests.swift'}:
        raise ValueError('foundation test inventory')
    if set(p.name for p in (ROOT / 'ProtocolProof/Tests/BoundedModelTests').glob('*.swift')) != {'ModelTests.swift'}:
        raise ValueError('protocol test inventory')
    write(output / 'project-input-inventory.json', {'files': files, 'appReferences': required,
          'rootPackageTests': ['FixtureMatrixTests', 'RuntimeTests'], 'proofPackageTests': ['ModelTests'],
          'note': 'Executed method inventories required by dependency Verifies; no suite is silently optional.'})


def main(project=False):
    if sys.version_info < (3, 9) or not TEMP.is_dir():
        raise ValueError('Python 3.9+ and approved existing scratch required')
    output = Path(tempfile.mkdtemp(prefix='padded-t003-', dir=TEMP))
    print('T003 artifacts: ' + str(output), flush=True)
    env = {'PATH': '/usr/bin:/bin:/usr/sbin:/sbin', 'LANG': 'en_US.UTF-8', 'PYTHONDONTWRITEBYTECODE': '1'}
    for key, folder in [('HOME', 'home'), ('TMPDIR', 'tmp'), ('CLANG_MODULE_CACHE_PATH', 'modules'),
                        ('SWIFTPM_MODULECACHE_OVERRIDE', 'swift-modules')]:
        path = output / folder
        path.mkdir()
        env[key] = str(path)
    step = 'inventory'
    try:
        if project:
            project_inventory(output)
        original = {p.relative_to(ROOT).as_posix(): sha(p) for p in (ROOT / 'Fixtures/Legacy').iterdir() if p.is_file()}
        write(output / 'fixture-original-hashes.json', original)
        step = 'pre-execution-source-scan'
        run([sys.executable, '-B', str(ROOT / 'scripts/check-no-effects.py'), '--output', str(output), '--source-only'], output, 'source-scan', 30, env)
        step = 'foundation-Verify'
        foundation = run(['/bin/bash', str(ROOT / 'scripts/verify-foundation.sh')], output, 'foundation', 360, env)
        foundation_path = next(Path(line.split(': ', 1)[1]) for line in foundation.splitlines() if line.startswith('Foundation artifacts: '))
        foundation_result = json.loads((foundation_path / 'foundation-result.json').read_text())
        assert foundation_result['status'] == 'pass'
        write(output / 'foundation-evidence-location.json', {'path': str(foundation_path), 'result': foundation_result})
        step = 'protocol-Verify'
        proof = run(['/bin/bash', str(ROOT / 'ProtocolProof/verify.sh'), '--output', str(output / 'protocol')], output, 'protocol', 360, env)
        # Use the complete independently retained, byte-identical closure, not
        # outputs that disappear when the parent retires its verification sidecar.
        manifest_path = next(Path(line.split(': ', 1)[1]) for line in proof.splitlines() if line.startswith('Retained proof manifest: '))
        retention = json.loads(manifest_path.read_text())
        invocation = Path(retention['retainedInvocation'])
        for record in retention['files']:
            assert sha(invocation / record['path']) == record['sha256']
        prior = json.loads((invocation / 'repeat-retention.json').read_text())
        red, repeat = [invocation / x['path'] for x in prior['priorReceiptHashes']]
        receipts = [invocation / 'receipt.json', repeat, red]
        assert len({json.loads(p.read_text())['runID'] for p in receipts}) == 3
        assert [json.loads(p.read_text())['status'] for p in receipts] == ['pass', 'pass', 'fail']
        write(output / 'protocol-retention-location.json', {'manifest': str(manifest_path), 'sha256': sha(manifest_path), 'receipts': [str(p) for p in receipts]})
        invalid = output / 'invalid-receipts'
        invalid.mkdir()
        (invalid / 'malformed.json').write_text('{"schemaVersion":')
        # Alter only new test copies; never change a retained receipt/hash.
        altered = json.loads(receipts[0].read_text())
        altered['schemaVersion'] = 2
        write(invalid / 'unknown-version.json', altered)
        altered = json.loads(receipts[0].read_text())
        tampered = invalid / 'tampered-run'
        tampered.mkdir()
        # Reach an actual digest mismatch, not just a missing-copy error. Copy
        # every earlier source reference and the first artifact byte-for-byte.
        for item in altered['code'] + altered['artifacts'][:1]:
            destination = tampered / item['path']
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(invocation / item['path'], destination)
        altered['artifacts'][0]['sha256'] = '0' * 64
        write(tampered / 'receipt.json', altered)
        paths = [str(p) for p in receipts] + [str(invalid / p) for p in ['malformed.json', 'unknown-version.json', 'tampered-run/receipt.json', 'missing.json']]
        write(output / 'receipt-paths.json', paths)
        step = 'Xcode-app-build'
        run(['/usr/bin/xcodebuild', '-project', str(ROOT / 'PaddedSynthetic.xcodeproj'), '-scheme', 'PaddedSynthetic',
             '-configuration', 'Debug', '-destination', 'platform=macOS,arch=arm64', '-derivedDataPath', str(output / 'DerivedData'),
             '-clonedSourcePackagesDirPath', str(output / 'packages'), '-disableAutomaticPackageResolution',
             '-onlyUsePackageVersionsFromResolvedFile', '-skipPackageUpdates',
             'CODE_SIGNING_ALLOWED=NO', 'CODE_SIGNING_REQUIRED=NO', 'CODE_SIGN_IDENTITY=', 'build'], output, 'xcodebuild', 360, env)
        built_app = output / 'DerivedData/Build/Products/Debug/PaddedSynthetic.app'
        if any(p.is_symlink() for p in built_app.rglob('*')):
            raise ValueError('unexpected symlink in generated own app bundle')
        shutil.copytree(built_app, output / 'PaddedSynthetic.app')
        executable = output / 'PaddedSynthetic.app/Contents/MacOS/PaddedSynthetic'
        if not executable.is_file() or not os.access(executable, os.X_OK):
            raise ValueError('missing executable app')
        if list(executable.parents[2].rglob('*.dylib')):
            raise ValueError('undeclared bundled dynamic artifact; Debug dylib trampoline is disabled so inventory covers actual app code')
        for tool, flags in [('otool', ['-L']), ('nm', ['-u'])]:
            run(['/usr/bin/' + tool] + flags + [str(executable)], output, tool, 30, env)
        probes = [p for p in (foundation_path / 'build').rglob('NativeSurfaceProbe')
                  if p.is_file() and not any(part.endswith('.dSYM') for part in p.parts)]
        if len(probes) != 1:
            raise ValueError('ambiguous/missing executed foundation probe binary')
        proof_receipt = json.loads(receipts[0].read_text())
        proof_binaries = [invocation / r['path'] for r in proof_receipt['artifacts'] if Path(r['path']).name == 'protocol-proof']
        if len(proof_binaries) != 1:
            raise ValueError('ambiguous/missing executed protocol binary')
        compiled = output / 'compiled'
        compiled.mkdir()
        products = [{'kind': 'app', 'executedOrigin': str(executable), 'retainedCopy': str(executable), 'sha256': sha(executable)}]
        for name, binary in [('probe', probes[0]), ('proof', proof_binaries[0])]:
            retained_binary = compiled / binary.name
            shutil.copyfile(binary, retained_binary)
            retained_binary.chmod(0o500)
            assert sha(retained_binary) == sha(binary)
            products.append({'kind': name, 'executedOrigin': str(binary), 'retainedCopy': str(retained_binary), 'sha256': sha(binary)})
            for tool, flags in [('otool', ['-L']), ('nm', ['-u'])]:
                run(['/usr/bin/' + tool] + flags + [str(retained_binary)], output, name + '-' + tool, 30, env)
        write(output / 'compiled-products.json', products)
        step = 'native-own-app-walkthrough'
        run([str(executable), '--walkthrough', str(output / 'native'), '--receipts', str(output / 'receipt-paths.json')], output, 'native-execution', 600, env)
        index = json.loads((output / 'native/walkthrough-index.json').read_text())
        if index['status'] != 'pass' or len(index['steps']) < 50 or len(index['actions']) < 80:
            raise ValueError('missing native walkthrough steps/actions')
        surfaces = {x['surface'] for x in index['steps']}
        assert surfaces == {'Synthetic domain overview', 'Synthetic session viewport', 'Synthetic safety diagnostics'}
        for record in index['steps']:
            image = output / 'native' / record['image']
            assert image.read_bytes().startswith(b'\x89PNG\r\n\x1a\n') and sha(image) == record['imageSHA256']
        assert all(sha(ROOT / p) == digest for p, digest in original.items())
        step = 'bounded-no-effects-and-output-scan'
        run([sys.executable, '-B', str(ROOT / 'scripts/check-no-effects.py'), '--output', str(output)], output, 'no-effects', 60, env)
        pre = json.loads((output / 'source-scan.json').read_text())['sourceInventory']
        post = json.loads((output / 'no-effects.json').read_text())['sourceInventory']
        assert pre == post, 'source inputs changed during verification'
        step = 'complete'
        write(output / 'verification-result.json', {'status': 'pass', 'step': step, 'projectInventory': project,
              'nativeIndex': str(output / 'native/walkthrough-index.json'), 'appExecutableSHA256': sha(executable),
              'scope': 'M001 synthetic own-view wiring and bounded no-effects evidence only'})
        scope = json.loads((ROOT / 'docs/m001-safety-scope.json').read_text())
        final_files = []
        for path in sorted(output.rglob('*')):
            relative = path.relative_to(output)
            if path.is_symlink() or any(part in scope['scratchOnlyBuildTrees'] for part in relative.parts) or not path.is_file():
                continue
            final_files.append({'path': relative.as_posix(), 'sha256': sha(path)})
        write(output / 'artifact-inventory.json', {'schemaVersion': 1, 'files': final_files,
              'note': 'Finalized after all producers exit, including no-effects output/log/command and result; excludes this self-referential manifest, build/cache scratch. Dependency evidence has separately hash-bound closure inventories.'})
        print('T003 Verify passed; retained artifacts: ' + str(output), flush=True)
        return 0
    except BaseException as error:
        write(output / 'verification-result.json', {'status': 'blocked', 'step': step, 'failure': str(error)})
        print('NATIVE-EVIDENCE-BLOCKED: ' + step + ': ' + str(error) + '; artifacts: ' + str(output), file=sys.stderr, flush=True)
        return 1


if __name__ == '__main__':
    def interrupted(signum, frame):
        raise InterruptedError('verification interrupted: ' + str(signum))
    signal.signal(signal.SIGTERM, interrupted)
    signal.signal(signal.SIGINT, interrupted)
    parser = argparse.ArgumentParser()
    parser.add_argument('--project-inventory', action='store_true')
    options = parser.parse_args()
    sys.exit(main(options.project_inventory))
