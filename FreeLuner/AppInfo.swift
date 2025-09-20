import Foundation
import AppKit

struct AppInfo: Identifiable, Equatable, Hashable {
    let name: String
    let icon: NSImage
    let url: URL

    // 使用应用路径作为稳定唯一标识
    var id: String { url.path }

    static func == (lhs: AppInfo, rhs: AppInfo) -> Bool {
        lhs.url == rhs.url
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(url.path)
    }

    // MARK: - 创建 AppInfo
    static func from(url: URL) -> AppInfo {
        let name = localizedAppName(for: url)
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        return AppInfo(name: name, icon: icon, url: url)
    }

    // MARK: - 获取本地化应用名
    private static func localizedAppName(for url: URL) -> String {
        // 方法1: 优先使用 NSFileManager 获取显示名称
        let displayName = FileManager.default.displayName(atPath: url.path)
        if !displayName.isEmpty && displayName != url.lastPathComponent {
            return displayName
        }
        
        guard let bundle = Bundle(url: url) else {
            return url.deletingPathExtension().lastPathComponent
        }
        
        // 方法2: 尝试从本地化信息字典获取应用名称
        if let localizedInfo = bundle.localizedInfoDictionary {
            // 优先取本地化显示名
            if let displayName = localizedInfo["CFBundleDisplayName"] as? String, !displayName.isEmpty {
                return displayName
            }
            
            // 再取本地化 bundle 名
            if let bundleName = localizedInfo["CFBundleName"] as? String, !bundleName.isEmpty {
                return bundleName
            }
        }
        
        // 方法3: 尝试从特定语言的本地化资源获取
        let preferredLanguages = Locale.preferredLanguages
        for language in preferredLanguages {
            if let localizedPath = bundle.path(forResource: "InfoPlist", ofType: "strings", inDirectory: nil, forLocalization: language),
               let localizedDict = NSDictionary(contentsOfFile: localizedPath) {
                
                if let displayName = localizedDict["CFBundleDisplayName"] as? String, !displayName.isEmpty {
                    return displayName
                }
                if let bundleName = localizedDict["CFBundleName"] as? String, !bundleName.isEmpty {
                    return bundleName
                }
            }
        }
        
        // 方法4: 检查是否允许混合本地化，从主 Info.plist 获取
        let allowMixedLocalizations = bundle.object(forInfoDictionaryKey: "CFBundleAllowMixedLocalizations") as? Bool ?? false
        if allowMixedLocalizations {
            // 优先取本地化显示名
            if let displayName = bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String, !displayName.isEmpty {
                return displayName
            }
            
            // 再取默认 bundle 名
            if let bundleName = bundle.object(forInfoDictionaryKey: "CFBundleName") as? String, !bundleName.isEmpty {
                return bundleName
            }
        }
        
        // 最后回退到文件名
        return url.deletingPathExtension().lastPathComponent
    }
}
