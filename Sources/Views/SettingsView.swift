import SwiftUI
import ServiceManagement

struct SettingsView: View {
    let onClose: () -> Void

    @State private var launchAtLogin: Bool = false
    @State private var showMenuBarIcon: Bool = true

    var body: some View {
        VStack(spacing: 0) {
            // 标题栏
            HStack {
                Text(L("settings.title"))
                    .font(.headline)
                    .foregroundStyle(.primary)
                Spacer()
                Button { onClose() } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                        .font(.title3)
                }
                .buttonStyle(.plain)
                .help(L("edit.done"))
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(Color(NSColor.windowBackgroundColor))

            Divider()

            // 设置内容
            List {
                Toggle(L("menubar.launch_at_login"), isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, _ in
                        toggleLaunchAtLogin()
                    }

                Toggle(L("settings.show_menu_bar_icon"), isOn: $showMenuBarIcon)
            }
            .listStyle(.inset)
        }
        .frame(width: 400, height: 200)
        .background(Color(NSColor.windowBackgroundColor))
        .onAppear {
            launchAtLogin = isLaunchAtLoginEnabled()
        }
    }

    private func isLaunchAtLoginEnabled() -> Bool {
        let service = SMAppService.mainApp
        return service.status == .enabled
    }

    private func toggleLaunchAtLogin() {
        let service = SMAppService.mainApp
        do {
            if launchAtLogin {
                try service.register()
            } else {
                try service.unregister()
            }
        } catch {
            print("Failed to toggle launch at login: \(error)")
        }
    }
}
