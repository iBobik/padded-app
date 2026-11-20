"""Retained ordinary app build; no installation, signing or launch exceptions."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import sys
import time

PRODUCT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(PRODUCT/'Verification'))
from readiness import Runner, scratch, check

CANONICAL = Path('/Users/padded/padded-app/build/Product/Padded.app')
UI_TREES = ('Sources/ProductCore', 'Sources/ProductDemo', 'App', 'Padded.xcodeproj',
            'Tests/ProductCoreTests', 'Tests/OwnView', 'Scripts', 'Verification')
UI_FILES = ('Package.swift', 'README.md')

def inventory(root):
    entries = []
    if root.is_symlink():
        raise RuntimeError('symlink inventory root')
    for p in sorted(root.rglob('*')):
        if p.is_symlink():
            raise RuntimeError('symlink inventory member')
        if p.is_file():
            entries.append(dict(path=p.relative_to(root).as_posix(), byteCount=p.stat().st_size,
                                sha256=hashlib.sha256(p.read_bytes()).hexdigest()))
    return entries

def scratch_inventory(root):
    # Compiler caches/DerivedData may contain tool-generated symlinks. Record
    # their link bytes WITHOUT following them; they are diagnostics, never
    # accepted source/application inventory members. Strict inventory() remains
    # mandatory for the source/deployed bundle and build-marker binding.
    entries = []
    for p in sorted(root.rglob('*')):
        if p.is_symlink():
            target = os.readlink(p); data = os.fsencode(target)
            entries.append(dict(path=p.relative_to(root).as_posix(), kind='symlink-not-followed',
                                linkTarget=target, byteCount=len(data), sha256=hashlib.sha256(data).hexdigest()))
        elif p.is_file():
            entries.append(dict(path=p.relative_to(root).as_posix(), kind='regular',
                                byteCount=p.stat().st_size, sha256=hashlib.sha256(p.read_bytes()).hexdigest()))
    return entries

def sources():
    # Exact normal compile/link inputs. Protocol and AppleProtocol are separate
    # packages, not hidden exemptions from an actual dependency/import closure.
    entries = []
    for base in ('Sources/ProductCore', 'Sources/ProductDemo', 'App', 'Padded.xcodeproj'):
        entries += [dict(v, path=base+'/'+v['path']) for v in inventory(PRODUCT/base)]
    p = PRODUCT/'Package.swift'
    entries.append(dict(path='Package.swift', byteCount=p.stat().st_size, sha256=hashlib.sha256(p.read_bytes()).hexdigest()))
    return sorted(entries, key=lambda e: e['path'])

def review_sources():
    entries = []
    for base in UI_TREES:
        entries += [dict(v, path=base+'/'+v['path']) for v in inventory(PRODUCT/base)]
    for name in UI_FILES:
        p = PRODUCT/name
        if p.is_symlink() or not p.is_file():
            raise RuntimeError('missing/unsafe UI closure input: '+name)
        entries.append(dict(path=name, byteCount=p.stat().st_size, sha256=hashlib.sha256(p.read_bytes()).hexdigest()))
    return sorted(entries, key=lambda e: e['path'])

def safe_parent(path):
    for p in [path, *path.parents]:
        if p.is_symlink():
            raise RuntimeError('symlink destination refused: '+str(p))
        if p.exists() and p.stat().st_uid != os.getuid() and p in (path, path.parent):
            raise RuntimeError('unowned destination refused: '+str(p))

def inventory_without_marker(path):
    return [v for v in inventory(path) if v['path'] != '.padded-build.json']

def build(runner, destination):
    destination = Path(destination).absolute()
    if destination.name != 'Padded.app':
        raise RuntimeError('destination must end in Padded.app')
    safe_parent(destination)
    prior = None
    if destination.exists():
        if not destination.is_dir() or any(p.is_symlink() or p.stat().st_uid != os.getuid() for p in destination.rglob('*')):
            raise RuntimeError('unsafe prior bundle; preserve output')
        marker = destination/'.padded-build.json'
        if not marker.is_file() or marker.is_symlink():
            raise RuntimeError('unknown output collision; preserve output')
        try:
            old = json.loads(marker.read_text())
            if old['schemaVersion'] != 1 or old['artifacts'] != inventory_without_marker(destination):
                raise ValueError('modified prior bundle')
        except (KeyError, ValueError):
            raise RuntimeError('unrecognized/modified prior bundle; no replacement')
        prior = dict(path=str(destination), artifacts=inventory(destination))
        (runner.root/'prior-output.json').write_text(json.dumps(prior, indent=2)+'\n')
    derived = runner.root/'DerivedData'
    runner.run(['/usr/bin/xcodebuild', '-project', PRODUCT/'Padded.xcodeproj', '-scheme', 'Padded',
                '-configuration', 'Release', '-derivedDataPath', derived,
                '-clonedSourcePackagesDirPath', runner.root/'packages', '-disableAutomaticPackageResolution',
                'CODE_SIGNING_ALLOWED=NO', 'CODE_SIGNING_REQUIRED=NO', 'CODE_SIGN_IDENTITY=',
                'COMPILER_INDEX_STORE_ENABLE=NO', 'SWIFT_ENABLE_EXPLICIT_MODULES=NO',
                'CLANG_MODULE_CACHE_PATH='+str(runner.root/'modules'), 'SWIFT_MODULECACHE_PATH='+str(runner.root/'modules'),
                'ONLY_ACTIVE_ARCH=YES', 'LD_GENERATE_MAP_FILE=YES',
                'LD_MAP_FILE_PATH='+str(runner.root/'$(TARGET_NAME)-$(CURRENT_ARCH)-link.map'), 'build'], timeout=420)
    built = derived/'Build/Products/Release/Padded.app'
    if not built.is_dir():
        raise RuntimeError('ordinary app build output missing')
    runner.run(['/usr/bin/otool', '-L', built/'Contents/MacOS/Padded'])
    receipt = dict(schemaVersion=1, sources=sources(), artifacts=inventory(built),
                   signing='disabled; no trust/signing changes', normalLaunch='unobserved',
                   destination=str(destination), prior=prior)
    destination.parent.mkdir(parents=True, exist_ok=True)
    if destination.exists():
        retained = destination.with_name('Padded.previous-'+str(time.time_ns())+'.app')
        destination.rename(retained); receipt['priorRetainedAt'] = str(retained)
    shutil.copytree(built, destination, symlinks=False)
    (destination/'.padded-build.json').write_text(json.dumps(receipt, indent=2)+'\n')
    (runner.root/'ordinary-build.json').write_text(json.dumps(receipt, indent=2)+'\n')
    return destination

if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--destination', type=Path, default=CANONICAL)
    args = parser.parse_args()
    root = scratch('padded-product-build-'); print('Evidence: '+str(root), flush=True)
    try:
        runner = Runner(root); check(runner)
        print(build(runner, args.destination))
        print('Finder launch/relaunch unobserved. No launch workaround is authorized.')
    except Exception as e:
        print(str(e), file=sys.stderr); sys.exit(1)
