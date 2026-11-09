"""Negative source strings, never executed APIs or secret-shaped test values."""


def check_scanner(scan, scope):
    negatives = {
        'account': 'import Foundation\nlet x = ODSession()',
        'credential': 'import Security',
        'service': 'let x = SMJobBless()',
        'helper': 'let x = SMAppService()',
        'permission': 'let x = AXIsProcessTrusted()',
        'eventCapture': 'let x = CGEventCreateTap()',
        'vm': 'import Virtualization',
        'endpoint': 'let x = URLSession.shared',
        'clipboard': 'let x = NSPasteboard.general',
        'realKey': 'override func keyDown() {}',
        'unknown-import': 'import UnknownPackage',
        'bypass': 'let x = NSClassFromString("Unreviewed")',
        'dependency': 'let p = .package(url: "synthetic-not-a-live-address")'
    }
    checked = []
    for family, text in negatives.items():
        assert scan('App/Negative.swift', text, scope), family
        checked.append(family)
    for path, text in [('App/Negative.py', 'import socket'), ('App/Negative.py', 'import subprocess\nsubprocess.run([])'),
                       ('App/Negative.py', 'import os\nos.system("symbolic")'), ('scripts/negative.sh', 'eval symbolic'),
                       ('App/Negative.plist', '<key>NSCameraUsageDescription</key>'),
                       ('Project.pbxproj', 'isa = PBXShellScriptBuildPhase;')]:
        assert scan(path, text, scope), path
        checked.append(path)
    assert not scan('App/Positive.swift', 'import AppKit\nimport DomainCore\nlet s = "SYNTHETIC ONLY"', scope)
    return checked
