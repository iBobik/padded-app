"""Installed tools only. No selection/install/onboarding/acceptance/signing."""
import hashlib
import json
import os
from pathlib import Path
import signal
import subprocess
import tempfile

APPROVED_TEMP = Path('/private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode')

def scratch(prefix):
    return Path(tempfile.mkdtemp(prefix=prefix, dir=APPROVED_TEMP))

def environment(root):
    for name in ('home', 'tmp', 'cache', 'config', 'modules'):
        (root/name).mkdir(exist_ok=True)
    return dict(PATH='/usr/bin:/bin:/usr/sbin:/sbin', HOME=str(root/'home'),
                CFFIXED_USER_HOME=str(root/'home'), TMPDIR=str(root/'tmp')+'/',
                XDG_CACHE_HOME=str(root/'cache'), XDG_CONFIG_HOME=str(root/'config'),
                CLANG_MODULE_CACHE_PATH=str(root/'modules'), SWIFT_MODULECACHE_PATH=str(root/'modules'),
                LANG='en_US.UTF-8', LC_ALL='en_US.UTF-8')

class Runner:
    def __init__(self, root):
        self.root, self.env, self.records = root, environment(root), []
        (root/'environment.json').write_text(json.dumps(self.env, indent=2)+'\n')

    def run(self, argv, cwd=None, timeout=180):
        log = self.root/f'command-{len(self.records):03}.log'
        record = dict(argv=[str(x) for x in argv], cwd=str(cwd or self.root), log=log.name)
        self.records.append(record)
        with log.open('wb') as out:
            p = subprocess.Popen(record['argv'], cwd=cwd or self.root, env=self.env,
                                 stdout=out, stderr=subprocess.STDOUT, start_new_session=True)
            try:
                record['returncode'] = p.wait(timeout=timeout)
            except subprocess.TimeoutExpired:
                os.killpg(p.pid, signal.SIGTERM)
                try:
                    p.wait(timeout=3)
                except subprocess.TimeoutExpired:
                    os.killpg(p.pid, signal.SIGKILL); p.wait(timeout=3)
                record['returncode'] = 'timeout'
        record['byteCount'] = log.stat().st_size
        record['sha256'] = hashlib.sha256(log.read_bytes()).hexdigest()
        (self.root/'commands.json').write_text(json.dumps(self.records, indent=2)+'\n')
        if record['byteCount'] > 8_000_000:
            raise RuntimeError('diagnostic budget exceeded; retained '+str(log))
        if record['returncode'] != 0:
            raise RuntimeError(f'command failed ({record["returncode"]}); retained {log}')
        return log.read_text(errors='replace').strip()

def check(runner):
    if os.geteuid() == 0:
        raise RuntimeError('standard-user execution required')
    for argv in (['/usr/bin/sw_vers'], ['/usr/bin/xcode-select', '-p'],
                 ['/usr/bin/xcodebuild', '-checkFirstLaunchStatus'], ['/usr/bin/xcodebuild', '-version'],
                 ['/usr/bin/xcrun', '--find', 'swiftc'], ['/usr/bin/xcrun', '--show-sdk-path']):
        runner.run(argv)
    probe = runner.root/'readiness.swift'
    probe.write_text('import AppKit\nimport SwiftUI\nimport Foundation\nlet _ = NSSize(width: 1, height: 1)\n')
    runner.run(['/usr/bin/xcrun', 'swiftc', '-module-cache-path', runner.root/'modules', probe, '-o', runner.root/'readiness-probe'])
    return True
