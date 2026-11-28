# PertoProf — Parte 2: autenticação e perfis

## Situação da integração

Implementação com Firebase Authentication, Firestore e Riverpod, conectada ao projeto real `pertoprof`. A Parte 1 foi preservada; os resultados de busca continuam explicitamente demonstrativos. Não foram criadas coleções de agendamentos ou avaliações.

Configuração concluída em 15/10/2026 após autorização expressa do usuário para cadastrar os apps, substituir a configuração local e publicar as regras. Nenhum usuário de teste foi criado no Firebase remoto.

| Item | Resultado |
|---|---|
| Projeto solicitado | `pertoprof`, nome PERTOprof, número `649577445266` |
| Authentication | E-mail/senha habilitado; senha obrigatória |
| Domínio de desenvolvimento | `localhost` já autorizado |
| Firestore | `(default)`, edição Standard, região `nam5` |
| App Android | PertoProf Android, pacote `br.com.pertoprof.perto_prof`, ID `1:649577445266:android:88b3b9f2cee8d30858734b` |
| App Web | PertoProf Web, ID `1:649577445266:web:214c322cf93dd10058734b` |
| Configuração local | `firebase_options.dart`, `google-services.json`, `firebase.json` e `.firebaserc` usam `pertoprof` |
| Regras deste trabalho | **Publicadas**, com compilação remota aprovada e conteúdo ativo igual ao arquivo local testado |
| Configuração anterior | Apontava para `licor-dos-primo`; cópias locais de referência em `.tools/firebase-before-configuration/` |
| Regras anteriores | Negavam toda leitura e escrita; cópia de referência em `.tools/previous-pertoprof-rules.json` |

O FlutterFire CLI `1.4.1` gerou os arquivos oficiais com `--project=pertoprof --platforms=android,web`, reutilizando os dois apps cadastrados. O bootstrap recusa inicializar produção com outro projeto. Não foi criado um segundo projeto Firebase.

Foi executado `npx -y firebase-tools@latest deploy --only firestore:rules --project pertoprof --non-interactive`, precedido por `--dry-run`. A versão ativa é `projects/pertoprof/rulesets/dbf2516c-133c-46b1-9459-c904fe03039a`, verificada em `2026-10-15T05:51:44.354Z`. SHA-256 do conteúdo normalizado: `7ea6c2817911efc7b3bce60b642cc99211f984001081ecd69af91ee85ce8a077`. O relatório local fica em `.tools/firebase-deployment-verification.json`. Nenhum dado ou índice foi excluído, e nenhum site foi publicado.

## Skills e documentação consultadas

`skills-lock.json` confirma a origem `firebase/agent-skills`. Foram lidas as skills existentes em `.agents/skills/`: `firebase-auth-basics`, `firebase-firestore`, `firestore-rules-creation` e, para as orientações de configuração, `firebase-basics`. Foram usadas as referências Flutter de Authentication e Firestore Standard e as orientações sobre dados privados e públicos. O subagente especializado `firestore-rules-author` não está instalado; as regras foram escritas seguindo a alternativa direta prevista pela skill.

Referências oficiais: [configuração Flutter](https://firebase.google.com/docs/flutter/setup), [e-mail/senha](https://firebase.google.com/docs/auth/flutter/password-auth), [verificação de e-mail e sessões](https://firebase.google.com/docs/auth/flutter/manage-users), [regras](https://firebase.google.com/docs/firestore/security/rules-conditions) e [emuladores](https://firebase.google.com/docs/emulator-suite/install_and_configure). O plugin Android Google Services foi atualizado para `4.5.0`, versão consultada no [Google Maven](https://dl.google.com/dl/android/maven2/com/google/gms/google-services/maven-metadata.xml).

## Fluxos implementados

- Boas-vindas → escolha de perfil → cadastro de aluno ou cadastro de professor em duas etapas.
- Login existente, senha visível/oculta, recuperação de senha e resposta que não revela existência de conta.
- Confirmação e reenvio de verificação; recarregamento do usuário e renovação do token antes de liberar acesso.
- Sessão mantida pelo SDK Firebase. Perfil e tipo carregados do Firestore; argumentos de navegação não autorizam acesso.
- Edição dos dados de aluno e professor, avatar com iniciais, mensagens de erro/sucesso e logout com remoção das rotas anteriores.
- Recuperação de cadastro interrompido: a conta Auth é preservada; ao retornar com o mesmo acesso, completa-se o perfil com o mesmo UID. Nenhuma senha é persistida no Firestore ou pelo código do aplicativo.
- Um erro de leitura de perfil exibe tentativa novamente e saída; não é interpretado como ausência de cadastro.

O cadastro de professor usa transação para gravar `users/{uid}` e `teachers/{uid}` juntos. As escritas são idempotentes: repetir a conclusão não altera um perfil já concluído nem duplica contas. Se o envio de e-mail falhar depois da gravação, o perfil continua salvo e a tela de verificação permite reenviar.

## Modelagem e proteção

`users/{uid}` contém `uid`, `fullName`, `email`, `role`, `city`, `state`, `createdAt`, `updatedAt`, além de `termsVersion` e `termsAcceptedAt` para registrar o consentimento. Somente o dono lê o documento; listagem e exclusão pelo cliente são negadas. UID, e-mail, tipo, data de criação e consentimento são imutáveis.

`teachers/{uid}` contém os dados profissionais solicitados e `publicName`, necessário para exibir um nome sem acessar o documento privado. `ratingAverage` e `ratingCount` começam em zero. O cliente não pode alterar essas estatísticas, nem por incremento; um futuro backend confiável deverá gerenciá-las.

O perfil profissional pode ser lido por membros autenticados com e-mail verificado; o próprio professor pode lê-lo antes da verificação para concluir o cadastro. Listagens futuras devem usar `limit(50)` ou menor. A busca real está fora desta etapa. Não há acesso anônimo ao Firestore.

As regras usam negação por padrão, esquema fechado, validadores em criação e edição, limites de tamanho, checagem de cada elemento da lista de matérias, enums de modalidade/UF/tipo, preço entre R$ 0,01 e R$ 10.000,00 e timestamps do servidor. Alterações de cidade e estado do professor são atômicas entre os dois documentos. Campos privados não são copiados para `teachers`.

Avaliação adversarial: tentativas de leitura cruzada de usuários, consultas públicas, criação/edição de outro UID, troca de tipo, injeção de senha/e-mail em campos não previstos, omissão de campos, tipos inválidos, listas malformadas, textos excessivos, datas falsas, preço inválido, mudanças em avaliações e acesso a subcoleções/coleções não previstas são negadas. Casos executáveis estão em `test_rules/firestore.test.cjs`.

Aviso exigido pela skill: "I've set up prototype Security Rules to keep the data in Firestore safe. They are designed to be secure for owner-only private profiles, validated professional profiles, immutable identities and server-controlled rating statistics. However, you should review and verify them before broadly sharing your app. If you'd like, I can help you harden these rules."

## Execução no Brave

Com a configuração concluída:

```powershell
flutter pub get
flutter run -d web-server --web-port 8080
```

Abra `http://localhost:8080` no Brave. Não é necessário Google Chrome nem Android Studio para esse fluxo.

Neste workspace há também um SDK local:

```powershell
.\scripts\flutter.ps1 run -d web-server --web-port 8080
```

Teste com uma conta sua: cadastre aluno, aceite os termos, abra o link recebido, clique em **Já verifiquei meu e-mail**, edite o perfil, recarregue, saia e entre novamente. Repita com outro e-mail para professor, incluindo dados profissionais. O tipo da conta não pode ser alterado após sua criação. Na recuperação, confira caixa de entrada e spam.

## Testar sem produção

Instale as dependências locais com `npm ci`. O emulador Firestore exige Java 21. Foi preparado um JRE portátil em `.tools/java21`, ignorado pelo versionamento; o script o usa se Java não estiver no PATH.

Terminal 1:

```powershell
.\scripts\emulators.ps1
```

Terminal 2:

```powershell
.\scripts\flutter.ps1 run -d web-server --web-port 8080 --dart-define=USE_FIREBASE_EMULATORS=true
```

Esse modo inicializa um app nomeado `demo-pertoprof` e conecta os SDKs a Auth `127.0.0.1:9099` e Firestore `127.0.0.1:8085`. Ele funciona mesmo antes de registrar apps de produção. UI dos emuladores: `http://127.0.0.1:4000`. Links de verificação/recuperação são apresentados pelo emulador de Auth, sem enviar e-mails reais. No emulador Android, use também `--dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2`.

Testes:

```powershell
flutter pub get
dart format .
flutter analyze
flutter test
.\scripts\emulators.ps1 -TestRules
.\scripts\flutter.ps1 build web --debug --dart-define=USE_FIREBASE_EMULATORS=true --no-web-resources-cdn
.\scripts\emulators.ps1 -TestBrave
```

O teste Brave usa o executável instalado em `C:/Program Files/BraveSoftware/Brave-Browser/Application/brave.exe`; para outro caminho, defina `BRAVE_PATH`. Ele utiliza somente emuladores. Nenhum usuário de teste é criado no Firebase remoto.

Use `localhost` e o build `--debug` nos testes Web com emuladores: o FlutterFire restaura a configuração do Auth emulado antes de restaurar a sessão nesse modo. A build release com emulador não é adequada para esse teste de recarga. Essa restrição não se aplica ao Firebase de produção.

## Resultados de validação

- `flutter pub get`: concluído; dependências registradas em `pubspec.lock`.
- `dart format .`: concluído, 51 arquivos Dart verificados.
- `flutter analyze`: nenhuma ocorrência.
- `flutter test`: **52 testes aprovados**, incluindo os testes preservados da Parte 1, falha de verificação e bloqueio de operações concorrentes.
- Firebase Emulator Suite: **16 testes de regras aprovados** no projeto fictício `demo-pertoprof`.
- `flutter build web` com os parâmetros de emulador e recursos locais: builds release e debug concluídos; o teste de recarga usa debug, conforme explicado acima.
- Teste Brave com os SDKs reais e emuladores: **aprovado**. Executou cadastro de aluno, envio e aplicação de verificação, restauração da sessão, edição e recarga do perfil, logout, solicitação de recuperação de senha e novo login. O cadastro de professor foi validado em testes Flutter e sua gravação conjunta em testes das regras no emulador.
- Após a configuração real: `flutter pub get`, `dart format .` (51 arquivos, nenhuma alteração), `flutter analyze --no-pub` e `flutter test --no-pub` concluídos novamente; **52 testes aprovados** e análise sem ocorrências.
- Build com configuração real: `flutter build web --debug --no-web-resources-cdn --no-pub` concluído, sem a flag de emuladores.
- Brave com o Firebase real: **inicialização, tela de login e validação de formulário aprovadas**, sem erros JavaScript. Essa verificação não submeteu credenciais nem criou usuários em produção; os fluxos completos de cadastro/login foram testados nos emuladores. Captura em `docs/previews/parte2-login-firebase-real-brave.png`.
- APK Android: não validado, pois o Android SDK não está instalado.

## Configurações concluídas e pendências

Concluído: registro dos apps Android e Web, geração oficial dos arquivos de configuração, definição do projeto padrão e publicação somente das regras. A configuração existente de Authentication foi preservada. Os índices remotos não foram publicados nem substituídos.

Para reconfigurar no futuro com o SDK local, use `scripts/flutterfire.ps1`: a opção `-Install` instala a CLI no cache `.tools/pub-cache`; os demais argumentos são repassados ao FlutterFire. O script não altera o PATH ou o Git globalmente. Exemplo para estes apps já cadastrados:

```powershell
.\scripts\flutterfire.ps1 configure --project=pertoprof --platforms=android,web --android-package-name=br.com.pertoprof.perto_prof --web-app-id=1:649577445266:web:214c322cf93dd10058734b --yes
```

Pendências antes de disponibilizar o serviço ao público:

1. Revisar os termos de desenvolvimento e preencher identificação do controlador/canal de atendimento e política de retenção. O aceite vem desmarcado.
2. Android: o ambiente não possui Android SDK; a geração do APK não foi validada. Permissão de internet, package name, plugin Google Services e `minSdk` nunca inferior a 23 foram preparados, preservando os demais ajustes do projeto.

Authentication e Firestore estão ativos; não há configuração manual pendente identificada para usar cadastro e login no Brave.

## Verificar usuários e perfis no Console

Selecione [PERTOprof](https://console.firebase.google.com/project/pertoprof/overview). Em **Authentication → Users**, confira o usuário e seu UID. Em **Firestore Database → Data**, confira `users/{mesmo UID}` e, para professor, `teachers/{mesmo UID}`. Senhas não aparecem nos documentos. Em **Firestore Database → Rules**, confira as regras publicadas; elas correspondem ao arquivo `firestore.rules` deste projeto. Os apps estão em **Configurações do projeto → Geral → Seus aplicativos**.

## Arquivos criados

- `lib/core/errors/app_failure.dart`
- `lib/core/services/firebase_bootstrap.dart`
- `lib/core/services/startup_error_app.dart`
- `lib/core/validation/form_validators.dart`
- `lib/features/auth/application/auth_providers.dart`
- `lib/features/auth/data/auth_repository.dart`
- `lib/features/auth/domain/auth_identity.dart`
- `lib/features/auth/presentation/login_screen.dart`
- `lib/features/auth/presentation/reset_password_screen.dart`
- `lib/features/auth/presentation/session_gate.dart`
- `lib/features/auth/presentation/verify_email_screen.dart`
- `lib/features/auth/presentation/widgets/auth_feedback.dart`
- `lib/features/auth/presentation/widgets/password_field.dart`
- `lib/features/profile/data/profile_repository.dart`
- `lib/features/profile/domain/profile_draft.dart`
- `lib/features/profile/domain/teacher_profile.dart`
- `lib/features/profile/domain/user_profile.dart`
- `lib/features/profile/presentation/profile_form_screen.dart`
- `lib/shared/widgets/form_field_label.dart`
- `firestore.rules`
- `firestore.indexes.json`
- `firebase.emulators.json`
- `package.json` e `package-lock.json`
- `scripts/emulators.ps1`
- `scripts/flutterfire.ps1`
- `.firebaserc`
- `test/support/fakes.dart`
- `test/auth_controller_test.dart`
- `test/auth_navigation_test.dart`
- `test/form_validators_test.dart`
- `test/profile_repository_test.dart`
- `test_rules/firestore.test.cjs`
- `test_web/brave.test.cjs`
- `docs/ENTREGA_PARTE_2.md`
- `docs/previews/parte2-perfil-brave.png` (captura real do teste Brave com emuladores)
- `docs/previews/parte2-login-firebase-real-brave.png` (login no Brave com configuração Firebase real)

## Arquivos modificados

- `.gitignore`, `analysis_options.yaml`, `pubspec.yaml`, `pubspec.lock`, `firebase.json`, `README.md`
- `lib/main.dart`, `lib/app.dart`, `lib/core/navigation/app_routes.dart`, `lib/core/theme/app_theme.dart`
- `lib/features/home/presentation/home_screen.dart`
- `lib/features/profile/presentation/role_selection_screen.dart`
- `android/settings.gradle.kts`, `android/app/build.gradle.kts`, `android/app/src/main/AndroidManifest.xml`
- `lib/firebase_options.dart`, `android/app/google-services.json` (configuração oficial gerada pelo FlutterFire)
- `android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java` (gerado automaticamente pelo Flutter)
- `web/index.html`
- `test/app_test.dart`, `test/widget_test.dart`

Artefatos locais de ferramentas, caches e builds ficam em diretórios ignorados. Não há repositório `.git` neste workspace; o inventário acima registra as alterações desta implementação. A Parte 3 não foi iniciada.
