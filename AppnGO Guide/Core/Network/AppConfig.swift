import Foundation

enum AppConfig {
    static var supabaseURL: String {
        Bundle.main.infoDictionary?["SUPABASE_URL"] as? String
            ?? "https://ddgjptloolrnxbaichjh.supabase.co"
    }
    static var supabaseAnonKey: String {
        Bundle.main.infoDictionary?["SUPABASE_ANON_KEY"] as? String
            ?? "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRkZ2pwdGxvb2xybnhiYWljaGpoIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzg2MjcwNzIsImV4cCI6MjA5NDIwMzA3Mn0.DX2X9tfzdrJr-sqBOya85R7AySEOIolX1cSBH16grJA"
    }
}
