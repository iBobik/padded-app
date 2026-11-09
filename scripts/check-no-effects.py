"""Bounded M001 capability check; not a general macOS syscall/security claim."""
import argparse
import ast
import hashlib
import json
import os
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
SCOPE = ROOT / 'docs/m001-safety-scope.json'
# Operative API/command patterns, not words in prose such as "no Keychain".
FORBIDDEN = {
    'account': r'\b(?:ODSession|ODNode|ODRecord|CSIdentity|dscl|sysadminctl|dseditgroup)\b',
    'credential': r'\b(?:SecItem\w*|SecKeychain\w*|LAContext|AuthorizationCreate)\b|import\s+Security\b',
    'service': r'\b(?:launchctl|systemsetup|sharingd|SMJobBless)\b',
    'helper': r'\b(?:SMAppService|NSXPCConnection|SMLoginItemSetEnabled)\b',
    'permission': r'\b(?:AXIsProcessTrusted\w*|AXUIElement\w*|CGPreflight\w*|CGRequest\w*|IOHIDCheckAccess|IOHIDRequestAccess)\b',
    'eventCapture': r'\b(?:CGEvent\w*|CGDisplayStream\w*|CGWindowListCreateImage|CGDisplayCreateImage|SCStream|SCShareableContent|SCScreenshotManager|AVCaptureScreenInput|NSEvent)\b|add(?:Global|Local)MonitorForEvents',
    'vm': r'import\s+Virtualization\b|\bVZ\w*',
    'endpoint': r'\b(?:URLSession|NWConnection|NWListener|CFStreamCreatePairWithSocketToHost|Socket|socket|connectToHost)\b|import\s+Network\b',
    'clipboard': r'\b(?:NSPasteboard|UIPasteboard|pbcopy|pbpaste)\b',
    'realKey': r'\b(?:keyDown|keyUp|flagsChanged|charactersIgnoringModifiers|CGEventKeyboardSetUnicodeString)\b',
    'bypass': r'\b(?:dlopen|dlsym|NSClassFromString|NSSelectorFromString|performSelector|posix_spawn|execve)\s*\(|(?<![.\w])system\s*\(|\bProcess\s*\('
}


def digest(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()


def inventory():
    scope = json.loads(SCOPE.read_text())
    expected = scope['files']
    if len(expected) != len(set(expected)):
        raise ValueError('duplicate source inventory')
    actual = {'.gitignore', 'Package.swift'}
    for folder in scope['sourceRoots']:
        for p in (ROOT / folder).rglob('*'):
            # Generated developer/build outputs are never implicit scan inputs.
            if any(x in ('.build', '.swiftpm', '__pycache__', 'xcuserdata', 'project.xcworkspace') for x in p.parts):
                continue
            if p.is_symlink():
                raise ValueError('symlink source path: ' + str(p))
            if p.is_file():
                actual.add(p.relative_to(ROOT).as_posix())
    if actual != set(expected):
        raise ValueError('undeclared/missing M001 input: ' + str(actual ^ set(expected)))
    for name in expected:
        if not (ROOT / name).is_file() or (ROOT / name).is_symlink():
            raise ValueError('missing regular source: ' + name)
    return sorted(expected)


def scan_text(path, text, scope):
    errors = []
    if path.endswith('.swift'):
        imports = set(re.findall(r'^\s*(?:@testable\s+)?import\s+(\w+)', text, re.M))
        if not imports <= set(scope['swiftImportAllowlist']):
            errors.append('undeclared Swift import')
        for family, pattern in FORBIDDEN.items():
            if re.search(pattern, text):
                errors.append('forbidden ' + family)
        if '.package(' in text or '.plugin(' in text or '.unsafeFlags(' in text or '.linkedLibrary(' in text or '.linkedFramework(' in text:
            errors.append('unreviewed dependency/build capability')
    if path.endswith('.py'):
        tree = ast.parse(text)
        for node in ast.walk(tree):
            if isinstance(node, ast.Import):
                names = [x.name.split('.')[0] for x in node.names]
            elif isinstance(node, ast.ImportFrom):
                names = [(node.module or '').split('.')[0]]
            else:
                names = []
            allowed = set(scope['pythonImportAllowlist'])
            if path == 'ProtocolProof/Tests/retention_tests.py':
                allowed.add('evidence')  # Local sibling, inventoried and hashed.
            if not set(names) <= allowed:
                errors.append('undeclared Python import')
            if isinstance(node, ast.Call):
                if isinstance(node.func, ast.Name) and node.func.id in {'eval', 'exec', 'compile', '__import__'}:
                    errors.append('dynamic Python execution')
                if isinstance(node.func, ast.Attribute) and isinstance(node.func.value, ast.Name):
                    owner, call = node.func.value.id, node.func.attr
                    if owner == 'os' and call in {'system', 'popen', 'execv', 'execve', 'spawnv'}:
                        errors.append('host command bypass')
                    if owner == 'subprocess' and path not in scope['reviewedSubprocessFiles']:
                        errors.append('undeclared subprocess path')
                if any(k.arg == 'shell' and isinstance(k.value, ast.Constant) and k.value.value for k in node.keywords):
                    errors.append('shell execution')
    if path.endswith('.sh'):
        if re.search(r'(?:^|[;&|]|\$\()\s*(?:/usr/bin/|/bin/)?(?:sudo|curl|wget|ssh|osascript|dscl|sysadminctl|launchctl|security|pbcopy|pbpaste|tccutil|codesign)\b|\beval\b', text, re.M):
            errors.append('forbidden shell command')
    if path.endswith(('.pbxproj', '.plist', '.xcscheme')):
        if re.search(r'PBXShellScriptBuildPhase|XCRemoteSwiftPackageReference|SystemCapabilities|com\.apple\.security\.|NS(?:Camera|Microphone|AppleEvents|LocalNetwork|ScreenCapture).*UsageDescription|CODE_SIGNING_ALLOWED = YES', text):
            errors.append('undeclared config capability')
    return errors


def check(output, source_only=False):
    scope = json.loads(SCOPE.read_text())
    files = inventory()
    records = []
    for name in files:
        p = ROOT / name
        errors = scan_text(name, p.read_text(), scope)
        if errors:
            raise ValueError(name + ': ' + ', '.join(errors))
        records.append({'path': name, 'sha256': digest(p)})
    # The scanner's own checks run as pure in-memory negative source/config
    # strings, never as forbidden operations or password-shaped sentinels.
    import importlib.util
    spec = importlib.util.spec_from_file_location('scanner_tests', ROOT / 'Tests/SafetyBoundary/scanner_tests.py')
    tests = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(tests)
    tested = tests.check_scanner(scan_text, scope)
    result = {'schemaVersion': 1, 'status': 'pass', 'sourceInventory': records, 'dependencies': scope['dependencies'],
              'swiftImportAllowlist': scope['swiftImportAllowlist'], 'scannerNegativeChecks': tested,
              'checkedFamilies': scope['forbiddenFamilies'], 'limits': scope['limits']}
    if not source_only:
        adapters = json.loads((output / 'native/adapter-negative-runs.json').read_text())
        assert adapters['status'] == 'pass' and adapters['executedForbidden'] == 0
        assert {p['path'] for p in adapters['paths']} == set(scope['negativePaths'])
        for p in adapters['paths']:
            assert p['executedForbidden'] == 0 and set(p['operations']) == set(scope['adapterOperations'])
            assert p['attemptedForbidden'] == {f: 1 for f in scope['forbiddenFamilies']}
        compiled_inventory = ['otool.log', 'nm.log', 'probe-otool.log', 'probe-nm.log', 'proof-otool.log', 'proof-nm.log']
        products = json.loads((output / 'compiled-products.json').read_text())
        assert {p['kind'] for p in products} == {'app', 'probe', 'proof'}
        for product in products:
            assert digest(Path(product['retainedCopy'])) == product['sha256'] == digest(Path(product['executedOrigin']))
        for log in compiled_inventory:
            text = (output / log).read_text()
            if re.search(r'SecItem|SecKeychain|CGEvent|AXIsProcessTrusted|NSPasteboard|ODSession|SMAppService|Network\.framework|Virtualization\.framework|Security\.framework', text):
                raise ValueError('forbidden compiled import/link capability: ' + log)
            if log.endswith('otool.log'):
                for line in text.splitlines()[1:]:
                    dependency = line.strip().split(' (', 1)[0]
                    framework = re.fullmatch(r'/System/Library/Frameworks/(\w+)\.framework/Versions/[^/]+/\1', dependency)
                    if dependency in scope['compiledSystemLibraryAllowlist']:
                        continue
                    if re.fullmatch(r'/usr/lib/swift/libswift[A-Za-z0-9_]+\.dylib', dependency):
                        continue
                    if framework and framework.group(1) in scope['compiledFrameworkAllowlist']:
                        continue
                    raise ValueError('undeclared compiled dependency: ' + dependency)
        index = json.loads((output / 'native/walkthrough-index.json').read_text())
        assert index['status'] == 'pass' and index['executedForbidden'] == 0
        images = {x['image']: x['imageSHA256'] for x in index['steps']}
        assert set(p.name for p in (output / 'native').glob('*.png')) == set(images)
        for name, sha in images.items():
            assert digest(output / 'native' / name) == sha
        # Bound output scan to explicit evidence + nested dependency receipts. Do
        # not read developer HOME, caches, arbitrary personal files or OS logs.
        output_records = []
        if not {p.name for p in output.iterdir()} <= set(scope['recordedOutputs'] + scope['scratchOnlyBuildTrees']):
            raise ValueError('undeclared output family')
        for path in sorted(output.rglob('*')):
            if path.is_symlink() or any(part in scope['scratchOnlyBuildTrees'] for part in path.relative_to(output).parts):
                continue
            if not path.is_file():
                continue
            relative = path.relative_to(output).as_posix()
            if relative in {'no-effects.log', 'no-effects.command.json'}:
                continue  # Active producer; hash-bound after process completion by driver.
            if path.suffix in {'.json', '.log', '.txt'}:
                text = path.read_text()
                if re.search(r'-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----|(?:password|passwd)\s*[=:]\s*[\"\x27][^\"\x27]+[\"\x27]', text, re.I):
                    raise ValueError('secret-bearing output pattern: ' + relative)
            output_records.append({'path': relative, 'sha256': digest(path)})
        retention = json.loads((output / 'protocol-retention-location.json').read_text())
        manifest_path = Path(retention['manifest'])
        assert digest(manifest_path) == retention['sha256']
        retained = json.loads(manifest_path.read_text())
        for r in retained['files']:
            path = Path(retained['retainedInvocation']) / r['path']
            assert digest(path) == r['sha256']
            if path.suffix in {'.json', '.txt'}:
                text = path.read_text()
                if re.search(r'-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----|(?:password|passwd)\s*[=:]\s*[\"\x27][^\"\x27]+[\"\x27]', text, re.I):
                    raise ValueError('secret-bearing proof output')
        foundation = Path(json.loads((output / 'foundation-evidence-location.json').read_text())['path'])
        foundation_records = []
        required_foundation = ['foundation-result.json', 'environment/environment.json', 'build.log', 'tests.log',
                              'executed-test-inventory.json', 'fixture-input-hashes.json', 'native/execution.log',
                              'native/native-probe.json', 'native/framebuffer.png', 'native/hosting.png', 'native/window.png']
        for name in required_foundation:
            path = foundation / name
            if not path.is_file() or path.is_symlink():
                raise ValueError('missing dependency evidence output')
            if path.suffix in {'.json', '.log'}:
                text = path.read_text()
                if re.search(r'-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----|(?:password|passwd)\s*[=:]\s*[\"\x27][^\"\x27]+[\"\x27]', text, re.I):
                    raise ValueError('secret-bearing foundation output')
            foundation_records.append({'path': str(path), 'sha256': digest(path)})
        result.update(adapterRuns=adapters, executedForbidden=0, recordedOutputs=output_records,
                      retainedProtocolManifest=retention, foundationOutputs=foundation_records,
                      compiledImportInventory=compiled_inventory, compiledProducts=products,
                      imageCheck='Only hash-bound own-view generated-frame images. Source review, not OCR or screen recording.')
    name = 'source-scan.json' if source_only else 'no-effects.json'
    with (output / name).open('x') as stream:
        json.dump(result, stream, indent=2, sort_keys=True)
        stream.write('\n')
    print(str(output / name))


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--output', required=True)
    parser.add_argument('--source-only', action='store_true')
    args = parser.parse_args()
    out = Path(args.output)
    if not out.is_absolute() or not out.is_dir() or out.is_symlink() or ROOT == out or ROOT in out.parents:
        raise ValueError('explicit existing external scratch root required')
    check(out, args.source_only)
