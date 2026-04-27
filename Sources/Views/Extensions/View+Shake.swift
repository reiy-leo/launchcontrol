import SwiftUI

extension View {
    func shakeEffect(amount: CGFloat = 5, isActive: Bool) -> some View {
        modifier(ShakeEffect(amount: amount, isActive: isActive))
    }
}

struct ShakeEffect: ViewModifier {
    let amount: CGFloat
    let isActive: Bool
    
    func body(content: Content) -> some View {
        content
            .offset(x: isActive ? shakeOffset : 0)
            .animation(shakeAnimation, value: isActive)
    }
    
    private var shakeOffset: CGFloat {
        let offset = amount * (CGFloat.random(in: -1...1))
        return offset
    }
    
    private var shakeAnimation: Animation {
        Animation.linear(duration: 0.05)
            .repeatCount(4)
    }
}