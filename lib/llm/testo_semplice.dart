// I prompt chiedono testo semplice, ma l'LLM a volte usa lo stesso grassetto e corsivo
// Markdown, che nell'app comparirebbe come asterischi.
final _grassetto = RegExp(r'(\*\*|__)(.+?)\1');
final _corsivo = RegExp(r'(?<![\w*])\*(?!\s)(.+?)(?<!\s)\*(?![\w*])');
final _codice = RegExp(r'`([^`]+)`');

/// Toglie da un testo dell'LLM grassetto, corsivo e codice Markdown.
String senzaMarkdown(String testo) => testo
    .replaceAllMapped(_grassetto, (m) => m[2]!)
    .replaceAllMapped(_corsivo, (m) => m[1]!)
    .replaceAllMapped(_codice, (m) => m[1]!);
