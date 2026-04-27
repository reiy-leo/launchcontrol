import SwiftUI

struct KeyboardShortcutsView: View {
    let onClose: () -> Void
    
    private let shortcuts: [(key: String, modifier: String, description: String)] = [
        ("Space", "⌘", L("shortcuts.toggle_launchpad")),
        ("Q", "⌘", L("shortcuts.quit")),
        ("F", "⌘", L("shortcuts.focus_search")),
        ("←", "", L("shortcuts.prev_page")),
        ("→", "", L("shortcuts.next_page")),
        ("Option + Drag", "", L("shortcuts.create_folder")),
        ("Drag", "", L("shortcuts.reorder"))
    ]
    
    var body: some View {
        VStack(spacing: 0) {
            // 标题栏
            HStack {
                Text(L("menubar.keyboard_shortcuts"))
                    .font(.headline)
                    .foregroundStyle(.primary)
                Spacer()
                Button {
                    onClose()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                        .font(.title3)
                }
                .buttonStyle(.plain)
                .help("关闭")
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(Color(NSColor.windowBackgroundColor))
            
            Divider()
            
            // 快捷键列表
            List {
                ForEach(shortcuts, id: \.description) { shortcut in
                    HStack(spacing: 12) {
                        // 快捷键标签
                        HStack(spacing: 4) {
                            if !shortcut.modifier.isEmpty {
                                Text(shortcut.modifier)
                                    .font(.system(size: 12, weight: .medium))
                            }
                            Text(shortcut.key)
                                .font(.system(size: 12, weight: .medium))
                        }
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color(NSColor.controlBackgroundColor))
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                        
                        Spacer()
                        
                        Text(shortcut.description)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
            .listStyle(.inset)
            .background(Color(NSColor.windowBackgroundColor))
        }
        .frame(width: 400, height: 300)
        .background(Color(NSColor.windowBackgroundColor))
    }
}
