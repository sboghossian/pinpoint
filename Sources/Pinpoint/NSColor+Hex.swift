import AppKit

extension NSColor {
    convenience init(hex: String) {
        let h = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        let int = UInt64(h, radix: 16) ?? 0
        self.init(srgbRed: CGFloat((int >> 16) & 0xff) / 255,
                  green:   CGFloat((int >> 8)  & 0xff) / 255,
                  blue:    CGFloat(int & 0xff) / 255,
                  alpha:   1)
    }
}
