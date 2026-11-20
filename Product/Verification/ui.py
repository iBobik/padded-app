"""SC5 verifier. Trusted parent Finder observation precedes all tool/UI work."""
import datetime
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import re
import secrets
import shutil
import stat
import subprocess
import sys

from readiness import Runner, scratch, check
import scope

PRODUCT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('product_build', PRODUCT/'Scripts/build.py')
build = importlib.util.module_from_spec(spec); spec.loader.exec_module(build)
TASK_PATH = Path('.project/tasks/T005-product-ui-and-authority.md')
SHA256 = re.compile(r'[0-9a-f]{64}')
SESSION_ID = re.compile(r'ses_[A-Za-z0-9]{1,92}')
FINDER_CASES = [
    'overview-empty', 'create-edit-select-target', 'invalid-host-port-profile',
    'equal-label-distinct-targets', 'pending-double-connect-cancel',
    'demo-session-pattern', 'demo-error-back', 'focused-input-disengage',
    'local-fullscreen-exit-reconnect', 'unavailable-system-and-existing-server', 'relaunch-empty',
]
VIEW_CASES = ['overview-empty-visible', 'editor-validation-equal-label-selection',
              'pending-double-connect-cancel', 'shared-owned-bgra-renderer',
              'own-responder-focus-editor-disengage', 'actual-fullscreen-exit-and-injected-failure',
               'fresh-generation-same-window', 'real-secure-descendant-before-write-denial',
              'worker-revoked-shared-renderer-backing',
              'error-back-existing-server-unavailable', 'stalled-transport-local-exit-disconnect']
CORE_CASES = {
    'testAggregateBuilderAdmissionBeforeConstruction',
    'testNativeRepresentationLayoutsAndSmallDataLifetime',
    'testRendererSharingAndMeasuredPlatformOverhead',
    'testGlobalDecodePublicationAcrossControllers',
    'testTwoActualSurfaceResourcesHoldAdmission',
    'testWorkerRevokedEpochCannotBeReenabled',
    'testOwnedTextAndExplicitFrameCloneLifetime',
    'testHandshakeDeadlineIsActiveAndBounded',
    'testPayloadStorageAdmissionAndAliasLifetime',
    'testPayloadMaximumFrameCodecOverlap',
    'testPayloadPartitionSaturationAndCleanup',
    'testPayloadSpanStrictnessAndSourceIndependence',
    'testPayloadExactEnvelopeAdmission',
    'testPayloadExhaustionCannotPreventRetirement',
    'testTargetValidationNoStarts', 'testEqualLabelsDistinctIdentityAndRevision',
    'testStrictWireNegatives', 'testV2ExactShapesAndFreshChallenge', 'testOwnedBufferAfterProducerMutation',
    'testDuplicateConnectSingleWorker', 'testPeerConnectedWithoutSurfaceHasNoPixelsOrInput',
    'testMatchingReferencesCannotForgeSurface', 'testCancelEditSwitchCloseReconnectLateEvents',
    'testLeaseRecheckAfterSuspensionAndEpochRollback', 'testDemoSurfaceFrameRevocationAndOriginRelease',
    'testDemoProofCannotCrossComposition', 'testActualWorkerCancellation',
    'testErrorThenReconnectRenewsInputLease',
    'testCredentialPrincipalPasswordValidationAndLateRecheck',
    'testCredentialEntryCancellationNoncooperative',
    'testControllerDestructionKeepsBoundedRetirement',
    'testGloballyBoundedInputQueue',
    'testCredentialBorrowerAdmissionIsGlobal',
    # Exact changed-contract cases; passing this inventory alone does not close
    # the independently required aggregate allocation/control evidence.
    'testSimultaneousPartitionedOwnershipBudget', 'testBoundedStalledRetirement',
    'testCredentialEntryActiveTimeout', 'testSurfaceRevocationDuringFrameAndInputSuspension',
}

class ObservationError(ValueError):
    pass

def observation_require(condition, code):
    if not condition:
        raise ObservationError('Finder observation: '+code)

def observation_object(value, keys):
    observation_require(type(value) is dict and set(value) == set(keys), 'object-keys')
    return value

def observation_json(data):
    def pairs(items):
        result = {}
        for key, value in items:
            observation_require(key not in result, 'duplicate-key')
            result[key] = value
        return result
    def constant(_):
        raise ObservationError('Finder observation: nonfinite-number')
    observation_require(len(data) <= 4_000_000, 'record-budget')
    try:
        return json.loads(data.decode('utf-8'), object_pairs_hook=pairs, parse_constant=constant)
    except (UnicodeError, ValueError, RecursionError) as e:
        if isinstance(e, ObservationError):
            raise
        raise ObservationError('Finder observation: malformed-json') from None

def observation_time(value):
    observation_require(type(value) is str and re.fullmatch(r'\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z', value), 'timestamp-format')
    try:
        return datetime.datetime.strptime(value, '%Y-%m-%dT%H:%M:%SZ').replace(tzinfo=datetime.timezone.utc)
    except ValueError:
        raise ObservationError('Finder observation: timestamp-value') from None

def observation_uuid(value):
    import uuid
    observation_require(type(value) is str, 'observation-id')
    try:
        observation_require(str(uuid.UUID(value)) == value, 'observation-id')
    except ValueError:
        raise ObservationError('Finder observation: observation-id') from None

def observation_inventory(value):
    observation_require(type(value) is list and 0 < len(value) <= 4096, 'inventory-count')
    paths, total = [], 0
    for entry in value:
        observation_object(entry, ['path', 'sha256', 'byteCount'])
        p, digest, size = entry['path'], entry['sha256'], entry['byteCount']
        observation_require(type(p) is str and len(p) <= 512 and re.fullmatch(r'[A-Za-z0-9_.\-/]+', p)
                            and all(v not in ('', '.', '..') for v in p.split('/')), 'inventory-path')
        observation_require(type(digest) is str and SHA256.fullmatch(digest), 'inventory-digest')
        observation_require(type(size) is int and 0 <= size <= 128_000_000, 'inventory-size')
        paths.append(p); total += size
    observation_require(paths == sorted(set(paths)) and total <= 512_000_000, 'inventory-order-or-budget')
    return value

def observation_regular_bytes(path, limit, trusted=False):
    path = Path(path)
    observation_require(path.is_absolute(), 'absolute-input-path')
    try:
        for parent in [path, *path.parents]:
            observation_require(not parent.is_symlink(), 'symlink')
        before = path.lstat()
        observation_require(stat.S_ISREG(before.st_mode) and before.st_nlink == 1, 'regular-file')
        if trusted:
            observation_require(before.st_uid == os.getuid() and before.st_mode & 0o022 == 0, 'untrusted-file-owner-or-mode')
        observation_require(before.st_size <= limit, 'file-budget')
        fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
        with os.fdopen(fd, 'rb') as stream:
            actual = os.fstat(stream.fileno())
            observation_require((before.st_dev, before.st_ino, before.st_size, before.st_mtime_ns) ==
                                (actual.st_dev, actual.st_ino, actual.st_size, actual.st_mtime_ns), 'file-changed')
            data = stream.read(limit+1); after = os.fstat(stream.fileno())
            observation_require(len(data) <= limit and (actual.st_size, actual.st_mtime_ns) ==
                                (after.st_size, after.st_mtime_ns), 'file-changed')
            return data
    except OSError:
        raise ObservationError('Finder observation: missing-or-unreadable-input') from None

def observation_tree_inventory(root):
    root = Path(root)
    observation_require(root.is_absolute() and root.is_dir(), 'inventory-root')
    for parent in [root, *root.parents]:
        observation_require(not parent.is_symlink(), 'symlink')
    result, count = [], 0
    def unreadable(_):
        raise ObservationError('Finder observation: unreadable-inventory')
    for directory, directories, files in os.walk(root, followlinks=False, onerror=unreadable):
        count += 1
        observation_require(count + len(directories) <= 8192, 'inventory-directory-count')
        for name in directories:
            observation_require(not (Path(directory)/name).is_symlink(), 'symlink')
        for name in files:
            p = Path(directory)/name; data = observation_regular_bytes(p, 128_000_000)
            result.append(dict(path=p.relative_to(root).as_posix(), sha256=hashlib.sha256(data).hexdigest(), byteCount=len(data)))
            observation_require(len(result) <= 4096, 'inventory-count')
    return observation_inventory(sorted(result, key=lambda e: e['path']))

def observation_ui_inventory():
    # Whole actual owned UI closure, including verifiers/tests/docs. A graph or
    # import/link change must pass scope.py as well as renew this exact inventory.
    result = []
    for base in build.UI_TREES:
        result += [dict(v, path=base+'/'+v['path']) for v in observation_tree_inventory(PRODUCT/base)]
    for name in build.UI_FILES:
        data = observation_regular_bytes(PRODUCT/name, 128_000_000)
        result.append(dict(path=name, byteCount=len(data), sha256=hashlib.sha256(data).hexdigest()))
    return observation_inventory(sorted(result, key=lambda e: e['path']))

def observation_pin(log_text):
    observation_require(log_text.count('\n## Log\n') == 1, 'parent-log-section')
    lines = log_text.split('\n## Log\n', 1)[1].splitlines()
    candidates = [line for line in lines if re.match(r'^- \d{4}-\d{2}-\d{2} — Orchestrator Finder observation SHA256', line)]
    observation_require(bool(candidates), 'missing-parent-pin')
    match = re.fullmatch(r'- (\d{4}-\d{2}-\d{2}) — Orchestrator Finder observation SHA256: ([0-9a-f]{64}) — observationID: ([0-9a-f-]{36}) — parentSessionID: (ses_[A-Za-z0-9]{1,92})', candidates[-1])
    observation_require(match is not None, 'malformed-parent-pin')
    date, digest, identifier, session = match.groups()
    observation_uuid(identifier); observation_time(date+'T00:00:00Z')
    return dict(date=date, sha256=digest, observationID=identifier, parentSessionID=session)

def validate_observation(data, parent_log, source_inventory, artifact_inventory, now=None):
    pin = observation_pin(parent_log)
    observation_require(hashlib.sha256(data).hexdigest() == pin['sha256'], 'unpinned-record')
    record = observation_object(observation_json(data), ['schemaVersion', 'taskID', 'bundleID', 'bundlePath',
        'sourceInventory', 'artifactInventory', 'standardUser', 'events', 'walkthrough', 'parentProvenance'])
    observation_require(type(record['schemaVersion']) is int and record['schemaVersion'] == 1, 'schema-version')
    observation_require(record['taskID'] == 'T005' and record['bundleID'] == 'io.padded.product'
                        and record['bundlePath'] == str(build.CANONICAL), 'task-or-bundle-identity')
    observation_require(observation_inventory(record['sourceInventory']) == observation_inventory(source_inventory), 'stale-source-inventory')
    observation_require(observation_inventory(record['artifactInventory']) == observation_inventory(artifact_inventory), 'stale-artifact-inventory')
    observation_require('Contents/MacOS/Padded' in [e['path'] for e in artifact_inventory]
                        and 'Contents/Info.plist' in [e['path'] for e in artifact_inventory], 'missing-application-artifact')
    user = observation_object(record['standardUser'], ['uid', 'alias', 'accountType'])
    observation_require(type(user['uid']) is int and 1 <= user['uid'] <= 4294967295
                        and user['accountType'] == 'standard' and type(user['alias']) is str
                        and re.fullmatch(r'[A-Za-z0-9_-]{1,64}', user['alias']), 'nonstandard-identity')
    provenance = observation_object(record['parentProvenance'], ['role', 'sessionID', 'observationID', 'observedAt', 'collectionMethod'])
    observation_require(provenance['role'] == 'orchestrator' and type(provenance['sessionID']) is str
                        and SESSION_ID.fullmatch(provenance['sessionID'])
                        and provenance['collectionMethod'] == 'independent-standard-user-Finder-observation', 'unverified-parent-origin')
    observation_uuid(provenance['observationID'])
    observation_require(provenance['sessionID'] == pin['parentSessionID'] and provenance['observationID'] == pin['observationID'], 'parent-origin-mismatch')
    observed = observation_time(provenance['observedAt'])
    observation_require(provenance['observedAt'][:10] == pin['date'] and observed <= (now or datetime.datetime.now(datetime.timezone.utc)), 'stale-or-future-pin-time')
    events = record['events']
    observation_require(type(events) is list and len(events) == 3, 'incomplete-events')
    times = []
    for event, kind, method, outcome in zip(events, ['launch', 'quit', 'relaunch'], ['Finder', 'application-menu', 'Finder'], ['opened', 'terminated', 'opened']):
        observation_object(event, ['kind', 'timestamp', 'method', 'outcome'])
        observation_require(event['kind'] == kind and event['method'] == method and event['outcome'] == outcome, 'refused-or-nonordinary-event')
        times.append(observation_time(event['timestamp']))
    launch, quit_time, relaunch = times
    observation_require(launch < quit_time < relaunch <= observed, 'event-order')
    cases = record['walkthrough']
    observation_require(type(cases) is list and len(cases) == len(FINDER_CASES), 'incomplete-walkthrough')
    for case, identifier in zip(cases, FINDER_CASES):
        observation_object(case, ['id', 'outcome', 'timestamp'])
        observation_require(case['id'] == identifier and case['outcome'] == 'observed', 'unobserved-walkthrough')
        timestamp = observation_time(case['timestamp'])
        observation_require((launch <= timestamp <= quit_time or relaunch <= timestamp <= observed)
                            and (identifier != 'relaunch-empty' or timestamp >= relaunch), 'walkthrough-time')
    return dict(schemaVersion=1, observationID=pin['observationID'], sha256=pin['sha256'],
                provenance='trusted-parent-record-and-main-worktree-Log-pin', walkthrough=[e['id'] for e in cases])

def finder_observation(repo=PRODUCT.parent):
    def git(*args):
        try:
            p = subprocess.run(['/usr/bin/git', '-C', str(repo), *args], stdin=subprocess.DEVNULL,
                               stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=10,
                               env={'PATH': '/usr/bin:/bin', 'GIT_CONFIG_NOSYSTEM': '1', 'GIT_CONFIG_GLOBAL': '/dev/null'})
            observation_require(p.returncode == 0 and len(p.stdout) <= 1_000_000, 'git-provenance-discovery')
            return p.stdout.decode('utf-8')
        except (OSError, ValueError, subprocess.TimeoutExpired):
            raise ObservationError('Finder observation: git-provenance-discovery') from None
    common = Path(git('rev-parse', '--path-format=absolute', '--git-common-dir').strip())
    worktrees = git('worktree', 'list', '--porcelain', '-z').split('\0')
    observation_require(worktrees[0].startswith('worktree '), 'parent-worktree-discovery')
    parent = Path(worktrees[0][len('worktree '):])
    observation_require(parent.is_absolute() and parent != Path(repo).resolve(), 'task-local-parent-origin')
    record_path = common/'gsd-path/observations/T005/finder-launch.json'
    data = observation_regular_bytes(record_path, 4_000_000, trusted=True)
    try:
        parent_log = observation_regular_bytes(parent/TASK_PATH, 2_000_000, trusted=True).decode('utf-8')
    except UnicodeError:
        raise ObservationError('Finder observation: parent-log-encoding') from None
    pin = observation_pin(parent_log)
    observation_require(hashlib.sha256(data).hexdigest() == pin['sha256'], 'unpinned-record')
    source_inventory = observation_ui_inventory()
    deployed_inventory = observation_tree_inventory(build.CANONICAL)
    validated = validate_observation(data, parent_log, source_inventory, deployed_inventory)
    marker = observation_json(observation_regular_bytes(build.CANONICAL/'.padded-build.json', 4_000_000))
    observation_require(type(marker) is dict and type(marker.get('schemaVersion')) is int and marker['schemaVersion'] == 1
                        and marker.get('sources') == build.sources()
                        and marker.get('artifacts') == [e for e in deployed_inventory if e['path'] != '.padded-build.json'],
                        'deployed-build-source-mismatch')
    validated['recordPath'] = str(record_path)
    return validated

def compile_view(runner, product, destination, cache):
    destination.mkdir()
    for module, dependency in [('ProductCore', None), ('ProductDemo', 'ProductCore')]:
        files = sorted((product/'Sources'/module).glob('*.swift'))
        args = ['/usr/bin/xcrun', 'swiftc', '-swift-version', '5', '-module-cache-path', cache,
                '-emit-library', '-static', '-emit-module', '-module-name', module,
                '-emit-module-path', destination/(module+'.swiftmodule'), '-o', destination/('lib'+module+'.a')]
        if dependency:
            args += ['-I', destination, '-L', destination, '-l'+dependency]
        runner.run(args + files)
    binary = destination/'OwnView'
    runner.run(['/usr/bin/xcrun', 'swiftc', '-swift-version', '5', '-D', 'PRODUCT_OWN_VIEW',
                '-module-cache-path', cache, '-I', destination, '-L', destination,
                '-lProductDemo', '-lProductCore', product/'App/SharedViews.swift', product/'Tests/OwnView/main.swift', '-o', binary])
    return binary

def copy_ui(product, destination):
    for tree in build.UI_TREES:
        shutil.copytree(product/tree, destination/tree)
    for name in build.UI_FILES:
        shutil.copy2(product/name, destination/name)

def view_controls(runner):
    controls = []
    for name, old, new, expected in [
        ('privacy-denial', 'guard syntheticOwnView, mode == .demo, !secureEntry else { return false } // PRIVACY_BEFORE_WRITE', 'if false { return false } // deliberately weakened boundary', 'real-capture-denied'),
        ('actual-view-wiring', 'pixels.ownedFrame = settled ? c.frame : nil', 'pixels.ownedFrame = nil', 'shared-bgra-pattern'),
        ('focused-editor', 'private(set) var isEditing = false, advanced = false', 'private(set) var isEditing = true, advanced = false', 'focused-editor-hidden'),
        ('ready-offline-demo', '"host": target?.host ?? "demo"', '"host": target?.host ?? ""', 'ready-offline-defaults'),
        ('renderer-revocation', 'retained.forEach { $0.invalidate() }', '// deliberately removed backing invalidation', 'renderer-backing-revoked-before-main-drain'),
        ('renderer-draw', 'context.draw(image, in: rect)', '// deliberately removed actual draw', 'actual-shared-renderer-pixel-sample')]:
        product = runner.root/('mutation-'+name); copy_ui(PRODUCT, product)
        p = product/('Sources/ProductCore/SurfaceResources.swift' if name in {'renderer-revocation', 'renderer-draw'} else 'App/SharedViews.swift'); text = p.read_text()
        if text.count(old) != 1:
            raise RuntimeError('view mutation anchor missing: '+name)
        p.write_text(text.replace(old, new))
        binary = compile_view(runner, product, runner.root/('view-build-'+name), runner.root/'modules')
        out = runner.root/('view-output-'+name); out.mkdir()
        (out/'controlled-input.txt').write_text('offline-control-not-an-account-secret')
        try:
            runner.run([binary, out], timeout=45)
        except RuntimeError:
            result = json.loads((out/'walkthrough.json').read_text())
            if result.get('failed') != expected:
                raise RuntimeError('view mutation failed wrong assertion: '+name+' '+str(result.get('failed')))
        else:
            raise RuntimeError('view mutation escaped: '+name)
        controls.append(name)
    return controls

def swift_tests(runner, product, scratch_path, selected=None):
    # Retain every output; never clean or reuse a target build. The supported
    # native SwiftPM engine avoids Swift Build's per-job explicit SDK modules
    # and SDK stat caches. Only implicit SDK/toolchain import modules share a
    # cache inside this invocation; Package manifests and target outputs do not.
    scratch_path = Path(scratch_path).absolute()
    if scratch_path.parent != runner.root.absolute() or scratch_path.exists() or scratch_path.is_symlink():
        raise RuntimeError('test build must have a fresh invocation-local output root')
    sdk_cache = runner.root/'sdk-import-cache'
    if sdk_cache.is_symlink():
        raise RuntimeError('unsafe SDK import cache')
    argv = ['/usr/bin/xcrun', 'swift', 'test', '--package-path', product, '--scratch-path', scratch_path,
            '--build-system', 'native', '--configuration', 'debug', '--verbose',
            '--manifest-cache', 'local', '--cache-path', scratch_path/'package-cache',
            '--config-path', runner.root/'swift-config', '--security-path', runner.root/'swift-security',
            '--disable-sandbox', '--disable-automatic-resolution', '--jobs', '2',
            '-Xswiftc', '-module-cache-path', '-Xswiftc', sdk_cache]
    if selected:
        argv += ['--filter', selected]
    return runner.run(argv, timeout=360)

def core_controls(runner):
    mutations = [
        ('aggregate-budget', 'Sources/ProductCore/WireConstruction.swift',
         'PayloadBudget.reserve(.json, NativeWireShape.construction.reservation)',
         'PayloadBudget.reserve(.json, 0)',
         'testAggregateBuilderAdmissionBeforeConstruction'),
        ('target-validation', 'Sources/ProductCore/Wire.swift', 'public func validate() throws {', 'public func validate() throws { return;', 'testTargetValidationNoStarts'),
        ('surface-verifier', 'Sources/ProductCore/Controller.swift', 'try verifier.verify(event: data, request: request)', '// deliberately removed surface proof check', 'testMatchingReferencesCannotForgeSurface'),
        ('actual-cancellation', 'Sources/ProductDemo/DemoTransport.swift', 'job?.cancel()', '// deliberately removed cancellation', 'testActualWorkerCancellation'),
         ('input-lease', 'Sources/ProductCore/Controller.swift',
         'authorityEpoch.revoke(parsed.binding, transport: transport)',
         'if let b = try? parsed.binding.wire.data() { transport.setInputAuthority(binding: b, epoch: UInt64.max, enabled: false) }',
         'testErrorThenReconnectRenewsInputLease'),
        ('retirement-bound', 'Sources/ProductCore/BoundedWork.swift',
         'guard active < capacity else { return nil }', 'guard active < capacity + 1 else { return nil }',
         'testBoundedStalledRetirement'),
        ('credential-timeout', 'Sources/ProductCore/BoundedWork.swift',
         'source.setEventHandler { [weak self] in self?.resolve(.failure(ProductError.timeout)) }',
         'source.setEventHandler {}',
         'testCredentialEntryActiveTimeout'),
        ('credential-cancel', 'Sources/ProductCore/BoundedWork.swift',
         'cell.resolve(.failure(ProductError.cancelled))', '// deliberately removed cancellation completion',
         'testCredentialEntryCancellationNoncooperative'),
        ('destruction-retirement', 'Sources/ProductCore/Controller.swift',
         'deinit {\n        if let b = lifetimeBinding',
         'deinit { return;\n        if let b = lifetimeBinding',
         'testControllerDestructionKeepsBoundedRetirement'),
        ('input-queue-bound', 'Sources/ProductCore/BoundedWork.swift',
         'static let inputs = WorkPool(64)', 'static let inputs = WorkPool(65)',
         'testGloballyBoundedInputQueue'),
        ('credential-caller-bound', 'Sources/ProductCore/BoundedWork.swift',
         'static let credentialCalls = WorkPool(1)', 'static let credentialCalls = WorkPool(2)',
         'testCredentialBorrowerAdmissionIsGlobal'),
        ('storage-before-allocation', 'Sources/ProductCore/PayloadStorage.swift',
         'used <= partition.limit - bytes', 'used <= partition.limit',
         'testPayloadPartitionSaturationAndCleanup'),
        ('storage-last-use', 'Sources/ProductCore/PayloadStorage.swift',
         'let owner = self', 'credit.release(); let owner = self',
         'testPayloadStorageAdmissionAndAliasLifetime'),
        ('cancellation-under-pressure', 'Sources/ProductDemo/DemoTransport.swift',
         'guard binding == cancellationBinding, let b = current else { return }',
         'guard let b = try? Binding(WireValue.parse(binding)), current == b else { return }',
         'testPayloadExhaustionCannotPreventRetirement'),
        ('surface-resource', 'Sources/ProductCore/SurfaceResources.swift',
         'retained.forEach { $0.invalidate() }', '// deliberately removed backing invalidation',
         'testSurfaceRevocationDuringFrameAndInputSuspension'),
        ('global-publication', 'Sources/ProductCore/BoundedWork.swift',
         'static let decodePublication = WorkPool(1)', 'static let decodePublication = WorkPool(2)',
         'testGlobalDecodePublicationAcrossControllers'),
        ('two-frame-resources', 'Sources/ProductCore/BoundedWork.swift',
         'static let frameResources = WorkPool(2)', 'static let frameResources = WorkPool(3)',
         'testTwoActualSurfaceResourcesHoldAdmission'),
        ('structural-backpressure', 'Sources/ProductCore/BoundedWork.swift',
         'static let structuralEvents = WorkPool(16)', 'static let structuralEvents = WorkPool(17)',
         'testSimultaneousPartitionedOwnershipBudget'),
        ('owned-text', 'Sources/ProductCore/PayloadStorage.swift',
         'value = try ownership.string(); self.ownership = ownership',
         'value = try ownership.string(); self.ownership = .bool(false)',
         'testOwnedTextAndExplicitFrameCloneLifetime'),
        ('handshake-deadline', 'Sources/ProductCore/Controller.swift',
         'timer.setEventHandler { [weak self] in self?.abort(.timeout, drain: drain) }',
         'timer.setEventHandler {}', 'testHandshakeDeadlineIsActiveAndBounded'),
        ('terminal-input-epoch', 'Sources/ProductCore/Controller.swift',
         'enabled: enabled && !revoked && epoch < UInt64.max',
         'enabled: enabled && epoch < UInt64.max',
         'testWorkerRevokedEpochCannotBeReenabled'),
        ('pending-input-revocation', 'Sources/ProductCore/SurfaceResources.swift',
         'jobs.forEach { $0.cancel() }', '// deliberately deferred pending input cancellation',
         'testSurfaceRevocationDuringFrameAndInputSuspension'),
        ('late-event-filter', 'Sources/ProductCore/Controller.swift',
         'guard e.binding == parsed.binding else { return }',
         '// deliberately removed binding filter',
         'testSurfaceRevocationDuringFrameAndInputSuspension'),
        ('geometry', 'Sources/ProductCore/Wire.swift',
         'guard (1...1024).contains(width), (1...768).contains(height) else { throw ProductError.invalidFrame }',
         'guard (1...2048).contains(width), (1...1536).contains(height) else { throw ProductError.invalidFrame }',
         'testPayloadMaximumFrameCodecOverlap'),
    ]
    required = {'target-validation', 'surface-verifier', 'actual-cancellation', 'late-event-filter',
                'geometry', 'aggregate-budget', 'input-lease', 'retirement-bound', 'credential-timeout', 'credential-cancel',
                'destruction-retirement', 'input-queue-bound', 'credential-caller-bound',
                'storage-before-allocation', 'storage-last-use', 'cancellation-under-pressure',
                'surface-resource', 'global-publication', 'owned-text', 'handshake-deadline',
                'two-frame-resources', 'structural-backpressure', 'terminal-input-epoch', 'pending-input-revocation'}
    actual = set()
    for name, relative, old, new, test in mutations:
        product = runner.root/('mutation-'+name); copy_ui(PRODUCT, product)
        p = product/relative; text = p.read_text()
        if text.count(old) != 1:
            raise RuntimeError('core mutation anchor missing: '+name)
        p.write_text(text.replace(old, new))
        before = len(runner.records)
        try:
            swift_tests(runner, product, runner.root/('test-'+name), test)
        except RuntimeError:
            text = (runner.root/runner.records[-1]['log']).read_text(errors='replace')
            if len(runner.records) <= before or not re.search(r"Test Case '-\[ProductCoreTests\.ProductTests "+re.escape(test)+r"\]' failed", text):
                raise RuntimeError('mutation not rejected at intended runtime assertion: '+name)
        else:
            raise RuntimeError('core mutation escaped: '+name)
        actual.add(name)
    if actual != required:
        raise RuntimeError('required v2 core controls incomplete: '+str(sorted(required-actual)))
    return sorted(actual)

def observation_tests():
    """Synthetic parser/provenance fixtures only; no live path or GUI access."""
    import copy
    import contextlib
    import io
    import unittest
    from unittest.mock import patch
    root = scratch('padded-finder-observation-tests-')
    module = sys.modules[__name__]

    class FinderObservationTests(unittest.TestCase):
        def setUp(self):
            self.directory = root/self._testMethodName; self.directory.mkdir()
            self.now = datetime.datetime(2026, 11, 18, 13, tzinfo=datetime.timezone.utc)
            self.sources = [dict(path='App/main.swift', sha256='a'*64, byteCount=5)]
            self.artifacts = [dict(path='Contents/Info.plist', sha256='b'*64, byteCount=10),
                              dict(path='Contents/MacOS/Padded', sha256='c'*64, byteCount=20)]
            self.record = dict(schemaVersion=1, taskID='T005', bundleID='io.padded.product', bundlePath=str(build.CANONICAL),
                sourceInventory=self.sources, artifactInventory=self.artifacts,
                standardUser=dict(uid=502, alias='synthetic-standard-user', accountType='standard'),
                events=[dict(kind=k, method=m, outcome=o, timestamp=t) for k, m, o, t in [
                    ('launch', 'Finder', 'opened', '2026-11-18T12:00:00Z'),
                    ('quit', 'application-menu', 'terminated', '2026-11-18T12:10:00Z'),
                    ('relaunch', 'Finder', 'opened', '2026-11-18T12:11:00Z')]],
                walkthrough=[dict(id=k, outcome='observed', timestamp='2026-11-18T12:12:00Z' if k == 'relaunch-empty' else '2026-11-18T12:05:00Z') for k in FINDER_CASES],
                parentProvenance=dict(role='orchestrator', sessionID='ses_SYNTHETICPARENT',
                    observationID='00000000-0000-4000-8000-000000000001', observedAt='2026-11-18T12:15:00Z',
                    collectionMethod='independent-standard-user-Finder-observation'))
        def encoded(self, record=None):
            return json.dumps(self.record if record is None else record, sort_keys=True).encode()
        def pin(self, data):
            return '- 2026-11-18 — Orchestrator Finder observation SHA256: '+hashlib.sha256(data).hexdigest()+' — observationID: 00000000-0000-4000-8000-000000000001 — parentSessionID: ses_SYNTHETICPARENT'
        def log(self, data):
            return '# SYNTHETIC FIXTURE ONLY\n\n## Log\n'+self.pin(data)+'\n'
        def validate(self, record=None, data=None, log=None):
            data = self.encoded(record) if data is None else data
            return validate_observation(data, self.log(data) if log is None else log, self.sources, self.artifacts, now=self.now)
        def rejects(self, mutate, code):
            record = copy.deepcopy(self.record); mutate(record)
            with self.assertRaisesRegex(ObservationError, code):
                self.validate(record)
        def test_complete_pinned_synthetic_fixture(self):
            data = self.encoded()
            (self.directory/'SYNTHETIC-record.json').write_bytes(data)
            (self.directory/'SYNTHETIC-parent-Log.md').write_text(self.log(data))
            self.assertEqual(self.validate()['walkthrough'], FINDER_CASES)
        def test_missing_wrong_and_superseded_pin(self):
            data = self.encoded()
            for log in ['# fixture\n\n## Log\n', self.log(data)+self.pin(b'newer')+'\n',
                        self.log(data)+'- 2026-11-18 — Orchestrator Finder observation SHA256: malformed\n',
                        '# fixture\n\n## Log\n- coder quote: '+self.pin(data)+'\n']:
                with self.assertRaises(ObservationError):
                    self.validate(log=log)
        def test_duplicate_unknown_and_wrong_json_types(self):
            for data in [self.encoded().replace(b'"schemaVersion": 1', b'"schemaVersion": 1, "\\u0073chemaVersion": 1'),
                         b'\xff', b'{', b'NaN', b'[]']:
                with self.assertRaises(ObservationError):
                    self.validate(data=data)
            self.rejects(lambda r: r.update(extra=True), 'object-keys')
            self.rejects(lambda r: r.update(schemaVersion=True), 'schema-version')
            self.rejects(lambda r: r['standardUser'].update(extra=True), 'object-keys')
        def test_wrong_task_bundle_and_standard_identity(self):
            for key, value in [('taskID', 'T006'), ('bundleID', 'wrong'), ('bundlePath', '/tmp/Padded.app')]:
                self.rejects(lambda r: r.update({key: value}), 'task-or-bundle-identity')
            for key, value in [('uid', 0), ('uid', True), ('uid', '502'), ('accountType', 'admin'), ('alias', 'remote text')]:
                self.rejects(lambda r: r['standardUser'].update({key: value}), 'nonstandard-identity')
        def test_incomplete_stale_and_malformed_inventories(self):
            for key in ['sourceInventory', 'artifactInventory']:
                self.rejects(lambda r: r.update({key: []}), 'inventory-count')
                for field, value, code in [('sha256', 'd'*64, 'stale-.*inventory'), ('byteCount', True, 'inventory-size'),
                                           ('path', '../escape', 'inventory-path'), ('sha256', 'A'*64, 'inventory-digest')]:
                    self.rejects(lambda r: r[key][0].update({field: value}), code)
                self.rejects(lambda r: r[key].append(copy.deepcopy(r[key][0])), 'inventory-order-or-budget')
        def test_refused_incomplete_and_reordered_events(self):
            self.rejects(lambda r: r['events'].pop(), 'incomplete-events')
            self.rejects(lambda r: r['events'][0].update(outcome='refused'), 'refused-or-nonordinary-event')
            self.rejects(lambda r: r['events'][2].update(method='Terminal'), 'refused-or-nonordinary-event')
            self.rejects(lambda r: r['events'][2].update(timestamp='2026-11-18T11:59:00Z'), 'event-order')
            self.rejects(lambda r: r['events'][0].update(timestamp='2026-11-18T12:00:00+00:00'), 'timestamp-format')
            self.rejects(lambda r: r['parentProvenance'].update(observedAt='2026-11-19T12:15:00Z'), 'stale-or-future-pin-time')
        def test_walkthrough_incomplete_unobserved_or_bad_time(self):
            self.rejects(lambda r: r['walkthrough'].pop(), 'incomplete-walkthrough')
            self.rejects(lambda r: r['walkthrough'][0].update(outcome='not-observed'), 'unobserved-walkthrough')
            self.rejects(lambda r: r['walkthrough'][0].update(timestamp='2026-11-18T12:10:30Z'), 'walkthrough-time')
            self.rejects(lambda r: r['walkthrough'][-1].update(timestamp='2026-11-18T12:05:00Z'), 'walkthrough-time')
        def test_self_authored_unverified_and_mismatched_origin(self):
            for key, value, code in [('role', 'coder', 'unverified-parent-origin'), ('sessionID', 'build_t005', 'unverified-parent-origin'),
                                     ('collectionMethod', 'self-written-Boolean', 'unverified-parent-origin'),
                                     ('sessionID', 'ses_OTHER', 'parent-origin-mismatch'),
                                     ('observationID', '00000000-0000-4000-8000-000000000002', 'parent-origin-mismatch')]:
                self.rejects(lambda r: r['parentProvenance'].update({key: value}), code)
        def test_regular_files_missing_symlinks_and_writable_record(self):
            file = self.directory/'fixture.json'; file.write_bytes(self.encoded())
            self.assertEqual(observation_regular_bytes(file, 4_000_000, trusted=True), self.encoded())
            link = self.directory/'link.json'; link.symlink_to(file)
            with self.assertRaises(ObservationError):
                observation_regular_bytes(link, 4_000_000)
            with self.assertRaises(ObservationError):
                observation_regular_bytes(self.directory/'missing', 100)
            file.chmod(0o666)
            with self.assertRaises(ObservationError):
                observation_regular_bytes(file, 4_000_000, trusted=True)
            file.chmod(0o600)
            with patch.object(os, 'getuid', return_value=os.getuid()+1), self.assertRaises(ObservationError):
                observation_regular_bytes(file, 4_000_000, trusted=True)
            alias = self.directory/'ancestor-link'; alias.symlink_to(self.directory, target_is_directory=True)
            with self.assertRaises(ObservationError):
                observation_regular_bytes(alias/file.name, 4_000_000)
            alias.unlink()
            with self.assertRaises(ObservationError):
                observation_tree_inventory(self.directory)
        def test_complete_tree_detects_added_modified_and_missing_files(self):
            tree = self.directory/'Product'; tree.mkdir(); (tree/'one.swift').write_text('fixture')
            first = observation_tree_inventory(tree)
            (tree/'two.swift').write_text('fixture'); second = observation_tree_inventory(tree); self.assertNotEqual(first, second)
            (tree/'one.swift').write_text('changed'); self.assertNotEqual(second, observation_tree_inventory(tree))
            (tree/'two.swift').unlink(); self.assertEqual(len(observation_tree_inventory(tree)), 1)
        def test_live_gate_uses_only_common_record_and_parent_log(self):
            repo = self.directory/'task'; repo.mkdir()
            common, parent = self.directory/'common', self.directory/'parent'
            data = self.encoded(); reads = []
            marker = dict(schemaVersion=1, sources=build.sources(), artifacts=self.artifacts)
            def read(path, limit, trusted=False):
                reads.append((Path(path), trusted))
                if path == common/'gsd-path/observations/T005/finder-launch.json':
                    return data
                if path == parent/TASK_PATH:
                    return self.log(data).encode()
                if path == build.CANONICAL/'.padded-build.json':
                    return json.dumps(marker).encode()
                self.fail('unexpected live path access')
            def git(argv, **kwargs):
                output = str(common)+'\n' if 'rev-parse' in argv else 'worktree '+str(parent)+'\0\0worktree '+str(repo)+'\0\0'
                return subprocess.CompletedProcess(argv, 0, output.encode(), b'')
            with patch.object(subprocess, 'run', side_effect=git), patch.object(module, 'observation_regular_bytes', side_effect=read), \
                 patch.object(module, 'observation_ui_inventory', return_value=self.sources), \
                 patch.object(module, 'observation_tree_inventory', return_value=self.artifacts), \
                 patch.object(datetime, 'datetime', wraps=datetime.datetime) as clock:
                clock.now.return_value = self.now
                self.assertEqual(finder_observation(repo)['sha256'], hashlib.sha256(data).hexdigest())
                self.assertEqual(reads[:2], [(common/'gsd-path/observations/T005/finder-launch.json', True), (parent/TASK_PATH, True)])
                marker['sources'] = []
                with self.assertRaisesRegex(ObservationError, 'deployed-build-source-mismatch'):
                    finder_observation(repo)
            def unpinned(path, limit, trusted=False):
                return self.log(b'other').encode() if path == parent/TASK_PATH else data
            with patch.object(subprocess, 'run', side_effect=git), patch.object(module, 'observation_regular_bytes', side_effect=unpinned), \
                 patch.object(module, 'observation_ui_inventory') as inventories:
                with self.assertRaisesRegex(ObservationError, 'unpinned-record'):
                    finder_observation(repo)
                inventories.assert_not_called()
            def self_parent(argv, **kwargs):
                output = str(common)+'\n' if 'rev-parse' in argv else 'worktree '+str(repo)+'\0\0'
                return subprocess.CompletedProcess(argv, 0, output.encode(), b'')
            with patch.object(subprocess, 'run', side_effect=self_parent), patch.object(module, 'observation_regular_bytes') as reads:
                with self.assertRaisesRegex(ObservationError, 'task-local-parent-origin'):
                    finder_observation(repo)
                reads.assert_not_called()
        def test_missing_observation_stops_default_before_tools(self):
            out = self.directory/'default-output'; out.mkdir()
            with patch.object(module, 'scratch', return_value=out), \
                 patch.object(module, 'finder_observation', side_effect=ObservationError('Finder observation: missing-or-unreadable-input')), \
                 patch.object(module, 'check') as tools, patch.object(module, 'swift_tests') as core, \
                 contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
                self.assertEqual(main(), 2); tools.assert_not_called(); core.assert_not_called()

    suite = unittest.defaultTestLoader.loadTestsFromTestCase(FinderObservationTests)
    names = {test._testMethodName for test in suite}
    expected = {
        'test_complete_pinned_synthetic_fixture', 'test_missing_wrong_and_superseded_pin',
        'test_duplicate_unknown_and_wrong_json_types', 'test_wrong_task_bundle_and_standard_identity',
        'test_incomplete_stale_and_malformed_inventories', 'test_refused_incomplete_and_reordered_events',
        'test_walkthrough_incomplete_unobserved_or_bad_time', 'test_self_authored_unverified_and_mismatched_origin',
        'test_regular_files_missing_symlinks_and_writable_record', 'test_complete_tree_detects_added_modified_and_missing_files',
        'test_live_gate_uses_only_common_record_and_parent_log', 'test_missing_observation_stops_default_before_tools',
    }
    observation_require(names == expected, 'focused-test-inventory')
    with (root/'focused-tests.log').open('w') as output:
        result = unittest.TextTestRunner(stream=output, verbosity=2).run(suite)
    report = dict(schemaVersion=1, evidenceClass='SYNTHETIC-observation-parser-provenance-fixtures-only',
                  cases=sorted(names), testsRun=result.testsRun, failures=len(result.failures), errors=len(result.errors),
                  skipped=len(result.skipped), status='pass' if result.wasSuccessful() and not result.skipped else 'fail',
                  limits='No live channel, parent Log, canonical artifact, build or GUI observation')
    (root/'result.json').write_text(json.dumps(report, indent=2)+'\n')
    print('Focused observation tests: '+str(root), flush=True)
    observation_require(report['status'] == 'pass' and result.testsRun == len(expected), 'focused-tests-failed')
    return report

def main():
    root = scratch('padded-product-ui-'); print('Evidence: '+str(root), flush=True)
    result = dict(schemaVersion=1, status='blocked', externalFinderLaunch='unobserved')
    try:
        # This is not a coder-focused mode. Missing genuine parent evidence
        # refuses BEFORE readiness, compile, UI, or sidecar bundle work.
        observation = finder_observation()
        result['observationParserTests'] = observation_tests()
        r = Runner(root); check(r)
        result['sourceScope'] = scope.check_source(PRODUCT)
        text = swift_tests(r, PRODUCT, root/'tests')
        passed = set(re.findall(r"Test Case '-\[ProductCoreTests\.ProductTests (test\w+)\]' passed", text))
        if passed != CORE_CASES or 'skipped' in text.lower():
            raise RuntimeError('required named core inventory absent or skipped: '+str(sorted(CORE_CASES-passed)))
        result['coreCases'] = sorted(passed)
        bundle = build.build(r, root/'deployment/Padded.app')
        result['normalBuild'] = build.inventory(bundle)
        scope.check_links(r.run(['/usr/bin/otool', '-L', bundle/'Contents/MacOS/Padded']))
        for path in root.glob('*-link.map'):
            scope.check_links(path.read_text())
        result['scopeControls'] = scope.controls(PRODUCT, r, bundle/'Contents/MacOS/Padded')
        binary = compile_view(r, PRODUCT, root/'own-view-build', root/'modules')
        out = root/'own-view-output'; out.mkdir()
        sentinel = 'NONACCOUNT_'+secrets.token_hex(24)
        controlled = out/'controlled-input.txt'; controlled.write_text(sentinel)
        r.run([binary, out], timeout=45)
        walk = json.loads((out/'walkthrough.json').read_text())
        if walk.get('status') != 'pass' or walk.get('cases') != VIEW_CASES:
            raise RuntimeError('required named own-view inventory missing')
        result['ownViewCases'] = walk['cases']
        result['coreControls'] = core_controls(r)
        result['viewControls'] = view_controls(r)
        result['controlledInputExclusions'] = [str(controlled.relative_to(root))]
        for p in root.rglob('*'):
            if not p.is_symlink() and p.is_file() and p != controlled and sentinel.encode() in p.read_bytes():
                raise RuntimeError('sentinel escaped generated controlled input')
        result['sentinelScan'] = 'zero outside enumerated controlled input'
        latest = finder_observation()
        observation_require(latest == observation, 'observation-changed-during-verify')
        result['externalFinderLaunch'] = latest
        result['status'] = 'pass'
        return 0
    except ObservationError as e:
        result['reason'] = str(e); print(str(e), file=sys.stderr); return 2
    except Exception as e:
        result['reason'] = str(e); print(str(e), file=sys.stderr); return 1
    finally:
        result['artifacts'] = build.scratch_inventory(root)
        result['scratchBytesInventoried'] = sum(v['byteCount'] for v in result['artifacts'])
        result['scratchBudgetBytes'] = 2_000_000_000
        over_budget = result['scratchBytesInventoried'] > result['scratchBudgetBytes']
        if over_budget:
            result['status'] = 'blocked'; result['reason'] = 'scratch inventory exceeds budget'
        (root/'result.json').write_text(json.dumps(result, indent=2)+'\n')
        if over_budget:
            raise SystemExit(2)

if __name__ == '__main__':
    if sys.argv[1:] == ['--test-observation']:
        try:
            observation_tests()
        except ObservationError as e:
            print(str(e), file=sys.stderr); sys.exit(1)
        sys.exit(0)
    elif sys.argv[1:]:
        print('No live path/Boolean override or coder bypass is supported', file=sys.stderr); sys.exit(2)
    sys.exit(main())
