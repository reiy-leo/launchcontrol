import SwiftUI

struct AboutView: View {
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            // 应用图标
            if let icon = NSImage(named: "AppIcon") {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 64, height: 64)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }

            // 应用名称 + 版本
            VStack(spacing: 2) {
                Text("LaunchControl")
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text("Version 0.0.1")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Divider()

            // 作者
            Text("Author: Reigh")
                .font(.subheadline)
                .foregroundStyle(.primary)

            // GitHub 地址
            Link(destination: URL(string: "https://github.com/reighlee/launchcontrol")!) {
                Text("github.com/reighlee/launchcontrol")
                    .font(.subheadline)
                    .foregroundStyle(.blue)
            }

            // License
            Text("License: MIT")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Spacer()

            // 关闭按钮
            Button("Close", action: onClose)
                .keyboardShortcut(.cancelAction)
                .padding(.bottom, 12)
        }
        .padding(.top, 20)
        .frame(width: 360, height: 260)
        .background(Color(NSColor.windowBackgroundColor))
    }
}
