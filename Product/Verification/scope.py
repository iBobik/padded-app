"""Owned Product UI source/build/link checks, not OS-wide absence proof."""
import re

ALLOWED_IMPORTS = {'Foundation', 'Combine', 'CoreGraphics', 'AppKit', 'SwiftUI', 'ProductCore', 'ProductDemo', 'PackageDescription'}
FORBIDDEN = re.compile(r'\b(?:Virtualization|ServiceManagement|OpenDirectory|Security|Network|IOKit|AVFoundation|ScreenCaptureKit|ApplicationServices|NSWorkspace|URLSession|Process|NSTask|NSAppleScript|CGEvent|NSEvent\.addGlobalMonitorForEvents|SecKeychain|SMAppService|socket|getaddrinfo|setfacl|chmod|chown|setuid|launchctl|dscl|sudo)\b')

def check_source(product):
    paths = list((product/'Sources/ProductCore').rglob('*.swift')) + list((product/'Sources/ProductDemo').rglob('*.swift')) + list((product/'App').rglob('*.swift')) + [product/'Package.swift']
    for path in paths:
        if path.is_symlink():
            raise RuntimeError('unsafe source')
        text = re.sub(r'//[^\n]*', '', path.read_text())
        for name in re.findall(r'^import\s+(\w+)', text, re.M):
            if name not in ALLOWED_IMPORTS:
                raise RuntimeError('forbidden source import: '+str(path.relative_to(product)))
        if FORBIDDEN.search(text):
            raise RuntimeError('forbidden source boundary: '+str(path.relative_to(product)))
    manifest = (product/'Package.swift').read_text()
    # Validate the actual package dependency closure, not all sibling source.
    targets = re.findall(r'\.target\(name:\s*"([^"]+)"(?:,\s*dependencies:\s*\[([^\]]*)\])?\)', manifest)
    if targets != [('ProductCore', ''), ('ProductDemo', '"ProductCore"')]:
        raise RuntimeError('undeclared product target/dependency')
    if '.package(' in manifest or 'https:' in manifest or 'path:' in manifest:
        raise RuntimeError('undeclared dependency')
    graph = (product/'Padded.xcodeproj/project.pbxproj').read_text()
    paths_in_graph = re.findall(r'\bpath = ([^;]+);', graph)
    if sorted(paths_in_graph) != ['App/SharedViews.swift', 'App/main.swift', 'Padded.app']:
        raise RuntimeError('normal graph path closure changed')
    if re.findall(r'\brelativePath = ([^;]+);', graph) != ['.']:
        raise RuntimeError('normal package closure changed')
    if re.findall(r'isa = XCSwiftPackageProductDependency;[^}]*productName = ([^;]+);', graph) != ['ProductCore', 'ProductDemo']:
        raise RuntimeError('normal linked product closure changed')
    if 'io.padded.product' not in graph or 'PRODUCT_OWN_VIEW' in graph or 'OwnView' in graph or 'PBXShellScript' in graph or FORBIDDEN.search(graph):
        raise RuntimeError('normal graph contains forbidden/test path')
    main = (product/'App/main.swift').read_text()
    if 'CommandLine' in main or 'environment' in main or 'ProductUI()' not in main:
        raise RuntimeError('normal launch not ordinary shared composition')
    return [str(p.relative_to(product)) for p in sorted(paths)]

def check_links(text):
    if re.search(r'/(?:Network|Virtualization|ServiceManagement|OpenDirectory|Security|ScreenCaptureKit|ApplicationServices)\.framework/', text):
        raise RuntimeError('forbidden linked framework')
    if re.search(r'lib(?:vnc|ssl|crypto|gnutls|ssh)|AppleProtocol|RestrictedRFB', text, re.I):
        raise RuntimeError('undeclared transport linked')
    return True

def controls(product, runner, executable):
    import shutil
    mutated = runner.root/'scope-source-control'
    # Copy exactly owned UI paths; neither independent sibling is an input.
    for base in ['App', 'Sources/ProductCore', 'Sources/ProductDemo', 'Padded.xcodeproj']:
        shutil.copytree(product/base, mutated/base)
    shutil.copy2(product/'Package.swift', mutated/'Package.swift')
    p = mutated/'App/main.swift'; original = p.read_text(); cases = []
    for name, injection in [('helper', 'import ServiceManagement'), ('accounts', 'import OpenDirectory'),
                            ('services', 'let forbidden = "launchctl"'), ('acl', 'let forbidden = "chmod"'),
                            ('vm', 'import Virtualization'), ('unsolicited-network', 'import Network'),
                            ('sibling-import', 'import AppleProtocol')]:
        p.write_text(original+'\n'+injection+'\n')
        try:
            check_source(mutated)
        except RuntimeError as e:
            if 'forbidden source' not in str(e):
                raise
        else:
            raise RuntimeError('forbidden-source mutation escaped: '+name)
        cases.append('forbidden-source-'+name)
    p.write_text(original)
    graph = mutated/'Padded.xcodeproj/project.pbxproj'; original_graph = graph.read_text()
    graph.write_text(original_graph.replace('productName = ProductDemo;', 'productName = AppleProtocol;'))
    try:
        check_source(mutated)
    except RuntimeError as e:
        if 'linked product closure changed' not in str(e):
            raise
    else:
        raise RuntimeError('sibling link mutation escaped')
    source = runner.root/'link-control.swift'; source.write_text('import Foundation\nlet _ = 1\n')
    binary = runner.root/'link-control'
    runner.run(['/usr/bin/xcrun', 'swiftc', '-module-cache-path', runner.root/'modules', source, '-framework', 'Virtualization', '-o', binary])
    actual = runner.run(['/usr/bin/otool', '-L', binary])
    try:
        check_links(actual)
    except RuntimeError as e:
        if 'forbidden linked framework' not in str(e):
            raise
    else:
        raise RuntimeError('forbidden-link mutation escaped')
    return cases + ['sibling-link-closure', 'actual-forbidden-link-control']
