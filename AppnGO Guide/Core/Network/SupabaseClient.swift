import Foundation
import Supabase

let supabase: SupabaseClient = {
    guard let url = URL(string: AppConfig.supabaseURL) else {
        fatalError("Invalid SUPABASE_URL: '\(AppConfig.supabaseURL)'")
    }
    return SupabaseClient(
        supabaseURL: url,
        supabaseKey: AppConfig.supabaseAnonKey,
        options: SupabaseClientOptions(
            auth: .init(emitLocalSessionAsInitialSession: true)
        )
    )
}()
