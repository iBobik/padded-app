#!/usr/bin/env python3
"""T002 SAFE only: fresh isolated compilation, real synthetic file transactions,
strict evidence tests, red mutations, and one shared-manifest T001 regression.
No root/M001/project Verify, VM adapter, network, signing or personal inputs.
All source/tools/builds/output/red/interrupted closures survive under TEMP.
"""
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import sys
import tempfile

sys.dont_write_bytecode = True
from readiness import Blocked, TEMP, check, environment, run, sha
from contracts import inventory, validate_schema

ROOT = Path(__file__).resolve().parents[1]
TESTS = [
    'testStrictEnvelopePreMutation',
    'testCaptureFullRestoreRepeatAndRenewal',
    'testEveryComponentMissingMismatchAndExtraDisk',
    'testSiblingCollisionAndImmutablePin',
    'testRollbackReplayAndRenewal',
    'testAllBoundariesCaptureRestoreRecoveryAndDiscovery',
    'testRetentionRedactionFailurePreservesState',
    'testRetainedRedInterruptedAndNoOverwrite',
    'testSameCloneRealContentionAndLockRelease',
    'testTwoConcurrentIndependentClones',
    'testEvidencePositiveModelAndNativeNeverAuthority',
    'testEveryMandatoryCaseDuplicateAndConnectivityBranches',
    'testEvidenceStrictParserBoundsTypesFields',
    'testPathsSymlinksHardlinksAliasesAndRace',
    'testEvidenceHashLengthClosureAndReferences',
    'testSentinelLeakageReportsDiagnostics',
    'testIncompleteRedAndForgedEvidence',
    'testRecoveryRejectsWrongRequestAndJournalGap',
]
DENIED = ['Virtualization', 'Network', 'Security', 'AppKit', 'IOKit', 'Process',
          'URLSession', 'NSXPCConnection', 'SMAppService', 'SecItem', 'dlopen',
          'dlsym', 'socket', 'connect', 'execve', 'system', 'posix_spawn']


def main():
    if sys.version_info < (3, 9) or not TEMP.is_dir():
        raise SystemExit('blocked: Python >=3.9 and approved OpenCode temp required')
    scratch = Path(tempfile.mkdtemp(prefix='padded-m002-t002-', dir=TEMP))
    print('T002 retained evidence: ' + str(scratch), flush=True)
    result = dict(schemaVersion=1, status='blocked', evidenceClass='model',
                  nativeAuthority=False, sourceRoot=str(ROOT), scratch=str(scratch),
                  commands=[], tests=TESTS, limits=dict(jobs=2, commandTimeoutSeconds=180, retainedBytes=2_000_000_000),
                  scope='Exact copied SAFE package/source/test/schema/tool/output inventory, synthetic temporary files only',
                  limitations=['No native acceptance, producer authentication, VM or guest effects',
                               'Scratch evidence retention is not a persistent lab store or backup',
                               'Advisory locks and descriptor race checks are not a malicious same-UID sandbox',
                               'No syscall tracing or OS-wide absence/security assertion'])
    try:
        source = scratch / 'source'; source.mkdir()
        inputs = [ROOT / 'Package.swift']
        for folder in ['Sources/LabContracts', 'Sources/LabTransactions', 'Tests/LabContractsTests', 'Tests/LabTransactionsTests', 'Contracts']:
            inputs.extend(p for p in (ROOT / folder).rglob('*') if p.is_file())
        inputs.extend(ROOT / 'Verification' / name for name in ['readiness.py', 'contracts.py', 'transactions.py'])
        for p in inputs:
            if p.is_symlink():
                raise Blocked('symlink in source inputs')
            target = source / p.relative_to(ROOT)
            target.parent.mkdir(parents=True, exist_ok=True); shutil.copyfile(p, target)
        result['sourceInventory'] = inventory(source)
        manifest = (source / 'Package.swift').read_text()
        assert '.package(' not in manifest and 'plugins:' not in manifest and 'binaryTarget' not in manifest
        # Future siblings cannot silently extend this SAFE build graph.
        assert set(re.findall(r'\.target\(name: "(\w+)"', manifest)) == {'LabContracts', 'LabTransactions'}
        assert set(re.findall(r'func (test\w+)\(', (source / 'Tests/LabTransactionsTests/TransactionTests.swift').read_text())) == set(TESTS)
        hits = []
        for p in sorted((source / 'Sources/LabTransactions').glob('*.swift')):
            text = p.read_text()
            assert set(re.findall(r'^import (\w+)', text, re.M)) <= {'Foundation', 'LabContracts', 'Darwin', 'CryptoKit'}
            code = re.sub(r'//[^\n]*', '', text)
            for symbol in DENIED:
                if re.search(r'\b' + symbol + r'\b', code):
                    hits.append([str(p.relative_to(source)), symbol])
        assert not hits, hits
        result['forbiddenSAFEOperations'] = dict(deniedSymbols=DENIED, hits=hits,
            countInDeclaredSourceInventory=0,
            allowedFilesystemOperations='Explicit approved-root descriptor-relative regular-file I/O, flock, fsync and pointer rename only',
            limitations='Declared symbol/import and command inventory only; trusted installed compilers are not syscall traced')
        ready_path = scratch / 'readiness'; ready_path.mkdir()
        ready = check('swift', ready_path); result['readiness'] = ready

        def variant(name, forced=None):
            home = scratch / name; home.mkdir()
            package = home / 'package'; package.mkdir()
            for entry in ['Package.swift', 'Sources', 'Tests']:
                src, dst = source / entry, package / entry
                shutil.copytree(src, dst) if src.is_dir() else shutil.copyfile(src, dst)
            if forced:
                path = package / 'Sources/LabTransactions/LabTransactions.swift'
                text = path.read_text()
                marker = 'public static func validateEvidence(_ envelope: Data, root: URL) throws -> Data {'
                assert text.count(marker) == 1
                body = ('\n        let mutationInput = try Value.parse(envelope).object(Evidence.keys)\n'
                        '        return Value.object(["schemaVersion": .number(1), "state": .string("' + forced + '"), '
                        '"reasons": ' + ('strings([])' if forced == 'modelAllowed' else 'strings(["control.rejectAll"])') + ', "binding": mutationInput["binding"]!]).data\n')
                path.write_text(text.replace(marker, marker + body))
            env = environment(home); env['SDKROOT'] = ready['sdk']
            artifacts = home / 'artifacts'; artifacts.mkdir()
            env['LAB_TRANSACTION_ARTIFACTS'] = str(artifacts)
            command = [ready['swift'], 'test', '-v', '--package-path', str(package), '--build-system', 'native',
                       '--scratch-path', str(home / 'build'), '--cache-path', str(home / 'cache'),
                       '--config-path', str(home / 'config'), '--security-path', str(home / 'security'),
                       '--disable-sandbox', '--disable-automatic-resolution', '--jobs', '2', '--filter',
                       'LabTransactionsTests.TransactionTests' + ('.testEvidencePositiveModelAndNativeNeverAuthority' if forced else '')]
            record = run(command, home, env, home / 'tests.log', 180)
            record.update(variant=name, output=str((home / 'tests.log').relative_to(scratch)))
            result['commands'].append(record)
            text = (home / 'tests.log').read_text(errors='replace')
            # SwiftPM emits this one stderr warning while XCTest stdout is
            # buffered; it can bisect "Test Case". Preserve raw bytes/hashes,
            # removing ONLY the known warning for exact per-test recognition.
            text = re.sub(r"warning: '--build-system native' has been deprecated[^\n]*\n", '', text)
            assert not record['timedOut'] and not record['remainingProcessGroup'], 'owned process timeout/leftover'
            assert "Test Suite 'TransactionTests'" in text, 'tests did not execute; retained compiler log'
            if forced:
                assert record['exitStatus'] != 0 and ' failed ' in text, 'mutation did not fail executed positive/refusal checks'
            else:
                assert record['exitStatus'] == 0, 'Swift tests failed; retained tests.log'
                assert 'skipped' not in text.lower(), 'skipped tests'
                assert re.search(r'Executed 18 tests, with 0 failures', text), 'test count mismatch'
                for test in TESTS:
                    assert re.search(r"Test Case '-\[LabTransactionsTests\.TransactionTests " + test + r"\]' passed \(", text), 'missing executed ' + test
            result.setdefault('variantSourceInventories', {})[name] = inventory(package)
            return artifacts

        artifacts = variant('current')
        registry = {p.name: json.loads(p.read_text()) for p in (source / 'Contracts').glob('*.json')}
        case_data = registry['required-cases-v1.json']
        swift_text = (source / 'Sources/LabTransactions/Evidence.swift').read_text()
        base = re.search(r'static let base = "([^"]+)"', swift_text).group(1).split()
        network = re.findall(r'"(\w+)"', re.search(r'static let network = (\[[^\n]+\])', swift_text).group(1))
        assert base == case_data['base'] and network == case_data['enabledConnectivity']
        assert len(base) == 34 and len(network) == 6 and len(set(base + network)) == 40
        receipts = sorted(artifacts.rglob('receipt-*.json'))
        assert receipts and any(p.name == 'receipt-failed.json' for p in receipts)
        for boundary in ['started', 'retentionPrepared', 'retained', 'staged', 'validated', 'published']:
            assert any(p.name == 'receipt-' + boundary + '.json' for p in receipts), 'interruption evidence missing'
        assert any(p.name == 'receipt-completed.json' for p in receipts)
        for path in receipts:
            value = json.loads(path.read_text())
            validate_schema(value, registry['evidence-v1.json'], registry, 'evidence-v1.json')
            assert value['evidenceClass'] == 'model'
            assert value['status'] != 'pass', 'producer pretended unobserved native cases passed'
        result['retainedTransactionReceipts'] = {str(p.relative_to(scratch)): sha(p) for p in receipts}
        result['schemaControls'] = dict(requiredBaseCases=base, enabledConnectivityCases=network,
            validatedGeneratedReceipts=len(receipts), allProducerClassesModel=True)
        # Sentinels occur only in generated caller inputs, never result payloads
        # or compiler/test diagnostics. No actual credentials are used.
        sentinels = []
        for p in artifacts.rglob('inbox/**/*.json'):
            value = json.loads(p.read_text())
            if 'SENTINEL-' in value.get('note', ''):
                sentinels.append(value['note'].encode())
        assert sentinels, 'leakage controls absent'
        for p in artifacts.rglob('*'):
            if p.is_file() and '/results/' in str(p):
                data = p.read_bytes()
                assert not any(s in data for s in sentinels), 'sentinel in emitted closure'
        assert not any(s in (scratch / 'current/tests.log').read_bytes() for s in sentinels)
        result['sentinelLeakage'] = dict(generatedNonsecretControls=len(sentinels), emittedResultsAndDiagnosticsLeaks=0,
                                       sentinelHashes=[hashlib.sha256(s).hexdigest() for s in sentinels])
        variant('reject-all-control', 'blocked')
        variant('allow-all-control', 'modelAllowed')
        # Run the predecessor exactly once against THIS copied shared manifest;
        # its own wrapper extracts and checks only the T001-owned declarations.
        reg = scratch / 'regression'; reg.mkdir()
        env = environment(reg)
        command = [sys.executable, '-B', str(source / 'Verification/contracts.py')]
        record = run(command, reg, env, reg / 'contracts.log', 600)
        record.update(output='regression/contracts.log', variant='T001-regression')
        result['commands'].append(record)
        assert record['exitStatus'] == 0 and not record['timedOut'] and not record['remainingProcessGroup'], 'T001 regression failed'
        text = (reg / 'contracts.log').read_text()
        match = re.search(r'T001 retained evidence: (.+)', text)
        assert match, 'missing predecessor closure'
        predecessor = Path(match.group(1))
        assert TEMP in predecessor.parents and predecessor.is_dir()
        proof = json.loads((predecessor / 'result.json').read_text())
        assert proof['status'] == 'pass' and not proof['remainingOwnedProcesses']
        result['T001Regression'] = dict(path=str(predecessor / 'result.json'), sha256=sha(predecessor / 'result.json'),
                                       outputInventorySHA256=sha(predecessor / 'output-inventory.json'),
                                       retainedOutsideRetiringSource=True)
        toolchain = Path(ready['swift']).parent.resolve()
        observed = set()
        for log in [scratch / 'readiness/compile.log'] + [scratch / r['output'] for r in result['commands']]:
            for m in re.finditer(r'(?:^|[\s\"])(/Applications/[^\s\"]+/usr/bin/[A-Za-z0-9_.-]+)', log.read_text(errors='replace')):
                p = Path(m.group(1))
                if p.is_file() and p.parent.resolve() == toolchain:
                    observed.add(p)
        result['observedBuildToolHashes'] = {str(p): sha(p) for p in sorted(observed)}
        result['redControls'] = ['reject-all validator fails positive checks', 'allow-all validator fails native/refusal checks',
                                 'real missing/mismatched closure failures retained', 'all six journal interruption closures retained']
        result['status'] = 'pass'
    except (AssertionError, OSError, ValueError, Blocked) as error:
        result['error'] = str(error) or type(error).__name__
    finally:
        try:
            files = inventory(scratch, exclude=('result.json', 'output-inventory.json'), generated=True)
            result['retainedBytes'] = sum(v['byteCount'] for v in files.values())
            if result['retainedBytes'] > result['limits']['retainedBytes']:
                result.update(status='blocked', error='retained byte bound exceeded')
            output = scratch / 'output-inventory.json'
            output.write_text(json.dumps(files, indent=2, sort_keys=True) + '\n')
            result['outputInventorySHA256'] = sha(output)
        except (AssertionError, OSError) as error:
            result.update(status='blocked', inventoryError=str(error))
        result['remainingOwnedProcesses'] = any(r['remainingProcessGroup'] for r in result['commands'])
        (scratch / 'result.json').write_text(json.dumps(result, indent=2, sort_keys=True) + '\n')
    print('T002 ' + result['status'] + '; SAFE model only; ' + str(scratch / 'result.json'), flush=True)
    if result['status'] != 'pass':
        print('blocked: ' + result.get('error', result.get('inventoryError', 'unknown')), file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
