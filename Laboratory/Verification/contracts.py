#!/usr/bin/env python3
"""T001 only. Dependency-free pure SAFE contract checks in retained fresh scratch.

No root/M001 suite, VM adapter, host data, network, signing or consent operation.
Run source snapshot plus fail-closed/reject-all and allow-all mutation controls.
"""
import json
import hashlib
import os
from pathlib import Path
import re
import shutil
import sys
import tempfile

sys.dont_write_bytecode = True
from readiness import Blocked, TEMP, check, environment, run, sha

ROOT = Path(__file__).resolve().parents[1]
TESTS = [
    'testPositiveCanonicalSeamAndNativeNeverAuthorized',
    'testStrictDuplicateDecodedKeysAndMalformedBounds',
    'testExactFieldsVersionsAndTypesNeverDefault',
    'testPrerequisiteMissingDeniedRevokedUnknownAndDisconnectedDefault',
    'testEveryBindingAndRestoreChangeInvalidatesAllAffectedEvidence',
    'testExactCapacityBelowAtAboveAndOverflow',
    'testMeasuredCapacitySeparatesMinimumsConfiguredPeaksInventoryAndReserve',
    'testCompleteInventoryEveryRoleAllDisksAndGeneration',
    'testBaselinePathDigestTypesDuplicatesAndRegularFileClaims',
    'testEnrollmentWrongEqualNameRunEndpointChallengeGUIDAndKey',
    'testReplayRollbackDuplicateAndExplicitReplacementHistory',
    'testIndependentCloneCreationNotSiblingRestoreOrRename',
    'testConditionalSSHStrictKeysNoTOFUOrPersonalInheritance',
]
FORBIDDEN = [
    'Virtualization', 'Network', 'Security', 'AppKit', 'IOKit', 'Darwin',
    'Process', 'URLSession', 'NSXPCConnection', 'SMAppService', 'SecItem',
    'dlopen', 'dlsym', 'socket', 'connect', 'execve', 'system', 'posix_spawn',
]


def inventory(root, exclude=(), generated=False):
    result = {}
    for p in sorted(root.rglob('*')):
        if p.is_symlink():
            if not generated:
                raise Blocked('symlink in owned inputs: ' + str(p))
            target = os.readlink(p)
            assert root.resolve() in p.resolve().parents, 'generated symlink escapes scratch'
            result[str(p.relative_to(root))] = dict(kind='symlink', target=target,
                sha256=hashlib.sha256(target.encode()).hexdigest(), byteCount=len(target.encode()))
            continue
        if p.is_file() and str(p.relative_to(root)) not in exclude:
            result[str(p.relative_to(root))] = dict(sha256=sha(p), byteCount=p.stat().st_size)
    return result


def validate_schema(value, schema, registry, document):
    """Small local-only validator for exactly the committed schema vocabulary.

    Cross-field inventory/provenance/arithmetic rules are executed in Swift,
    not silently delegated to JSON Schema or a remote service.
    """
    if '$ref' in schema:
        name, _, fragment = schema['$ref'].partition('#')
        doc = name or document
        target = registry[doc]
        for key in fragment.split('/')[1:]:
            target = target[key]
        return validate_schema(value, target, registry, doc)
    if 'oneOf' in schema:
        count = 0
        for branch in schema['oneOf']:
            try:
                validate_schema(value, branch, registry, document)
                count += 1
            except (AssertionError, TypeError):
                pass
        assert count == 1, 'oneOf'
    types = {'object': dict, 'array': list, 'string': str, 'integer': int, 'boolean': bool, 'null': type(None)}
    if 'type' in schema:
        assert type(value) is types[schema['type']], 'type'
    if 'const' in schema:
        assert type(value) is type(schema['const']) and value == schema['const'], 'const'
    if 'enum' in schema:
        assert value in schema['enum'], 'enum'
    if isinstance(value, dict):
        assert set(schema.get('required', ())) <= set(value), 'required'
        if schema.get('additionalProperties') is False:
            assert set(value) <= set(schema['properties']), 'additionalProperties'
        for key, sub in schema.get('properties', {}).items():
            if key in value:
                validate_schema(value[key], sub, registry, document)
    if isinstance(value, list):
        assert len(value) >= schema.get('minItems', 0), 'minItems'
        assert len(value) <= schema.get('maxItems', 4096), 'maxItems'
        if schema.get('uniqueItems'):
            assert len({json.dumps(x, sort_keys=True) for x in value}) == len(value), 'uniqueItems'
        for x in value:
            validate_schema(x, schema.get('items', {}), registry, document)
    if isinstance(value, str):
        assert schema.get('minLength', 0) <= len(value) <= schema.get('maxLength', 4096), 'length'
        if 'pattern' in schema:
            assert re.fullmatch(schema['pattern'], value), 'pattern'
    if type(value) is int:
        assert schema.get('minimum', 0) <= value <= schema.get('maximum', 18446744073709551615), 'range'
    if 'if' in schema:
        try:
            validate_schema(value, schema['if'], registry, document)
        except AssertionError:
            branch = 'else'
        else:
            branch = 'then'
        validate_schema(value, schema.get(branch, {}), registry, document)


def main():
    if sys.version_info < (3, 9):
        raise SystemExit('blocked: Python >=3.9 required')
    if not TEMP.is_dir():
        raise SystemExit('blocked: approved OpenCode temporary root unavailable')
    scratch = Path(tempfile.mkdtemp(prefix='padded-m002-t001-', dir=TEMP))
    print('T001 retained evidence: ' + str(scratch), flush=True)
    receipt = dict(schemaVersion=1, status='blocked', evidenceClass='model', sourceRoot=str(ROOT),
                   scratch=str(scratch), commands=[], tests=TESTS, nativeAuthority=False,
                   limits=dict(jobs=2, commandTimeoutSeconds=180, retainedBytes=1_500_000_000),
                   scope='T001 exact copied Swift library/test/schema/verifier inputs and recorded local tool commands only',
                   limitations=['No native prerequisite or M002 acceptance established',
                                'Static denied-symbol/import inventory is not an OS-wide security proof',
                                'Trusted selected compiler subprocesses are not syscall traced',
                                'Scratch retention is not crash-durable laboratory retention',
                                'Baseline validator checks claims; does not enumerate real attachments or authenticate hashes'])
    try:
        inputs = [ROOT / 'Package.swift']
        for folder in ['Sources/LabContracts', 'Tests/LabContractsTests']:
            inputs.extend(p for p in (ROOT / folder).rglob('*') if p.is_file())
        inputs.extend(ROOT / 'Contracts' / name for name in ['request-v1.json', 'evaluation-v1.json', 'baseline-v1.json'])
        inputs.extend([ROOT / 'Verification/readiness.py', ROOT / 'Verification/contracts.py'])
        if not inputs or any(p.is_symlink() for p in inputs):
            raise Blocked('unsafe source input')
        source = scratch / 'source'; source.mkdir()
        for p in inputs:
            target = source / p.relative_to(ROOT)
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(p, target)
        receipt['sourceInventory'] = inventory(source)
        swift_sources = sorted((source / 'Sources/LabContracts').glob('*.swift'))
        assert swift_sources, 'no product sources'
        forbidden_hits = []
        for p in swift_sources:
            text = p.read_text()
            assert re.findall(r'^import (\w+)', text, re.M) == ['Foundation'], 'unexpected import'
            # Strip comments, not executable text. Scope is this explicit symbol
            # inventory, not a generalized proof about Foundation or compilers.
            code = re.sub(r'//[^\n]*', '', text)
            for symbol in FORBIDDEN:
                if re.search(r'\b' + symbol + r'\b', code):
                    forbidden_hits.append([str(p.relative_to(source)), symbol])
        assert not forbidden_hits, forbidden_hits
        receipt['forbiddenSAFEOperations'] = dict(
            declaredSwiftImports=['Foundation'], deniedSymbols=FORBIDDEN, hits=forbidden_hits,
            countInDeclaredSourceInventory=0,
            operationCommands='only recorded selected-tool queries, scratch compilation and pure tests; no native adapter')
        test_source = (source / 'Tests/LabContractsTests/ContractTests.swift').read_text()
        assert set(re.findall(r'func (test\w+)\(', test_source)) == set(TESTS), 'test inventory changed'
        assert len(TESTS) == 13
        manifest = (source / 'Package.swift').read_text()
        assert '.package(' not in manifest and 'plugins:' not in manifest and 'binaryTarget' not in manifest
        # Later tasks legitimately extend the shared manifest. Extract ONLY the
        # exact dependency-free owned declarations; do not copy sibling code or
        # build a native target during this regression Verify. Fail rather than
        # silently drop changes to the owned declarations/settings/dependencies.
        expressions = [
            r'\.library\(name:\s*"LabContracts",\s*targets:\s*\["LabContracts"\]\)',
            r'\.target\(name:\s*"LabContracts"\)',
            r'\.testTarget\(name:\s*"LabContractsTests",\s*dependencies:\s*\["LabContracts"\]\)',
        ]
        owned = []
        for expression in expressions:
            matches = re.findall(expression, manifest)
            assert len(matches) == 1, 'owned package declaration changed; no silent subset approximation'
            owned.append(matches[0])
        tools_version = re.search(r'^// swift-tools-version: ([0-9.]+)$', manifest, re.M)
        platform = re.search(r'platforms:\s*(\[\.macOS\(\.v[0-9]+\)\])', manifest)
        assert tools_version and platform, 'manifest tool/platform contract changed'
        subset_manifest = ('// swift-tools-version: ' + tools_version.group(1) + '\nimport PackageDescription\n'
                           'let package = Package(name: "PaddedLaboratory", platforms: ' + platform.group(1) + ',\n'
                           'products: [' + owned[0] + '], targets: [' + owned[1] + ', ' + owned[2] + '])\n')
        receipt['packageSubset'] = dict(declarations=owned, reason='T001 only, never builds sibling or native targets')
        ready_dir = scratch / 'readiness'; ready_dir.mkdir()
        ready = check('swift', ready_dir)
        receipt['readiness'] = ready
        # API refusal red controls are checked without invoking any compiler.
        invalid = scratch / 'invalid-scratch'; invalid.mkdir(); (invalid / 'occupied').write_text('occupied')
        for mode, path in [('native', invalid), ('swift', invalid), ('swift', source)]:
            try:
                check(mode, path)
            except Blocked:
                pass
            else:
                raise Blocked('readiness confinement control accepted')
        receipt['readinessRefusalControls'] = ['unsupported mode', 'nonempty scratch', 'repository-like nonfresh source']

        def execute_variant(name, forced_state=None):
            variant = scratch / name; variant.mkdir()
            package = variant / 'package'; package.mkdir()
            for entry in ['Package.swift', 'Sources', 'Tests']:
                src, dst = source / entry, package / entry
                shutil.copytree(src, dst) if src.is_dir() else shutil.copyfile(src, dst)
            (package / 'Package.swift').write_text(subset_manifest)
            if forced_state:
                p = package / 'Sources/LabContracts/LabContracts.swift'
                text = p.read_text()
                marker = 'public static func evaluate(_ request: Data) throws -> Data {'
                prefix = ('\n        let input = try JSON.parse(request).object("schemaVersion evidenceClass binding prerequisites capacity baseline")\n'
                          '        return Data(JSON.object(["schemaVersion": .uint(1), "state": .string("' + forced_state + '"), '
                          '"reasons": .array(' + ('[]' if forced_state == 'modelAllowed' else '[.string("control.rejectAll")]') + '), '
                          '"binding": input["binding"]!]).canonical.utf8)\n')
                assert text.count(marker) == 1
                p.write_text(text.replace(marker, marker + prefix))
            env = environment(variant); env['SDKROOT'] = ready['sdk']
            artifacts = variant / 'fixtures'; artifacts.mkdir()
            env['LAB_CONTRACT_ARTIFACTS'] = str(artifacts)
            command = [ready['swift'], 'test', '-v', '--package-path', str(package), '--build-system', 'native',
                       '--scratch-path', str(variant / 'build'), '--cache-path', str(variant / 'cache'),
                       '--config-path', str(variant / 'config'), '--security-path', str(variant / 'security'),
                       '--disable-sandbox', '--disable-automatic-resolution', '--jobs', '2', '--filter', 'LabContractsTests']
            record = run(command, variant, env, variant / 'tests.log', 180)
            record['variant'] = name
            record['output'] = name + '/tests.log'
            receipt['commands'].append(record)
            log = (variant / 'tests.log').read_text(errors='replace')
            assert not record['timedOut'] and not record['remainingProcessGroup'], 'owned process timeout or leftover group'
            # Even red controls must compile and execute real XCTest cases.
            assert "Test Suite 'ContractTests'" in log, 'tests did not execute; see retained compiler output'
            if forced_state:
                assert record['exitStatus'] != 0 and ' failed ' in log, 'mutation control unexpectedly passed'
                assert 'testPositiveCanonicalSeamAndNativeNeverAuthorized' in log, 'positive control absent'
            else:
                assert record['exitStatus'] == 0, 'Swift tests failed'
                assert 'skipped' not in log.lower(), 'skipped tests'
                for test in TESTS:
                    assert re.search(r"Test Case '-\[LabContractsTests\.ContractTests " + test + r"\]' passed \(", log), 'missing executed ' + test
                assert re.search(r'Executed 13 tests, with 0 failures', log), 'wrong test total'
            receipt.setdefault('variantSourceInventories', {})[name] = inventory(package)
            return artifacts

        artifacts = execute_variant('current')
        registry = {p.name: json.loads(p.read_text()) for p in (source / 'Contracts').glob('*.json')}
        for name, schema_name in [('request-model.json', 'request-v1.json'), ('baseline-model.json', 'baseline-v1.json'),
                                  ('evaluation-model.json', 'evaluation-v1.json'), ('evaluation-native-unverified.json', 'evaluation-v1.json')]:
            value = json.loads((artifacts / name).read_text())
            validate_schema(value, registry[schema_name], registry, schema_name)
            if schema_name == 'evaluation-v1.json':
                assert value['state'] not in ('pass', 'nativeAllowed')
            bad = dict(value, unapprovedField=True)
            try:
                validate_schema(bad, registry[schema_name], registry, schema_name)
            except AssertionError:
                pass
            else:
                raise Blocked('schema unknown-field red control failed')
        execute_variant('reject-all-control', 'blocked')
        execute_variant('allow-all-control', 'modelAllowed')
        # Verbose compiler logs identify the actual frontend/linker chain.
        # Hash only explicitly invoked local tool files from that output;
        # never execute paths recovered from text or follow a remote reference.
        tool_paths = set()
        logs = [scratch / 'readiness/compile.log'] + [scratch / r['output'] for r in receipt['commands']]
        toolchain = Path(ready['swift']).parent.resolve()
        for log in logs:
            for match in re.finditer(r'(?:^|[\s\"])(/Applications/[^\s\"]+/usr/bin/[A-Za-z0-9_.-]+)', log.read_text(errors='replace')):
                path = Path(match.group(1))
                if path.is_file() and path.parent.resolve() == toolchain:
                    tool_paths.add(path)
        receipt['observedBuildToolHashes'] = {str(p): sha(p) for p in sorted(tool_paths)}
        receipt['redControls'] = ['reject-all implementation fails positive controls', 'allow-all implementation fails refusal/native controls', 'unknown schema fields refused']
        receipt['status'] = 'pass'
    except (AssertionError, OSError, ValueError, Blocked) as error:
        receipt['error'] = str(error) or type(error).__name__
    finally:
        # Include exact generated sources, binaries, module/cache files, tests,
        # fixtures and command output, not just a narrative of results.
        files = inventory(scratch, exclude=('result.json', 'output-inventory.json'), generated=True)
        total = sum(v['byteCount'] for v in files.values())
        receipt['retainedBytes'] = total
        if total > receipt['limits']['retainedBytes']:
            receipt['status'] = 'blocked'; receipt['error'] = 'retained scratch size bound exceeded'
        (scratch / 'output-inventory.json').write_text(json.dumps(files, indent=2, sort_keys=True) + '\n')
        receipt['outputInventorySHA256'] = sha(scratch / 'output-inventory.json')
        receipt['remainingOwnedProcesses'] = any(r['remainingProcessGroup'] for r in receipt['commands'])
        (scratch / 'result.json').write_text(json.dumps(receipt, indent=2, sort_keys=True) + '\n')
    print('T001 ' + receipt['status'] + '; model/static contracts only; native prerequisites unverified; ' + str(scratch / 'result.json'))
    if receipt['status'] != 'pass':
        print('blocked: ' + receipt.get('error', 'unknown failure'), file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
