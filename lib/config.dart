/// Chiavi e indirizzi dei servizi esterni.
///
/// I valori arrivano da `config.json` tramite
/// `flutter run --dart-define-from-file=config.json`.
class AppConfig {
  final String supabaseUrl;
  final String supabaseAnonKey;
  final String groqApiKey;

  const AppConfig({
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    required this.groqApiKey,
  });

  factory AppConfig.fromEnvironment() => const AppConfig(
        supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
        supabaseAnonKey: String.fromEnvironment('SUPABASE_ANON_KEY'),
        groqApiKey: String.fromEnvironment('GROQ_API_KEY'),
      );

  /// Nomi delle chiavi vuote, nell'ordine in cui compaiono in `config.json`.
  List<String> get chiaviMancanti => [
        if (supabaseUrl.trim().isEmpty) 'SUPABASE_URL',
        if (supabaseAnonKey.trim().isEmpty) 'SUPABASE_ANON_KEY',
        if (groqApiKey.trim().isEmpty) 'GROQ_API_KEY',
      ];
}
