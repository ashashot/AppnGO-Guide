import Foundation

enum AppConfig {
    static let supabaseURL: String = {
        let host = requireInfoString("SUPABASE_URL_HOST")
        return "https://\(host)"
    }()

    static let supabaseAnonKey: String = requireInfoString("SUPABASE_ANON_KEY")

    static func storageRenderURL(path: String, width: Int, height: Int, quality: Int) -> URL? {
        URL(string: "\(supabaseURL)/storage/v1/render/image/public/\(path)?width=\(width)&height=\(height)&quality=\(quality)")
    }

    static func storageObjectURL(path: String) -> URL? {
        URL(string: "\(supabaseURL)/storage/v1/object/public/\(path)")
    }

    private static func requireInfoString(_ key: String) -> String {
        guard let value = Bundle.main.infoDictionary?[key] as? String, !value.isEmpty else {
            fatalError("""
            Missing Info.plist key `\(key)`.
            Wire up Config.xcconfig in Xcode:
              1. Drag Config.xcconfig into the project (Add to project, NOT to target).
              2. Project → Info → Configurations → set Debug & Release base config to Config.
              3. Clean build folder (⇧⌘K) and rebuild.
            """)
        }
        return value
    }
}
