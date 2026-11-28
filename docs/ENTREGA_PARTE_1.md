# PertoProf — entrega da Parte 1

A pasta estava vazia. Foi criado um projeto Flutter Android na raiz, com nome
Dart `perto_prof` e identificador Android `br.com.pertoprof.perto_prof`.
Todos os arquivos abaixo foram criados nesta etapa. Os arquivos do template
Android foram preservados, personalizando o nome PertoProf e o ícone educacional.
O teste do contador recém-gerado pelo template foi substituído pelos testes do app.

## Estrutura final e inventário

```text
lib/
  main.dart
  app.dart
  core/
    constants/app_constants.dart
    navigation/app_routes.dart
    theme/
      app_colors.dart
      app_theme.dart
      app_tokens.dart
  shared/widgets/
    brand_mark.dart
    empty_state.dart
    info_note.dart
    page_body.dart
    primary_button.dart
  features/
    onboarding/presentation/
      onboarding_screen.dart
      widgets/learning_scene.dart
    profile/
      domain/user_role.dart
      presentation/
        role_selection_screen.dart
        registration_preview_screen.dart
        widgets/role_selection_card.dart
    home/
      domain/teacher_preview.dart
      data/demo_teachers.dart
      presentation/
        home_screen.dart
        widgets/teacher_card.dart
test/
  app_test.dart
  demo_teachers_test.dart
scripts/flutter.ps1
docs/
  ENTREGA_PARTE_1.md
  previews/
    onboarding.png
    perfil.png
    cadastro-previa.png
    home.png
    home-professores.png
android/
  app/build.gradle.kts
  app/src/main/AndroidManifest.xml
  app/src/main/kotlin/br/com/pertoprof/perto_prof/MainActivity.kt
  app/src/main/res/
    drawable/brand_foreground.xml
    mipmap-anydpi/ic_pertoprof.xml
    mipmap-anydpi-v26/ic_pertoprof.xml
    values/colors.xml
    ... recursos de inicialização do template
  ... Gradle, wrapper e manifests debug/profile do template
pubspec.yaml
pubspec.lock
analysis_options.yaml
.gitignore
.metadata
README.md
```

`.metadata` e `pubspec.lock` devem acompanhar o projeto. Arquivos locais de IDE,
`android/local.properties`, `.dart_tool`, `build` e `.tools` são gerados/ignorados.

## Implementação

- Material Design 3 com ThemeData/ColorScheme. Cores, estilos tipográficos,
  bordas, espaçamento, sombras e animação centralizados em `core/theme`.
- Onboarding com marca, símbolo educacional e ilustração nativa Flutter de
  aprendizado/localização/conexão. As duas ações abrem a seleção de perfil.
- Cartões de perfil com ícone, descrição, borda, marca e texto de seleção,
  além de semântica acessível. A escolha inicial acompanha a ação de origem.
  Sem seleção, o botão continuar fica desabilitado.
- Prévia do cadastro identifica a Parte 2 e informa que nenhuma conta foi criada.
- Home com saudação, pesquisa, categorias Matemática, Física, Português, Inglês
  e Redação, além de três professores fictícios. Formação, preço e nota são
  explicitamente demonstrativos; não há selo de pessoa verificada.
- Pesquisa local tolerante a acentos/caixa/espaços, combinada com categoria.
  Estado vazio e ação para limpar filtros.
- Modais de filtros/localização e abas Início, Favoritos, Aulas e Perfil.
  Funções futuras têm mensagens honestas. A aba Perfil permite escolher perfil.
- Rotas nomeadas `/`, `/perfil`, `/cadastro` e `/inicio`.
- SafeArea, rolagem, largura confortável em tablets, texto ampliado e controles
  Material com feedback/foco. Barra superior cresce com o texto. Animação de
  seleção respeita a preferência por reduzir animações.
- Ícone Android vetorial/adaptativo e nome PertoProf no launcher.

Não há autenticação, persistência, API, Firebase, banco, agendamento, localização
ou avaliações reais. A seleção de perfil vive em memória e não cria sessão.
As únicas dependências são SDK Flutter, traduções oficiais, testes e lints.

## Ambiente e comandos

Flutter/Dart não estavam no PATH. Foi extraído um ZIP local já baixado para
`.tools/flutter`: Flutter 3.47.7 stable e Dart 3.13.5. O snapshot da ferramenta
foi reconstruído offline; uma chamada inválida `$git` em
`.tools/flutter/bin/internal/shared.bat` foi corrigida para `git`. Essa adaptação
ficou restrita ao SDK local ignorado, sem modificar o framework da aplicação.

O download por PowerShell falhou por restrição de rede. Os pacotes do
`.pub-preload-cache` do SDK foram importados para `.tools/pub-cache`. O wrapper
`scripts/flutter.ps1` usa esses caminhos sem alterar o ambiente global.

| Comando | Resultado |
| --- | --- |
| `flutter --version` | Flutter 3.47.7 / Dart 3.13.5 |
| `flutter create --no-pub --project-name perto_prof --org br.com.pertoprof --platforms android .` | Estrutura Android criada |
| `flutter pub get --offline` | Dependências resolvidas e lockfile gerado |
| `dart format .` | 24 arquivos Dart formatados |
| `flutter analyze --no-pub` | Sem problemas |
| `flutter test --no-pub` | 18 testes aprovados |
| `flutter test --no-pub --dart-define=CAPTURE=true` | 19 testes aprovados incluindo exportação de prévias |
| `flutter doctor` | Flutter disponível; Android SDK ausente; rede bloqueada |
| `flutter devices --device-timeout 5` | Windows e Chrome; nenhum Android |
| `flutter emulators` | Nenhuma fonte de emulador disponível |

Os comandos Flutter foram executados via wrapper local; o formatter usou
`.tools/flutter/bin/cache/dart-sdk/bin/dart.exe`. As versões transitivas do
lockfile respeitam as restrições do SDK instalado.

Foram corrigidos um fechamento de bloco na ilustração, o descarte de um recurso
semântico no teste e truncamentos de título/rótulo com texto ampliado. Os testes
carregam Roboto e Material Icons do próprio SDK para conferir métricas reais.

A validação cobre navegação dos dois perfis, troca de seleção, retorno,
pesquisa/categorias, limpeza, abas, modais, áreas de toque Android e nomes
acessíveis dos controles. As quatro telas foram verificadas em 320×568,
390×844 e 800×1280 dp com escalas 1×, 2× e 3×, verificando overflow e textos
truncados. A pesquisa foi testada com teclado simulado em 320×568 dp. As prévias
foram revisadas visualmente pela engine de testes Flutter.

## Pendências e Parte 2

Não foi possível compilar um APK ou executar no Android: faltam Android SDK,
ferramentas Android, Java no PATH e um emulador. Downloads estão bloqueados.
Não houve teste manual com TalkBack ou aparelho físico. As prévias são imagens
de testes Flutter, não capturas de dispositivo.

O README descreve como instalar os componentes, configurar o SDK Flutter no
Android Studio, aceitar licenças, criar um AVD e executar `lib/main.dart`.
Depois disso, ainda é necessário confirmar a compilação Android e revisar
teclado e barras do sistema em dispositivo. A configuração Gradle gerada pelo
Flutter foi mantida, mas sua compilação Android ainda não pôde ser confirmada.

A Parte 2 começa em `features/profile/presentation/registration_preview_screen.dart`,
usando `UserRole` para diferenciar aluno e professor. Cadastro, validação e
persistência dependerão do escopo da próxima etapa. O catálogo demonstrativo
está concentrado em `features/home/data/demo_teachers.dart` para substituição
futura. A Parte 2 não foi iniciada.
