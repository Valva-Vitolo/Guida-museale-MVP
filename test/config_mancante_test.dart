import 'package:flutter_test/flutter_test.dart';
import 'package:guida_museale/main.dart';

void main() {
  testWidgets('elenca le chiavi mancanti invece di avviare l\'app', (tester) async {
    await tester.pumpWidget(
      const ConfigMancanteApp(chiavi: ['SUPABASE_ANON_KEY', 'GROQ_API_KEY']),
    );

    expect(find.textContaining('Configurazione mancante'), findsOneWidget);
    expect(find.textContaining('SUPABASE_ANON_KEY'), findsOneWidget);
    expect(find.textContaining('GROQ_API_KEY'), findsOneWidget);
    expect(find.textContaining('config.json'), findsWidgets);
  });
}
