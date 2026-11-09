"""Exact SAFE graph and bounded lexical/linked-symbol negatives, not a sandbox.

Future native targets may coexist in the project, but may not be reachable from
PaddedLaboratorySafe. Unreferenced native sources are deliberately NOT scanned as
if they were SAFE. New Safe inputs require an explicit reviewed inventory change.
"""
import json
from pathlib import Path
import re
import xml.etree.ElementTree as ET

from readiness import Blocked, sha

APP = ['App/main.swift', 'App/ConsoleController.swift', 'App/SyntheticConfiguration.swift',
       'App/Scenarios.swift', 'Tests/OwnView/OwnViewWalkthrough.swift']
PURE = ['Sources/LabContracts/' + p for p in ['LabContracts.swift', 'Enrollment.swift', 'Capacity.swift', 'StrictJSON.swift']]
PURE += ['Sources/LabTransactions/' + p for p in ['LabTransactions.swift', 'Evidence.swift', 'ConfinedStore.swift', 'Value.swift']]
FORBIDDEN = [r'\bimport\s+(?:Virtualization|Network|Security|IOKit|ServiceManagement|AuthenticationServices|AVFoundation)\b',
             r'\b(?:Process|NSTask|NSClassFromString|NSSelectorFromString|NSInvocation)\b',
             r'\b(?:VZ\w+|URLSession|NWConnection|NWListener|NSXPCConnection|SMAppService|SecItem\w*|SecKey\w*|SecTrust\w*|AX\w+|CGEvent\w*|CGWindowList\w*|CGDisplayStream\w*|SCScreenshot\w*|SCStream|NSEvent|NSAppleScript|NSWorkspace)\b',
             r'\b(?:Process|NSTask|dlopen|dlsym|socket|connect|bind|listen|accept|execve|execv|system|popen|posix_spawn|AuthorizationCreate|IOServiceOpen|getpwnam|setuid)\s*\(',
             r'\b(?:NSHomeDirectory|NSUserName|NSFullUserName)\s*\(',
             r'\b(?:homeDirectoryForCurrentUser|standardUserDefaults|UserDefaults|NSPasteboard)\b']
LINK_DENIED = r'(?:_OBJC_CLASS_\$_(?:VZ|NW|NSXPC|NSTask|NSAppleScript)|_(?:socket|connect|bind|listen|accept|execve|execv|system|popen|posix_spawn|SecItem\w*|AuthorizationCreate|AXIsProcessTrusted|CGEventPost)(?:$|\s))'


def insist(value, message):
    if not value:
        raise Blocked('SAFE scope: ' + message)


def inventory(root, exclude=(), generated=False):
    root = Path(root)
    values = {}
    for path in sorted(root.rglob('*')):
        rel = str(path.relative_to(root))
        if rel in exclude:
            continue
        if path.is_symlink():
            insist(generated and (path.resolve() == root or root in path.resolve().parents), 'unconfined/source symlink ' + rel)
            values[rel] = dict(symlink=str(path.readlink()))
        elif path.is_file():
            values[rel] = dict(sha256=sha(path), byteCount=path.stat().st_size)
    return values


def lexical(text, name):
    # Remove Swift comments, not strings: executable strings may dynamically name
    # forbidden APIs. Dynamic loaders/interpreters are independently forbidden.
    code = re.sub(r'/\*.*?\*/|//[^\n]*', '', text, flags=re.S)
    hits = [pattern for pattern in FORBIDDEN if re.search(pattern, code, re.M)]
    insist(not hits, name + ': forbidden operative API ' + repr(hits))
    allowed = {'Foundation', 'LabContracts', 'LabTransactions', 'AppKit', 'CryptoKit', 'Darwin'}
    insist(set(re.findall(r'^import (\w+)', code, re.M)) <= allowed, name + ': unknown import')


def inspect(root, project_json):
    root = Path(root)
    objects = project_json['objects']
    targets = [v for v in objects.values() if v.get('isa') == 'PBXNativeTarget' and v.get('name') == 'PaddedLaboratorySafe']
    insist(len(targets) == 1, 'missing/duplicate Safe target')
    target = targets[0]
    insist(target['productType'] == 'com.apple.product-type.application', 'not an app')
    insist(target.get('dependencies') == [] and target.get('buildRules') == [], 'unexpected target dependency/build rule')
    sources, resources, products = [], [], []
    phases = [objects[key] for key in target['buildPhases']]
    insist([p['isa'] for p in phases] == ['PBXSourcesBuildPhase', 'PBXFrameworksBuildPhase', 'PBXResourcesBuildPhase'], 'unexpected Safe phase/script')
    for phase in phases:
        for key in phase['files']:
            build_file = objects[key]
            insist(not build_file.get('settings'), 'unexpected per-file flags')
            if phase['isa'] == 'PBXFrameworksBuildPhase':
                dependency = objects[build_file['productRef']]
                insist(dependency['isa'] == 'XCSwiftPackageProductDependency', 'non-package link input')
                package = objects[dependency['package']]
                insist(package['isa'] == 'XCLocalSwiftPackageReference' and package['relativePath'] == '.', 'nonlocal package input')
                products.append(dependency['productName'])
            else:
                ref = objects[build_file['fileRef']]
                insist(ref['sourceTree'] == 'SOURCE_ROOT' and not ref.get('name'), 'indirect/unbounded Safe source')
                (sources if phase['isa'] == 'PBXSourcesBuildPhase' else resources).append(ref['path'])
    insist(sorted(sources) == sorted(APP) and resources == [] and sorted(products) == ['LabContracts', 'LabTransactions'], 'Safe source/resource/product closure changed')
    configurations = [objects[key] for key in objects[target['buildConfigurationList']]['buildConfigurations']]
    insist(len(configurations) == 1 and configurations[0]['name'] == 'Safe', 'unexpected Safe configuration')
    settings = configurations[0]['buildSettings']
    insist(settings.get('CODE_SIGNING_ALLOWED') == 'NO' and settings.get('CODE_SIGNING_REQUIRED') == 'NO' and settings.get('CODE_SIGN_IDENTITY') == '', 'signing enabled')
    insist(settings.get('PRODUCT_BUNDLE_IDENTIFIER') == 'io.padded.laboratory.safe', 'wrong bundle identity')
    # These settings cannot be smuggled into either selected target or inherited
    # project configuration, even when native siblings are added later.
    project = objects[project_json['rootObject']]
    inherited = [objects[key] for key in objects[project['buildConfigurationList']]['buildConfigurations'] if objects[key]['name'] == 'Safe']
    for config in configurations + inherited:
        for key, value in config['buildSettings'].items():
            insist(not any(s in key for s in ['ENTITLEMENTS', 'OTHER_', 'HEADER_SEARCH', 'LIBRARY_SEARCH', 'FRAMEWORK_SEARCH', 'PREFIX_HEADER', 'BRIDGING', 'SCRIPT', 'SWIFT_INCLUDE']), 'unreviewed build input ' + key)
            insist('Virtualization' not in str(value), 'native build setting')
    scheme = ET.parse(root / 'PaddedLaboratory.xcodeproj/xcshareddata/xcschemes/PaddedLaboratorySafe.xcscheme')
    refs = scheme.findall('.//BuildableReference')
    insist(refs and all(r.get('BlueprintName') == 'PaddedLaboratorySafe' and r.get('BlueprintIdentifier') == 'E00000000000000000000001' for r in refs), 'scheme includes non-Safe target')
    manifest = (root / 'Package.swift').read_text()
    insist(set(re.findall(r'^import (\w+)', manifest, re.M)) == {'PackageDescription'}, 'unexpected manifest import')
    lexical(re.sub(r'^import PackageDescription$', '', manifest, flags=re.M), 'Package.swift')
    insist(set(re.findall(r'\.target\(name: "(\w+)"', manifest)) == {'LabContracts', 'LabTransactions'}, 'pure target closure changed')
    insist(set(re.findall(r'\.library\(name: "(\w+)"', manifest)) == {'LabContracts', 'LabTransactions'}, 'pure products changed')
    insist(not any(x in manifest for x in ['.package(', 'binaryTarget', 'plugins:', 'unsafeFlags', 'linkerSettings', 'swiftSettings', 'cSettings']), 'external/effectful package input')
    for folder, expected in [('Sources/LabContracts', [p for p in PURE if '/LabContracts/' in p]), ('Sources/LabTransactions', [p for p in PURE if '/LabTransactions/' in p])]:
        files = sorted(str(p.relative_to(root)) for p in (root / folder).rglob('*') if p.is_file())
        insist(files == sorted(expected + (['Sources/LabTransactions/README.md'] if folder.endswith('LabTransactions') else [])), 'unexpected pure build input')
    for rel in APP + PURE:
        path = root / rel
        insist(path.is_file() and not path.is_symlink(), 'missing/aliased source ' + rel)
        lexical(path.read_text(), rel)
    negatives = []
    for probe in ['import Virtualization\nlet v = VZVirtualMachine()', 'import Network\nlet n = NWConnection()', 'let p = Process()',
                  'socket(1,2,3)', 'SecItemCopyMatching(nil,nil)', 'NSHomeDirectory()', 'CGEventPost(0,nil)',
                  'AXIsProcessTrusted()', 'SMAppService.mainApp.register()', 'let x = NSPasteboard.general', 'dlopen(nil,0)']:
        try:
            lexical(probe, 'negative-control')
        except Blocked:
            negatives.append(dict(probe=probe, rejected=True))
        else:
            raise Blocked('SAFE scanner accepted forbidden negative control')
    return dict(sources=APP + PURE, resources=resources, packageProducts=products, buildSettings=settings,
                forbiddenPatterns=FORBIDDEN, forbiddenHits=0, negativeControls=negatives,
                nativeSiblings='Not reachable from Safe; not part of this bounded inventory',
                limits='Lexical graph/linked symbol/input/output checks only, not syscall tracing, transitive OS security or sandbox enforcement')


def inspect_linked(libraries, symbols):
    insist('Virtualization.framework' not in libraries and 'Network.framework' not in libraries, 'forbidden linked framework')
    insist(not re.search(LINK_DENIED, symbols, re.M), 'forbidden linked effect symbol')
    return dict(libraries=libraries, undefinedSymbols=symbols, forbiddenLinkedHits=0,
                limit='Direct linked product only; system framework internals are trusted, not enumerated absence claims')
