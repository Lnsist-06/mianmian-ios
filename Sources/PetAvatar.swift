import SwiftUI
import UIKit
import ImageIO

// MARK: - GIF 加载（带缓存，避免每次刷新重新解帧）

final class GifCache {
    static let shared = GifCache()
    private var items: [String: UIImage] = [:]
    private let lock = NSLock()

    func image(_ name: String) -> UIImage? {
        lock.lock()
        if let hit = items[name] { lock.unlock(); return hit }
        lock.unlock()

        guard let url = Bundle.main.url(forResource: name, withExtension: "gif"),
              let data = try? Data(contentsOf: url),
              let src = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }

        let count = CGImageSourceGetCount(src)
        guard count > 0 else { return nil }

        var frames: [UIImage] = []
        var total: Double = 0

        for i in 0..<count {
            guard let cg = CGImageSourceCreateImageAtIndex(src, i, nil) else { continue }
            frames.append(UIImage(cgImage: cg))

            var delay: Double = 0.08
            if let props = CGImageSourceCopyPropertiesAtIndex(src, i, nil) as? [CFString: Any],
               let gifDict = props[kCGImagePropertyGIFDictionary] as? [CFString: Any] {
                if let d = gifDict[kCGImagePropertyGIFUnclampedDelayTime] as? Double, d > 0.01 {
                    delay = d
                } else if let d = gifDict[kCGImagePropertyGIFDelayTime] as? Double, d > 0.01 {
                    delay = d
                }
            }
            total += delay
        }

        guard !frames.isEmpty else { return nil }
        let img = UIImage.animatedImage(with: frames, duration: total)
        if let img = img {
            lock.lock()
            items[name] = img
            lock.unlock()
        }
        return img
    }
}

// MARK: - 动图视图

struct GIFView: UIViewRepresentable {
    let name: String

    func makeUIView(context: Context) -> UIImageView {
        let iv = UIImageView()
        iv.contentMode = .scaleAspectFit
        iv.clipsToBounds = true
        iv.backgroundColor = .clear
        iv.image = GifCache.shared.image(name)
        return iv
    }

    func updateUIView(_ uiView: UIImageView, context: Context) {
        if uiView.accessibilityIdentifier != name {
            uiView.image = GifCache.shared.image(name)
            uiView.accessibilityIdentifier = name
        }
    }
}

// MARK: - 她的样子：按她在电脑上的状态换动作

struct PetAvatar: View {
    /// idle / sleep / phone / music
    let act: String
    var size: CGFloat = 48

    private var gifName: String {
        switch act {
        case "sleep": return "pet_sleep"
        case "phone": return "pet_phone"
        case "music": return "pet_music"
        default:      return "pet_idle"
        }
    }

    var body: some View {
        GIFView(name: gifName)
            .frame(width: size, height: size)
            .background(
                Circle().fill(Color(red: 0.95, green: 0.62, blue: 0.68).opacity(0.10))
            )
            .clipShape(Circle())
    }
}
