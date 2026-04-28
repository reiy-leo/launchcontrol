import SwiftUI
import AppKit

struct DragLeaveDetector: NSViewRepresentable {
    let onDragLeave: () -> Void
    
    func makeNSView(context: Context) -> NSView {
        let view = DragDetectingNSView()
        view.onDragLeave = onDragLeave
        return view
    }
    
    func updateNSView(_ nsView: NSView, context: Context) {
        if let view = nsView as? DragDetectingNSView {
            view.onDragLeave = onDragLeave
        }
    }
    
    class DragDetectingNSView: NSView {
        var onDragLeave: (() -> Void)?
        private var trackingArea: NSTrackingArea?
        
        override init(frame: NSRect) {
            super.init(frame: frame)
            self.wantsLayer = true
            self.isHidden = true  // 隐藏这个视图，只用于检测
        }
        
        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }
        
        override func updateTrackingAreas() {
            super.updateTrackingAreas()
            
            // 移除旧的 tracking area
            if let area = trackingArea {
                removeTrackingArea(area)
            }
            
            // 创建新的 tracking area
            let area = NSTrackingArea(
                rect: bounds,
                options: [.mouseEnteredAndExited, .activeAlways],
                owner: self,
                userInfo: nil
            )
            addTrackingArea(area)
            trackingArea = area
        }
        
        override func mouseExited(with event: NSEvent) {
            // 检测是否是拖拽离开（鼠标按钮处于按下状态）
            if NSEvent.pressedMouseButtons != 0 {
                onDragLeave?()
            }
        }
    }
}
