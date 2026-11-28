/// Salva o arquivo .ics: na Web baixa o arquivo pelo navegador; nas demais
/// plataformas devolve `false` (a tela oferece copiar o conteúdo).
library;

export 'ics_export_stub.dart'
    if (dart.library.js_interop) 'ics_export_web.dart';
