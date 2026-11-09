import AppKit
import SwiftUI
import DomainCore

final class OwnedDemoButton: NSButton { var controlID = "" }

struct DemoButton: NSViewRepresentable {
    let id: String
    let title: String
    var enabled = true
    let action: () -> Void
    final class Target: NSObject {
        var action: () -> Void
        init(_ action: @escaping () -> Void) { self.action = action }
        @objc func invoke(_ sender: NSButton) { action() }
    }
    func makeCoordinator() -> Target { Target(action) }
    func makeNSView(context: Context) -> OwnedDemoButton {
        let b = OwnedDemoButton(title: title, target: context.coordinator, action: #selector(Target.invoke(_:)))
        b.controlID = id
        b.identifier = NSUserInterfaceItemIdentifier(id); b.bezelStyle = .rounded
        return b
    }
    func updateNSView(_ b: OwnedDemoButton, context: Context) {
        b.controlID = id; b.identifier = NSUserInterfaceItemIdentifier(id)
        b.title = title; b.isEnabled = enabled; context.coordinator.action = action
    }
}

struct Overview: View {
    @ObservedObject var controller: AppController
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Synthetic domain overview").font(.title)
            Text("SYNTHETIC ONLY • No accounts, credentials or remote transport").foregroundStyle(.orange)
            Text("Account: \(controller.loading ? "loading fixtures" : controller.snapshot.accountState)")
            Text("Connection: \(controller.snapshot.connectionState)")
            Text("Operation: \(controller.snapshot.operationState)")
            if controller.loading { ProgressView("Loading synthetic fixtures — stale rows removed") }
            else if controller.snapshot.domains.isEmpty {
                Text(controller.snapshot.accountState == "invalid" ? "FIXTURE_MALFORMED — synthetic import refused" : "No synthetic domains")
            } else {
                ForEach(controller.snapshot.domains, id: \.guid) { domain in
                    DemoButton(id: "select-\(domain.guid)", title: "\(controller.snapshot.selectedGUID == domain.guid ? "✓ " : "")\(domain.displayName) · \(domain.guid)") {
                        controller.select(domain.guid)
                    }.frame(height: 30)
                }
            }
            HStack {
                DemoButton(id: "connect", title: "Connect (fake gates)", enabled: !controller.loading && controller.snapshot.selectedGUID != nil) { controller.connect() }
                    .disabled(controller.loading || controller.snapshot.selectedGUID == nil)
                DemoButton(id: "diagnostics", title: "Diagnostics") { controller.showDiagnostics() }
                DemoButton(id: "profile-standard", title: "Save standard 640×360") { controller.send("setProfile", ["id": "standard"]) }
                DemoButton(id: "profile-detail", title: "Save detail 1280×720") { controller.send("setProfile", ["id": "detail"]) }
            }.frame(height: 32)
            Text("Visible demo controls — loading a scenario resets only in-memory demonstration state.").font(.caption)
            ForEach(0..<5) { row in
                HStack {
                    ForEach(Array(SyntheticRuntime.scenarios.dropFirst(row * 3).prefix(3)), id: \.self) { id in
                        DemoButton(id: "scenario-\(id)", title: id) { controller.loadScenario(id) }
                    }
                }.frame(height: 28)
            }
            Text("Selected GUID: \(controller.snapshot.selectedGUID ?? "none")")
            Text("Saved profile: \(controller.snapshot.profileID) • generation \(controller.snapshot.generation)")
            Text(controller.snapshot.diagnostics.last ?? "Synthetic fixture ready").font(.system(.caption, design: .monospaced))
            Text("Fake gates are not authentication. Virtual display/fullscreen is not physical quality or product support.").font(.caption)
            Spacer()
        }.padding(20).frame(minWidth: 880, minHeight: 640, alignment: .topLeading)
            .background(Color(nsColor: .windowBackgroundColor))
    }
}
