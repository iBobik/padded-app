"""Compile and run only the C10 in-process controls; do not launch the app."""
from pathlib import Path
import subprocess
import tempfile


PRODUCT = Path(__file__).resolve().parents[1]
SCRATCH = Path('/private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode')


def verify(root):
    for name in ('home', 'tmp', 'cache', 'config', 'modules', 'ordinary', 'offline'):
        (root / name).mkdir()
    env = dict(PATH='/usr/bin:/bin:/usr/sbin:/sbin', HOME=str(root / 'home'),
               CFFIXED_USER_HOME=str(root / 'home'), TMPDIR=str(root / 'tmp') + '/',
               XDG_CACHE_HOME=str(root / 'cache'), XDG_CONFIG_HOME=str(root / 'config'),
               CLANG_MODULE_CACHE_PATH=str(root / 'modules'), LANG='en_US.UTF-8', LC_ALL='en_US.UTF-8')
    swift = ['/usr/bin/xcrun', 'swiftc', '-swift-version', '5', '-module-cache-path', root / 'modules']

    def run(argv, timeout=120):
        subprocess.run(argv, cwd=root, env=env, check=True, timeout=timeout)

    def module(name, directory, sources, *flags):
        run([*swift, '-module-name', name, '-emit-module',
             '-emit-module-path', directory / (name + '.swiftmodule'),
             '-emit-library', '-o', directory / ('lib' + name + '.dylib'), *flags, *sources])

    core = sorted((PRODUCT / 'Sources/ProductCore').glob('*.swift'))
    demo = sorted((PRODUCT / 'Sources/ProductDemo').glob('*.swift'))
    shared = PRODUCT / 'App/SharedViews.swift'
    checks = PRODUCT / 'Tests/C10Preflight'
    ordinary = root / 'ordinary'
    offline = root / 'offline'
    # Type-check the normal composition without enabling any fixture factory.
    module('ProductCore', ordinary, core)
    module('ProductDemo', ordinary, demo, '-I', ordinary, '-L', ordinary, '-lProductCore')
    run([*swift, '-typecheck', '-I', ordinary, shared])
    module('ProductCore', offline, core, '-D', 'PRODUCT_C10_OFFLINE_CHECKS')
    module('ProductDemo', offline, demo, '-I', offline, '-L', offline, '-lProductCore')
    binary = offline / 'C10Checks'
    run([*swift, '-I', offline, '-L', offline, '-lProductDemo', '-lProductCore',
         '-Xlinker', '-rpath', '-Xlinker', offline, shared,
         checks / 'Checks.swift', checks / 'Synthetic26B131.swift', '-o', binary])
    run([binary], timeout=20)


if __name__ == '__main__':
    with tempfile.TemporaryDirectory(prefix='padded-c10-', dir=SCRATCH) as temporary:
        verify(Path(temporary))
