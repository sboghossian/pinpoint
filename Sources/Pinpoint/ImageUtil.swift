import AppKit

enum ImageUtil {
    static func pngData(_ cg: CGImage) -> Data? {
        let rep = NSBitmapImageRep(cgImage: cg)
        rep.size = NSSize(width: cg.width, height: cg.height)
        return rep.representation(using: .png, properties: [:])
    }

    static func base64PNG(_ cg: CGImage) -> String {
        pngData(cg)?.base64EncodedString() ?? ""
    }
}
