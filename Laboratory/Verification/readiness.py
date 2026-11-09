"""Bounded no-effects tool readiness, not VM/signing/terms/consent approval.

check(mode, scratch) requires an existing empty exclusive caller-owned directory
under OpenCode temporary storage, outside source trees. It never installs,
selects a developer directory, accepts terms, opens UI, or queries personal data.
"""
import hashlib
import json
import os
from pathlib import Path
import platform
import signal
import subprocess
import sys

TEMP = Path('/private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode')


class Blocked(RuntimeError):
    pass


def sha(path):
    h = hashlib.sha256()
    with Path(path).open('rb') as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b''):
            h.update(block)
    return h.hexdigest()


def run(command, cwd, env, log, timeout=30):
    """Only the caller's new process group is owned; retain stdout and stderr."""
    log = Path(log)
    executable_hash = sha(command[0])
    with log.open('xb') as output:
        process = subprocess.Popen(command, cwd=cwd, env=env, stdout=output,
                                   stderr=subprocess.STDOUT, start_new_session=True)
        timed_out = False
        try:
            code = process.wait(timeout=timeout)
        except subprocess.TimeoutExpired:
            timed_out = True
            os.killpg(process.pid, signal.SIGKILL)
            code = process.wait()
        # Reap/stop any descendants left by a failed compiler driver, not global
        # build processes. A completed tool must not leave an owned group alive.
        remaining = False
        try:
            os.killpg(process.pid, 0)
            remaining = True
            os.killpg(process.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
    if log.stat().st_size > 8 * 1024 * 1024:
        raise Blocked('tool output exceeds 8 MiB bound')
    return dict(command=[str(x) for x in command], cwd=str(cwd), exitStatus=code,
                executableSHA256=executable_hash,
                timedOut=timed_out, remainingProcessGroup=remaining,
                output=log.name, outputSHA256=sha(log))


def environment(scratch):
    # Deliberately no user SwiftPM configuration/SSH agent/proxy/credentials.
    home = scratch / 'home'; home.mkdir()
    temp = scratch / 'tmp'; temp.mkdir()
    modules = scratch / 'modules'; modules.mkdir()
    return dict(PATH='/usr/bin:/bin:/usr/sbin:/sbin', HOME=str(home),
                CFFIXED_USER_HOME=str(home), TMPDIR=str(temp) + '/',
                CLANG_MODULE_CACHE_PATH=str(modules),
                SWIFTPM_MODULECACHE_OVERRIDE=str(modules),
                SWIFTPM_DISABLE_PLUGINS='1', LC_ALL='C', LANG='C')


def check(mode, scratch):
    scratch = Path(scratch)
    if mode not in ('swift', 'app'):
        raise Blocked('unsupported readiness mode')
    if not scratch.is_absolute() or scratch.is_symlink() or not scratch.is_dir():
        raise Blocked('scratch must be an existing exclusive directory')
    resolved = scratch.resolve()
    if TEMP.resolve() not in resolved.parents or resolved != scratch or any(scratch.iterdir()):
        raise Blocked('scratch must be fresh, confined OpenCode temporary storage')
    if scratch.stat().st_uid != os.getuid():
        raise Blocked('scratch owner mismatch')
    receipt = dict(schemaVersion=1, mode=mode, status='blocked', observations=[],
                   python=dict(executable=sys.executable, version=sys.version, sha256=sha(sys.executable)),
                   os=dict(system=platform.system(), release=platform.release(), machine=platform.machine()),
                   scope='current local no-effects compile only; no native readiness or terms acceptance',
                   limitations=['No VM/API/guest/signing/consent/privilege evidence',
                                'Tool subprocesses are trusted installed compilers, not syscall-sandboxed'])
    env = environment(scratch)

    def observe(command, timeout=30, require_output=True):
        record = run(command, scratch, env, scratch / ('tool-%02d.log' % len(receipt['observations'])), timeout)
        receipt['observations'].append(record)
        text = (scratch / record['output']).read_text(errors='replace').strip()
        if record['exitStatus'] or record['timedOut'] or record['remainingProcessGroup'] or (require_output and not text):
            raise Blocked('readiness command failed: ' + ' '.join(map(str, command)))
        return text

    try:
        if sys.version_info < (3, 9) or sys.platform != 'darwin':
            raise Blocked('Python >=3.9 and macOS required')
        observe(['/usr/bin/sw_vers'])
        # Fail BEFORE invoking tool shims when developer tools are not selected.
        developer = observe(['/usr/bin/xcode-select', '-p'])
        if not Path(developer).is_dir():
            raise Blocked('selected developer directory unavailable')
        receipt['developerDirectory'] = developer
        swift = observe(['/usr/bin/xcrun', '--find', 'swift'])
        swiftc = observe(['/usr/bin/xcrun', '--find', 'swiftc'])
        sdk = observe(['/usr/bin/xcrun', '--sdk', 'macosx', '--show-sdk-path'])
        if not all(Path(p).is_file() for p in (swift, swiftc)) or not Path(sdk).is_dir():
            raise Blocked('selected compiler or SDK missing')
        receipt.update(swift=swift, swiftc=swiftc, sdk=sdk)
        receipt['toolHashes'] = {p: sha(p) for p in (swift, swiftc)}
        observe([swift, '--version'])
        observe(['/usr/bin/xcrun', '--sdk', 'macosx', '--show-sdk-version'])
        observe(['/usr/bin/xcrun', '--sdk', 'macosx', '--show-sdk-build-version'])
        env['SDKROOT'] = sdk
        if mode == 'app':
            if 'Xcode.app/Contents/Developer' not in developer:
                raise Blocked('app mode requires selected Xcode, no automatic selection')
            xcodebuild = observe(['/usr/bin/xcrun', '--find', 'xcodebuild'])
            observe([xcodebuild, '-version'])
            observe([xcodebuild, '-checkFirstLaunchStatus'], require_output=False)
            receipt['xcodebuild'] = xcodebuild
        source = scratch / 'Readiness.swift'
        source.write_text('import Foundation\nprint("LAB_SAFE_READY_1")\n')
        # Compilation and execution touch only this tiny scratch program.
        command = [swiftc, '-v', '-sdk', sdk, '-module-cache-path', env['CLANG_MODULE_CACHE_PATH'],
                   str(source), '-o', str(scratch / 'readiness-probe')]
        record = run(command, scratch, env, scratch / 'compile.log', 60)
        receipt['observations'].append(record)
        if record['exitStatus'] or record['timedOut'] or record['remainingProcessGroup']:
            raise Blocked('tiny compile failed')
        text = observe([str(scratch / 'readiness-probe')])
        if text != 'LAB_SAFE_READY_1':
            raise Blocked('tiny probe control failed')
        receipt['probeHashes'] = {p.name: sha(p) for p in (source, scratch / 'readiness-probe')}
        receipt['status'] = 'ready'
        return receipt
    except (OSError, Blocked) as error:
        receipt['error'] = str(error)
        raise Blocked(str(error)) from error
    finally:
        (scratch / 'readiness.json').write_text(json.dumps(receipt, indent=2) + '\n')
