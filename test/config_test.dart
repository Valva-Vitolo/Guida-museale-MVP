import 'package:flutter_test/flutter_test.dart';
import 'package:guida_museale/config.dart';

void main() {
  test('chiaviMancanti elenca le chiavi vuote', () {
    const c = AppConfig(
      supabaseUrl: 'https://x.supabase.co',
      supabaseAnonKey: '',
      groqApiKey: '',
    );
    expect(c.chiaviMancanti, ['SUPABASE_ANON_KEY', 'GROQ_API_KEY']);
  });

  test('nessuna chiave mancante se tutte presenti', () {
    const c = AppConfig(supabaseUrl: 'u', supabaseAnonKey: 'a', groqApiKey: 'g');
    expect(c.chiaviMancanti, isEmpty);
  });

  test('una chiave fatta solo di spazi conta come mancante', () {
    const c = AppConfig(supabaseUrl: '  ', supabaseAnonKey: 'a', groqApiKey: 'g');
    expect(c.chiaviMancanti, ['SUPABASE_URL']);
  });
}
