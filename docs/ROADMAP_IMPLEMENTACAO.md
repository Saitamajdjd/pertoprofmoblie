# PertoProf — Roadmap de implementação

Documento vivo. Atualizado ao fim de cada etapa com o que foi concluído, os
arquivos alterados e o que permanece pendente.

- **Início da auditoria:** 27/11/2026
- **Base auditada:** entregas das Partes 1 e 2 (`docs/ENTREGA_PARTE_1.md`, `docs/ENTREGA_PARTE_2.md`)

---

## 1. Diagnóstico da auditoria

### 1.1 Ambiente e ferramentas

| Item | Situação |
|---|---|
| Flutter / Dart | 3.47.7 / 3.13.5 em `.tools/flutter`, executado via `scripts/flutter.ps1` (não está no PATH) |
| Node | 26.13.1 (no PATH) |
| Firebase CLI | via `npx`/`node_modules` (`firebase-tools` ^15), executado via `scripts/emulators.ps1` |
| Java (emulador) | JRE 21 portátil em `.tools/java21` |
| Android SDK | **ausente** nesta máquina — build Android não pode ser validado aqui |
| Git | **ausente**: não há `.git` no projeto e o binário `git` não está instalado. Em 27/11/2026 o download de um Git portátil para `.tools/git` foi bloqueado pelo controle de permissões da sessão; foi feita cópia de segurança em `../pertoprof-backup-antes-etapaB-20261127-230244.zip` |
| Repositório de referência | `https://github.com/Saitamajdjd/pertoprofmoblie` (branch `main`), **vazio** em 27/11/2026 (sem commits) — nada remoto a sobrescrever |
| Plano Firebase | **Spark (gratuito), decisão definitiva do responsável**: sem Blaze, sem publicação de Cloud Functions |
| Rede | disponível (pub.dev e npm responderam em 27/11/2026) |

### 1.2 Linha de base dos testes (antes de qualquer alteração)

| Verificação | Resultado |
|---|---|
| `flutter analyze --no-pub` | sem ocorrências |
| `flutter test --no-pub` | **52 aprovados** |
| Regras Firestore no emulador (`scripts/emulators.ps1 -TestRules`) | **16 aprovados** |
| E2E Web (Brave) | não executado nesta auditoria (exige build web + Brave) |

### 1.3 O que já está pronto e deve ser preservado

- Identidade visual (`lib/core/theme/*`), tokens, widgets compartilhados (`lib/shared/widgets/*`).
- Onboarding e escolha de perfil.
- Autenticação e-mail/senha, recuperação de senha sem revelar existência de conta,
  verificação obrigatória de e-mail com recarga do token.
- `SessionGate`: o tipo de conta vem do Firestore, nunca dos argumentos de rota.
- Retomada de cadastro interrompido com o mesmo UID.
- Cadastro/edição de aluno e professor; gravação atômica de `users/{uid}` + `teachers/{uid}`.
- Regras Firestore com negação por padrão, esquema fechado, campos imutáveis,
  `ratingAverage`/`ratingCount` bloqueados para o cliente e `limit <= 50` em listagens.
- Arquitetura em camadas por feature (`domain` / `data` / `application` / `presentation`)
  com Riverpod 3 e repositórios atrás de interfaces (permitem fakes nos testes).

### 1.4 O que precisa ser corrigido

| # | Problema | Onde | Correção |
|---|---|---|---|
| C1 | Home exibe professores fictícios | `features/home/data/demo_teachers.dart`, `home_screen.dart`, `teacher_card.dart` | Etapa A: busca real no Firestore |
| C2 | Rota `/demonstracao` abre a Home fictícia sem login; atalhos "Explorar demonstração" no onboarding e na tela de erro de inicialização | `app.dart`, `role_selection_screen.dart`, `startup_error_app.dart` | Etapa A: remover a demonstração; busca exige conta verificada (já exigido pelas regras) |
| C3 | `RegistrationPreviewScreen` é código morto da Parte 1 | `features/profile/presentation/registration_preview_screen.dart` | Remover |
| C4 | `teachers` não tem campos normalizados para busca nem flag de visibilidade | `firestore.rules`, `teacher_profile.dart` | Etapa A: `active`, `cityNorm`, `searchKeys`, `priceBand` (ver §4.1) |
| C5 | `firestore.indexes.json` vazio | raiz | Etapa A: índices de busca |
| C6 | Release Android assinado com a chave de debug | `android/app/build.gradle.kts` | Etapa K: `key.properties` fora do versionamento |
| C7 | `web/manifest.json` com nome/descrição/cores do template | `web/` | Etapa K |
| C8 | Termos de uso com texto de desenvolvimento e sem identificação do controlador | `profile_form_screen.dart` | Etapa I: documento LGPD com campos a preencher pelo responsável |
| C9 | Projeto sem controle de versão | raiz | Recomendação: instalar Git e inicializar o repositório **antes** de publicar (ver §6) |

### 1.5 O que não existe e será implementado

Busca real, detalhe do professor, favoritos, agendamentos, chat, painel do professor,
avaliações reais, Cloud Functions, notificações push, exclusão de conta, preparação
de release Android/Web e documentação de produção.

---

## 2. Modelo de dados alvo

| Caminho | Conteúdo | Quem escreve |
|---|---|---|
| `users/{uid}` | perfil privado (existente) | dono |
| `users/{uid}/favorites/{teacherId}` | `teacherId`, `createdAt` | dono |
| `users/{uid}/devices/{tokenId}` | token FCM, plataforma, `updatedAt` | dono |
| `teachers/{uid}` | perfil público (existente) + `active`, `cityNorm`, `searchKeys`, `priceBand`, `availabilitySlots` (opcional) | dono (estatísticas: só servidor) |
| `bookings/{bookingId}` | `studentId`, `teacherId`, `subject`, `startAt`, `durationHours`, `mode`, `agreedRate` (copiado do perfil), `notes`, `status`, nomes públicos, timestamps | aluno cria; transições de status conforme papel |
| `teacherSlots/{teacherId}_{yyyyMMddHH}` | trava de horário (evita conflito) | criado/removido junto com o agendamento |
| `conversations/{studentId}_{teacherId}` | `participants`, `lastMessage`, `updatedAt` | participantes |
| `conversations/{id}/messages/{msgId}` | `senderId`, `text`, `createdAt` | participantes (imutável) |
| `reviews/{bookingId}` | `teacherId`, `studentId`, `rating` 1–5, `comment`, `createdAt` | aluno da aula concluída; id = aula ⇒ sem duplicidade |

Cloud Functions (Node, 2ª geração): agregação de avaliações, notificações FCM,
lembretes agendados e exclusão de conta.

---

## 3. Etapas, dependências e critérios de conclusão

Ordem de execução: **A → B → C → D → E → F → G → H → I → J → K**.

| Etapa | Entrega | Depende de | Critério de conclusão |
|---|---|---|---|
| **A** Busca real | consultas Firestore com filtros (UF/cidade, matéria, modalidade, faixa de preço), ordenação (avaliação/preço), paginação `startAfterDocument`, normalização, estados de carregamento/erro/vazio, índices, remoção da demonstração | — | testes de normalização, repositório (fake Firestore), controlador e UI; regras novas testadas no emulador; consultas reais executadas contra o emulador |
| **B** Detalhe do professor | `TeacherDetailScreen` com todos os campos públicos e ações | A | navegação do cartão → detalhe testada; nenhum dado privado exibido |
| **C** Favoritos | subcoleção, alternância otimista, aba Favoritos | B | regras: só o dono lê/escreve; testes de repositório e UI |
| **D** Agendamentos | criação, aceite/recusa, cancelamento, conclusão, histórico, trava de horário | B | regras: máquina de estados por papel, preço imutável pelo aluno, conflito negado; testes |
| **E** Chat | conversas e mensagens em tempo real | B | regras: só participantes; mensagens imutáveis; testes |
| **F** Painel do professor | navegação própria, solicitações, agenda, histórico, conversas, avaliações, pausa, pré-visualização | D, E | testes de navegação; pausa remove da busca (regra + consulta) |
| **G** Avaliações | coleção `reviews` + Function de agregação | D | regras: só aula concluída, 1–5, sem duplicidade; teste da Function no emulador |
| **H** Notificações | FCM, registro de tokens, Functions de envio, lembretes | D, E, G | testes das Functions com FCM simulado; instruções de VAPID/APNs |
| **I** Segurança e exclusão | revisão completa das regras, exclusão de conta com reautenticação, anonimização, documento LGPD | todas | testes de regras e da Function de exclusão |
| **J** UI/UX | aba Perfil, consistência, acessibilidade, responsividade, foto (Storage) | todas | testes de overflow/semântica atualizados |
| **K** Publicação | assinatura release, manifest/PWA, Firebase Hosting, README | todas | `flutter build web --release`; build Android documentado (SDK ausente aqui) |

### Regras de trabalho

- Nada é publicado no Firebase de produção (`pertoprof`) sem autorização explícita.
  Toda validação usa o projeto fictício `demo-pertoprof` nos emuladores.
- Cada etapa termina com `dart format`, `flutter analyze`, `flutter test` e testes
  de regras; falhas são corrigidas antes de avançar.

---

## 4. Decisões técnicas

### 4.1 Busca (Etapa A)

O Firestore não faz busca textual nem ignora acentos. O perfil do professor passa a
carregar campos derivados, calculados pelo app (`TeacherProfile.searchFields()`):

| Campo | Exemplo | O que as regras garantem |
|---|---|---|
| `active` | `true` | booleano; **toda listagem precisa filtrar `active == true`** (perfis pausados nunca aparecem) |
| `cityNorm` | `sao paulo` | minúsculas e mesmo comprimento da cidade exibida |
| `searchKeys` | `br\|*`, `uf:SP\|*`, `cidade:SP:sao paulo\|*`, `br\|matematica`, … | tamanho = 3 × (matérias + 1); os três tokens `*` batem exatamente com UF/cidade |
| `priceBand` | `50a100` | coerente com `hourlyRate` |

Consulta do app: `active == true` + `searchKeys array-contains '<localidade>|<matéria ou *>'`
+ opcionais `teachingMode in [...]` e `priceBand in [...]` + `orderBy` (avaliação ou preço)
+ `limit(20)` + `startAfterDocument`. As quatro formas de consulta foram executadas no
emulador (`test_rules/search.test.cjs`). Índices: 12 compostos em `firestore.indexes.json`.

`normalizeKey` = minúsculas, sem acentos, espaços colapsados (`lib/core/text/search_normalizer.dart`;
cópia em `test_rules/fixtures.cjs`).

**Faixas de preço fixas** (`ate50`, `50a100`, `100a150`, `150a250`, `acima250`) em vez de
intervalo livre: todos os filtros ficam como igualdade, o que permite ordenar por avaliação
ou preço com 12 índices e paginar com `startAfterDocument`.

**Matéria**: correspondência exata da chave normalizada ("Matemática" = "MATEMATICA"),
não por prefixo. A UI sugere as matérias mais comuns.

**Migração**: perfis de professor criados antes da Etapa A não têm os campos novos. Ao
entrar no painel, o app os completa (`ProfileRepository.ensureSearchFields`), sem reativar
um perfil pausado. Até isso acontecer, o perfil não aparece na busca.

**Limite medido das regras (risco residual aceito)**: refazer a normalização de acentos
ou conferir cada token por matéria dentro das regras estoura o limite de 1.000 expressões
por requisição (medido no emulador a partir de 2 matérias). Por isso os tokens **por
matéria** são confiados ao cliente. Pior caso: um cliente adulterado faz o professor
aparecer em buscas de matérias que ele não exibe (spam de busca), sem exposição de dados.
A localização e o preço continuam garantidos pelas regras. Mitigação futura (requer
Blaze): uma Cloud Function `onWrite` em `teachers` recalcularia `searchKeys` no servidor.

### 4.2 Plano Spark: sem Cloud Functions (decisão de 27/11/2026)

O projeto permanece no plano gratuito **Spark**. Cloud Functions exigem Blaze, portanto
**nenhuma funcionalidade pode depender de Functions publicadas**. Consequências para as
próximas etapas (a detalhar em cada uma):

| Necessidade | Abordagem no Spark | Implantação futura (se houver Blaze) |
|---|---|---|
| Média/quantidade de avaliações (G) | cálculo no cliente em transação, conferido pelas regras (sem confiar em valores arbitrários) — a projetar | Function de agregação |
| Notificações push (H) | não há envio seguro sem servidor; avaliar alternativas sem custo | Function + FCM |
| Exclusão de conta (I) | exclusão pelo próprio cliente após reautenticação, documentos removíveis pelas regras | Function de limpeza/anonimização |
| Recalcular `searchKeys`/validar `availabilitySlots` no servidor | regras com checagens baratas + validação no app | Function `onWrite` em `teachers` |

Funcionalidades que dependerem de implantação futura serão listadas na §6.

### 4.3 Localização e disponibilidade (Etapa B)

**Municípios**: base oficial do IBGE (API pública e gratuita de Localidades) gravada uma
vez em `assets/data/municipios_ibge.json` (27 UFs, 5.571 municípios, 85 KB) pelo script
`scripts/generate_municipios.cjs`. O app não faz chamadas de rede para localidades.
Cidade e UF continuam gravadas em `city`/`state` (mesmo formato), com o nome oficial.
Todos os nomes geram chaves de busca válidas para as regras (testado sobre a base inteira).

**Disponibilidade**: `teachers.availabilitySlots` = lista (máx. 20) de
`{weekday: 1..7 (ISO, 1 = segunda), startMinute, endMinute}` em minutos desde 00:00.
`availability` (texto, já obrigatório) passa a guardar um resumo legível
(`Seg 08:00–12:00; Ter 14:00–18:00`), o que mantém versões antigas do app funcionando.
Perfis antigos sem `availabilitySlots` continuam válidos e exibem o texto livre; esse texto
nunca é convertido automaticamente e só é substituído quando o professor cadastra períodos.

**Limite das regras (medido)**: validar cada período nas regras estoura o limite de
1.000 expressões já com 1 período. As regras garantem lista com no máximo 20 itens; o app
valida cada período (dia, intervalo, duplicidade, sobreposição) e ignora entradas
malformadas na leitura. Pior caso com cliente adulterado: disponibilidade estranha **no
próprio perfil** do professor.

---

## 5. Andamento

| Etapa | Situação | Observações |
|---|---|---|
| Auditoria | concluída | este documento |
| A | **concluída e publicada** | regras e 12 índices publicados pelo responsável em 27/11/2026 23:42 (índices `READY` às 23:49) |
| B | **concluída e publicada** | regras publicadas na mesma data (incluem `availabilitySlots`) |
| C | **concluída** (ampliada) | contratação, chat, horários, avaliações, notificações internas e favoritos (publicadas pelo responsável); agenda própria, lembretes, cancelamento com registro e modalidades (§5.7) **ainda não publicados**. Google Agenda removida; imagens no chat e push **não implementados** (exigem Blaze/servidor) |
| D–K | pendente | D (agendamentos) foi absorvida pela C; próximas: revisar F (painel), I (segurança/exclusão), J, K |

### 5.1 Etapa A — registro de conclusão (27/11/2026)

**Entregue**

- Busca real em `teachers` por UF/cidade/Brasil, matéria, modalidade, faixas de preço;
  ordenação por avaliação, menor e maior preço; paginação de 20 com `startAfterDocument`.
- Busca inicial na cidade do aluno; estado vazio oferece ampliar para o estado e o país.
- Estados de carregamento, erro com "Tentar novamente", vazio, "Carregar mais" e erro de
  paginação sem perder os resultados já exibidos. Respostas atrasadas de buscas antigas são descartadas.
- Aba Perfil do aluno com nome, e-mail, localização, editar e sair.
- Painel do professor informa se o perfil aparece na busca; migração automática de perfis antigos.
- Demonstração removida: dados fictícios, rota `/demonstracao`, atalhos e tela morta da Parte 1.
- Cidade e matérias gravadas com espaços colapsados (pré-requisito das chaves).

**Validação**

| Verificação | Resultado |
|---|---|
| `flutter analyze` | sem ocorrências |
| `flutter test` | **84 aprovados** (52 → 84; 2 testes da demonstração substituídos) |
| Regras no emulador | **27 aprovados** (16 originais + 11 de busca, incluindo as consultas reais e a paginação) |
| Índices | gerados; **não verificáveis localmente** (o emulador não exige índices) |
| E2E Web (Brave) | **não executado**: Brave não está instalado nesta máquina. O roteiro foi ajustado ao botão "Editar perfil" (`test_web/brave.test.cjs`) |

**Arquivos criados**: `lib/core/text/search_normalizer.dart`, `lib/core/text/formatters.dart`,
`lib/features/search/{domain/price_band.dart, domain/teacher_search_filters.dart,
data/teacher_search_repository.dart, application/teacher_search_controller.dart,
presentation/teacher_search_view.dart, presentation/widgets/teacher_card.dart,
presentation/widgets/search_filters_sheet.dart}`, `test/search_domain_test.dart`,
`test/teacher_search_repository_test.dart`, `test/teacher_search_controller_test.dart`,
`test/search_view_test.dart`, `test_rules/fixtures.cjs`, `test_rules/search.test.cjs`.

**Arquivos modificados**: `firestore.rules`, `firestore.indexes.json`, `package.json`
(executa todos os `test_rules/*.test.cjs`), `lib/app.dart`, `lib/core/navigation/app_routes.dart`,
`lib/core/constants/app_constants.dart`, `lib/core/errors/app_failure.dart`,
`lib/core/validation/form_validators.dart`, `lib/core/services/startup_error_app.dart`,
`lib/features/home/presentation/home_screen.dart`, `lib/features/auth/application/auth_providers.dart`,
`lib/features/auth/presentation/session_gate.dart`, `lib/features/profile/domain/teacher_profile.dart`,
`lib/features/profile/data/profile_repository.dart`, `lib/features/profile/presentation/profile_form_screen.dart`,
`lib/features/profile/presentation/role_selection_screen.dart`, `test/app_test.dart`,
`test/profile_repository_test.dart`, `test/support/fakes.dart`, `test_rules/firestore.test.cjs`,
`test_web/brave.test.cjs`,
`docs/previews/*.png` (regeneradas), `README.md`.

**Arquivos removidos**: `lib/features/home/data/demo_teachers.dart`,
`lib/features/home/domain/teacher_preview.dart`, `lib/features/home/presentation/widgets/teacher_card.dart`,
`lib/features/profile/presentation/registration_preview_screen.dart`, `test/demo_teachers_test.dart`.

**Pendente da Etapa A**

- Publicar `firestore.rules` e `firestore.indexes.json` em `pertoprof` — **requer autorização**.
  Ordem segura: índices primeiro (levam minutos para construir), depois regras. As regras
  novas exigem os campos de busca em toda escrita de professor; a versão antiga do app
  publicada na Web deixaria de conseguir editar perfis de professor, então app e regras
  devem ser publicados juntos.
- GPS (opcional) não implementado: a busca usa a cidade do perfil ou a escolhida nos filtros,
  sem pedir permissão de localização.
- Correspondência de matéria é exata; sinônimos/prefixos ficam para uma evolução futura.

### 5.2 Etapa B — registro de conclusão (27/11/2026)

**Entregue**

- **Estado → Cidade** (cadastro, edição de perfil de aluno e professor e filtros da busca):
  estado em lista com nome e UF; cidade desabilitada até escolher o estado e escolhida
  numa lista pesquisável (sem acento/caixa) só com municípios daquela UF; trocar o estado
  limpa a cidade; texto livre não é mais aceito.
- **`Terra nova++++++++++++`**: não havia concatenação ou formatação no código. O campo era
  texto livre validado apenas pelo tamanho (2–100), então qualquer conteúdo digitado era
  salvo. Agora a cidade precisa pertencer à lista oficial; cidades antigas fora da lista
  aparecem sinalizadas no formulário e precisam ser escolhidas de novo antes de salvar;
  cidades antigas apenas sem acento/caixa (`salvador`) passam ao nome oficial automaticamente.
- **Disponibilidade**: título "Disponibilidade"; períodos com Dia, "De" e "Até" escolhidos no
  `showTimePicker` nativo (24 h); botão `+`; editar e remover; validação de período incompleto,
  horário final não posterior, duplicados, sobreposição no mesmo dia e limite de 20.
- **Tela de detalhes do professor** (`TeacherDetailScreen`), aberta ao tocar no cartão da busca:
  lê `teachers/{id}` no Firestore no momento da abertura; exibe nome, localização, valor,
  modalidade, matérias, apresentação, formação, qualificações e disponibilidade agrupada
  por dia; nota e contagem só quando há avaliações reais. Estados de carregamento, erro
  com "Tentar novamente", não encontrado e perfil pausado (não apresentado como disponível).
  Não exibe e-mail, telefone nem o identificador do documento. Sem botões de favoritar,
  agendar ou conversar (Etapas C–E).
- Painel do professor mostra a disponibilidade estruturada (ou o texto antigo, com orientação).

**Validação**

| Verificação | Resultado |
|---|---|
| `flutter analyze` | sem ocorrências |
| `flutter test` | **120 aprovados** (84 → 120) |
| Regras no emulador | **31 aprovados** (27 → 31), inclusive pior caso de orçamento e perfis antigos |
| Consultas da Etapa A | inalteradas; os 4 testes de consulta continuam aprovados |
| Prévias | `docs/previews/professor-detalhes.png` e `professor-disponibilidade.png` |

**Arquivos criados**: `assets/data/municipios_ibge.json`, `scripts/generate_municipios.cjs`,
`lib/features/location/{domain/brazil_locations.dart, application/location_providers.dart,
presentation/state_city_fields.dart}`, `lib/features/profile/domain/availability_slot.dart`,
`lib/features/profile/presentation/widgets/availability_editor.dart`,
`lib/features/teacher_detail/{data/teacher_directory_repository.dart,
application/teacher_detail_providers.dart, presentation/teacher_detail_screen.dart,
presentation/teacher_profile_view.dart}`, `test/support/interactions.dart`,
`test/form_fields_test.dart`, `test/location_and_availability_domain_test.dart`,
`test/teacher_detail_test.dart`, `test_rules/availability.test.cjs`.

**Arquivos modificados**: `pubspec.yaml` (asset), `firestore.rules` (`availabilitySlots`
opcional), `lib/features/profile/domain/{teacher_profile.dart, profile_draft.dart}`,
`lib/features/profile/presentation/profile_form_screen.dart`,
`lib/features/search/presentation/widgets/search_filters_sheet.dart`,
`lib/features/auth/presentation/session_gate.dart`, `test/support/fakes.dart`,
`test/app_test.dart`, `test/auth_navigation_test.dart`, `test/search_view_test.dart`,
`test/profile_repository_test.dart`, `docs/previews/*.png`, `README.md`, este documento.

**Pendente / limitações da Etapa B**

- Foto de perfil: o modelo ainda não tem foto (Firebase Storage está previsto na Etapa J);
  a tela usa as iniciais.
- Regras e o novo campo `availabilitySlots` **não publicados**. Compatibilidade verificada:
  versões antigas do app leem `availability` (resumo) normalmente.
- Aluno com cidade antiga fora da lista: a busca continua usando a cidade salva; a correção
  acontece quando ele editar o perfil (o formulário exige escolher da lista).
- E2E Web (Brave) não executado: Brave e Git indisponíveis nesta máquina.

### 5.3 Incidente: professor recém-cadastrado não apareceu na busca (28/11/2026)

**Diagnóstico** (somente leitura em produção; nada alterado durante a investigação):

- Cadastro correto: `teachers/{uid}` criado com `active=true`, `cityNorm`, `searchKeys` e
  `priceBand` já no cadastro (`ProfileRepository.complete`); não há etapa de aprovação.
- Localização compatível: professor `Terra Nova` e alunos `Terra nova`/`TERRA NOVA` (BA)
  geram a mesma chave `terra nova`.
- Regras publicadas idênticas ao arquivo local; ambiente único (`pertoprof`).
- Causa: a busca inicial (índice `active` + `searchKeys` + `ratingAverage DESC`) rodou às
  23:44:55, durante a construção dos índices (23:42:16 → 23:49:07). Nesse intervalo o
  Firestore responde `failed-precondition`. Depois disso, a mesma consulta retorna o professor.

**Correções aplicadas** (melhorias de experiência; dados e consultas não mudaram):

- Mensagem de `failed-precondition`: "A busca está sendo preparada pelo servidor. Tente
  novamente em alguns minutos." (antes pedia para remover filtros, mesmo sem filtros).
- Botão **Atualizar** (ícone ao lado de Filtros) e **puxar para atualizar** na aba Início:
  refazem a busca atual, mostrando professores cadastrados depois dela.
- Em modo de desenvolvimento, documentos de professor ignorados por formato inválido são
  registrados no console (antes o descarte era silencioso).
- Testes: 3 novos (mensagem do índice, Atualizar, puxar para atualizar). Total: 122 testes
  Flutter (123 com a geração de prévias) e 31 de regras, todos aprovados.

**Procedimento para publicações futuras de índices**: publicar os índices primeiro e
**aguardar o estado `READY`** (Console → Firestore → Índices, ou
`npx firebase firestore:indexes --project pertoprof`) antes de publicar as regras e testar
o app. Construções levam alguns minutos mesmo com poucos documentos.

### 5.4 Etapa C — contratações, chat, horários, avaliações, notificações e favoritos (28/11/2026)

**Viabilidade no plano Spark (verificada antes de implementar)**

| Recurso | Situação no projeto `pertoprof` | Decisão |
|---|---|---|
| Firebase Storage (imagens no chat) | API do Cloud Storage nunca ativada; nenhum bucket provisionado. Buckets novos exigem Blaze | **Não implementado.** Não há base64 no Firestore. Links (inclusive de imagens hospedadas pelo usuário) são aceitos como texto. Alternativa futura: ativar Blaze + Storage com regras por contratação |
| Push (FCM) | FCM é gratuito, mas o **envio** seguro exige credencial de servidor (Cloud Functions ou servidor próprio) | **Não implementado.** Implementadas notificações **internas em tempo real**. Alternativa futura: Function `onCreate` em `users/{uid}/notifications` enviando FCM |
| Google Agenda | Exige cliente OAuth e tela de consentimento no Google Cloud Console; escopo de agenda é sensível (verificação do app); cada participante precisa autorizar | **Não implementado** (nenhum link "fingindo" integração). Viável sem Blaze por usuário (cada um autoriza e o app cria o evento na própria agenda, guardando o id do evento para atualizar/cancelar) **após** a configuração OAuth. Depende de decisão e configuração do responsável |
| Média de avaliações sem Functions | — | O aluno atualiza `ratingSum/ratingCount/ratingAverage` **na mesma transação** da avaliação; as regras só aceitam soma +nota, contagem +1 e média exata, e somente com uma avaliação nova (`lastReviewId`) da contratação concluída |

**Modelo de dados**

| Caminho | Campos principais | Quem lê / escreve |
|---|---|---|
| `contracts/{id}` | `studentId`, `teacherId`, `status` (pending, accepted, declined, cancelled, completed), `studentSnapshot` (nome, cidade, UF, apresentação, interesses, objetivos), `teacherSnapshot`, `message`, `endRequestedBy`, `createdAt`, `updatedAt`, `respondedAt`, `completedAt` | só as duas partes; transições validadas por papel |
| `contractLocks/{studentId}_{teacherId}` | `studentId`, `teacherId`, `contractId` | criada com a solicitação; removida ao recusar/cancelar/concluir — impede duplicidade |
| `contracts/{id}/messages/{id}` | `senderId`, `type` (text, contractAccepted, endRequested, proposal…), `text`, `proposalId`, `createdAt` | só as partes; envio só com contratação ativa; imutáveis |
| `contracts/{id}/proposals/{id}` | `studentId`, `teacherId`, `proposedBy`, `startAt`, `endAt`, `meetingUrl`, `note`, `status` (pending, accepted, declined, changeRequested), `version`, `responseNote`, timestamps | proponente edita (versão +1); só a outra parte aceita/recusa/pede alteração; vencidas não são confirmadas |
| `users/{uid}/notifications/{id}` | `type`, `actorId`, `actorName` (conferido com a contratação), `contractId`, `proposalId`, `read`, `createdAt` | só o dono lê/marca como lida; criada pela outra parte da contratação |
| `users/{uid}/favorites/{teacherId}` | `teacherId`, `createdAt` | só o aluno dono |
| `studentProfiles/{uid}` | `bio`, `interests`, `goals`, `updatedAt` | só o aluno; copiado para a contratação quando ele solicita |
| `teacherReviews/{contractId}` | `teacherId`, `rating` 1–5, `comment`, `createdAt` (**sem identidade do aluno**) | criada pelo aluno da contratação concluída; lida **apenas por alunos** |
| `studentEvaluations/{contractId}` | `studentId`, `teacherId`, `teacherName`, `rating`, `punctuality`, `communication`, `commitment`, `comment`, `createdAt` | criada pelo professor da contratação concluída; lida **apenas por professores** |
| `reports/{id}` | `reporterId`, `targetType`, `targetId`, `reason`, `createdAt` | só criação; moderação pelo console |

Decisões: "aceita" e "em andamento" são o mesmo estado (`accepted`); conclusão exige pedido de uma
parte e **confirmação da outra** (discordância mantém ativa); ids de avaliação = id da contratação
(no máximo uma por contratação); transições em transações (sem corrida entre as partes); conflito de
horário verificado na agenda do professor ao propor/aceitar.

**Índices novos** (`firestore.indexes.json`, total 17): `contracts` (studentId, createdAt desc) e
(teacherId, createdAt desc); `proposals` collection group (teacherId, status, startAt);
`teacherReviews` (teacherId, createdAt desc); `studentEvaluations` (studentId, createdAt desc).

**Interface**: aluno — Início, Favoritos, Contratações (Pendentes/Ativas/Histórico), Avisos (contador),
Perfil (+ apresentação para professores); professor — Painel (resumo, reputação agregada,
pré-visualização do perfil), Solicitações (contador, aceitar/recusar), Contratações, Agenda, Avisos.
Detalhe do professor: Contratar professor, favorito e comentários publicados com denúncia. Detalhe da
contratação: ações por papel, aulas confirmadas, encerramento bilateral e avaliação. Chat: tempo real,
estado de envio, links clicáveis, cartões de proposta, caixa de horário confirmado.

**Validação**

| Verificação | Resultado |
|---|---|
| `flutter analyze` | sem ocorrências |
| `flutter test` | **153 aprovados** (122 → 153: 22 de repositório, 9 de fluxo de interface) |
| Regras no emulador | **52 aprovados** (31 → 52: 21 da Etapa C) |

**Riscos e limitações conhecidos**

- O professor pode inferir quem o avaliou pelo momento em que a média muda logo após uma conclusão
  (inerente com poucas avaliações). Um professor que crie também uma conta de aluno pode ler
  comentários de alunos (as regras separam por papel, não por pessoa).
- Moderação automática é local (lista de termos e bloqueio de contatos); o restante depende de
  denúncias analisadas no console. Remover uma avaliação exige ajustar a média manualmente.
- Conflito de horário é verificado pelo app do professor; propostas criadas pelo aluno são checadas
  quando o professor aceita. Corridas simultâneas de aulas diferentes não são bloqueadas no servidor.
- Notificações de mensagem são criadas uma por mensagem (sem agrupamento).
- Os testes de interface usam `fake_cloud_firestore`; a subclasse `SettlingFakeFirestore` aguarda as
  escritas de transação que o fake não aguarda.

### 5.5 Ajustes pós-Etapa C e Google Agenda (28/11/2026)

**Aluno não via o professor contratado após o aceite**: a aba Contratações abria sempre em
"Pendentes"; a contratação aceita ia para "Ativas". Agora abre no filtro com conteúdo (prioridade
Ativas), com contadores, e o Início do aluno mostra "Seu professor contratado" com acesso ao chat.

> **Removida em 28/11/2026 a pedido do responsável** (ver §5.7). O texto abaixo fica como histórico;
> código, dependência `google_sign_in`, regras `calendarSync` e testes correspondentes foram apagados.

**Google Agenda (Web)** — OAuth configurado pelo responsável no projeto `pertoprof` (Calendar API,
tela de consentimento em modo de teste, cliente OAuth Web; ID público em
`lib/core/config/google_config.dart`; a chave secreta não é usada nem armazenada).

- Cada pessoa grava **na própria agenda** (sem compartilhar e-mails), autorizando com um clique
  (`google_sign_in` 7, escopo `calendar.events`). Token só em memória (~1 h); nunca no Firestore.
- Evento com id fixo derivado da aula (`pertoprof` + hexadecimal): repetir atualiza, não duplica.
- Quem confirma o horário adiciona pela caixa "Horário confirmado"; a outra parte vê no Início/Painel
  o aviso "aula confirmada ainda não está na sua Google Agenda" e adiciona com um toque.
- **Cancelamento de aula** confirmada futura (qualquer parte, com motivo): mensagem no chat, aviso
  à outra parte e remoção do evento; quem ainda tiver o evento vê o aviso para removê-lo.
- Registro privado `users/{uid}/calendarSync/{aulaId}` (`added`/`removed`) para saber o que falta.
- Novos índices: `proposals` collection group (studentId, startAt) e (teacherId, startAt). Total 19.
- Testes: 9 de unidade (API simulada do Google: criação, duplicidade, remoção, token expirado,
  autorização recusada), 3 de fluxo na interface e 3 de regras.

**Limitações**: Android pendente (exige SHA-1 da chave de assinatura e cliente OAuth Android); o
navegador exige um clique para a janela de autorização do Google, então a sincronização não é
automática em segundo plano; uso público exige verificação do app pelo Google (escopo sensível).

### 5.6 Professores online de outras cidades, modo noturno e daltonismo (28/11/2026)

**Busca online além da cidade**: professores que atendem "Online" ou "Presencial e online"
aparecem mesmo em outra cidade/estado. A busca local continua igual; em paralelo, uma segunda
consulta nacional (`br|*`, modalidade online) traz os professores de outras cidades, sem repetir quem
já está na lista local. Não roda quando o filtro é "Presencial" ou o alcance já é "Brasil". Usa
índice já publicado: **nenhuma mudança em regras ou índices**. (Apresentação revista na §5.7: uma
única lista, com etiqueta de modalidade em cada cartão.)

**Aparência** (aba Perfil do aluno e Painel do professor, cartão "Aparência"):
- Tema **Automático** (segue o sistema), **Claro** ou **Escuro**.
- **Cores para daltonismo**: troca verde × vermelho por azul × laranja (inspirado na paleta
  Okabe–Ito), nas versões clara e escura. As situações continuam indicadas também por texto e ícone.
- Preferências guardadas no aparelho (`shared_preferences`); trocar o tema não perde a tela aberta.
- Cores centralizadas em `AppPalette` (4 paletas) e `AppTheme.build`; cores fixas (branco, rosa do
  favorito, vermelho de recusada) passaram a vir da paleta.
- Testes automáticos: contraste WCAG AA (≥ 4,5:1) para 12 pares de cores em cada paleta; separação
  positivo × negativo sob simulação de protanopia e deuteranopia (Viénot et al.) pelo menos 1,5×
  maior que na paleta comum; persistência; troca de tema na interface; tema escuro do sistema.
  O verde de destaque da paleta clara foi escurecido levemente (0xFF087B70 → 0xFF07766B) para
  passar no contraste sobre o fundo menta.

Validação: análise sem ocorrências, **176 testes Flutter** e **55 testes de regras** aprovados.

### 5.7 Agenda própria, lembretes de aula, cancelamento e modalidades (28/11/2026)

**Google Agenda removida** (decisão do responsável): apagados `lib/features/calendar/`,
`lib/core/config/google_config.dart`, as dependências `google_sign_in` e `http` (esta continua só
como dependência indireta), o bloco `users/{uid}/calendarSync` das regras e os testes da integração
(9 de unidade, 3 de interface, 3 de regras). O cliente OAuth criado no Google Cloud não é mais usado
pelo app e pode ser excluído ou mantido pelo responsável.

**Agenda dentro do app** (aba **Agenda** do professor; para o aluno, cartão "Próximas aulas" no
Início e "Minhas aulas" no Perfil):
- **Próximas** e **Histórico**, com dia/mês/ano, início e término, outro participante, modalidade,
  link da reunião e situação (Agendada, Em andamento, Concluída, Cancelada; sempre com ícone e texto).
- Tela **Detalhes da aula**: dados completos, "Entrar na reunião", "Abrir conversa" e "Cancelar aula".
- Uma consulta collection group por usuário (`proposals`, `studentId`/`teacherId` + `startAt`
  decrescente, até 200 aulas), separada pelo horário atual.

**Conclusão automática no término**: "Concluída" é calculada pelo horário de término (sem gravar
nada). Assim a aula sai das próximas exatamente no horário, para os dois lados, **mesmo que ninguém
abra o app**: quem abrir depois já vê o estado certo. Com o app aberto, a tela se atualiza sozinha
(relógio interno a cada 20 s). O documento original não é alterado nem apagado; contratação, chat e
avaliações continuam funcionando. No Spark não há processamento em segundo plano (Cloud Functions/
agendador exigem Blaze), e gravar `status: completed` pelo app dependeria de alguém abri-lo; por isso
a situação é derivada, o que é seguro e consistente.

**Lembretes de aula** (aluno e professor): **30 minutos antes** ("Sua aula começa em 30 minutos") e
**no início** ("Sua aula está começando"), com outro participante, data, horário, link e as ações
**Entrar na reunião**, **Ver aula** e **Dispensar**. Aparecem como faixa no topo do app e na seção
"Lembretes de aula" dos Avisos.
- **Sem duplicatas**: cada lembrete é mostrado uma vez por aparelho (chave técnica guardada com
  `shared_preferences`, descartada após 2 dias).
- **Cancelamento/alteração**: os lembretes vêm do estado atual da aula. Cancelada, ela não gera
  lembretes e a faixa aberta é fechada; remarcada, os lembretes antigos deixam de valer (a chave
  inclui o horário de início).
- **Limitação (sem promessa falsa)**: funcionam **com o app aberto** (ao abrir, o lembrete em vigor
  aparece na hora). **Não há aviso com o app fechado.** Investigado: (1) push exige servidor para
  enviar (FCM pelo Firebase Functions → Blaze); (2) notificações locais agendadas no Android
  (`flutter_local_notifications`) funcionam sem servidor, mas exigem o Android SDK (ausente neste
  ambiente) para configurar e testar permissões de alarme exato; ficam como próxima etapa; (3) na
  Web, notificações do navegador só com a aba aberta e permissão do usuário.

**Cancelamento de aula** (aluno ou professor, antes do início): confirmação, motivo opcional, aviso
à outra parte e mensagem no chat. Agora registra **quem cancelou** (`cancelledBy`) e **quando**
(`cancelledAt`, hora do servidor). A aula continua no histórico como "Cancelada por você/por
Fulano em dd/mm/aaaa às hh:mm" e, se houver, o motivo.

**Modalidade da aula**: o editor de proposta tem **Online / Presencial** (campo opcional `mode` nas
regras, para manter compatíveis as propostas e versões antigas do app; aulas antigas com link
aparecem como online, sem link como "Modalidade a combinar").

**Busca — apresentação**: os professores da região e os online de outras cidades aparecem **juntos
na mesma lista** (sem seção separada); "Carregar mais professores" completa primeiro a região e
depois os online. Cada cartão tem uma etiqueta de modalidade: **verde** presencial, **azul** online e
**roxo** presencial e online, sempre com ícone e texto (nas paletas para daltonismo, tons
Okabe–Ito). A tela do professor mostra "Modalidades oferecidas" (presencial em Cidade · UF; online
para qualquer cidade). Consultas, tokens, filtros, normalização e alcance geográfico **não mudaram**.

**Regras e índices (locais, não publicados)**:
- `proposals`: `mode` opcional (`online`/`inPerson`) na criação e na edição; o cancelamento exige
  `cancelledBy == autor` e `cancelledAt == request.time`.
- Removido `users/{uid}/calendarSync` (passa a ser negado por padrão).
- Os 2 índices collection group de `proposals` (studentId/teacherId + startAt) agora são
  **decrescentes** (`startAt DESC`). Total continua 19. Como eles ainda não tinham sido publicados,
  publicar a versão nova.

**Testes**: 12 de unidade (situação da aula, separação agenda/histórico, modalidade, lembretes 30 min
antes e no início, aula cancelada, remarcação, limpeza e não duplicação do registro), 8 de fluxo na
interface (lembretes da aluna e da professora, sem duplicar ao reabrir; cancelamento pela aluna e
pela professora com aviso à outra parte; faixa fechada ao cancelar; conclusão no término com dados
preservados e encerramento liberando avaliações; aula presencial; 320 px com texto em 200%), 1 de
etiquetas de modalidade na busca, contraste das cores de modalidade e 5 de regras. Para os testes de
interface, o Firestore simulado passou a avisar consultas collection group após cada transação,
como o Firestore real.

Validação: análise sem ocorrências, **185 testes Flutter** e **57 testes de regras** aprovados.

### 5.8 Correções e reorganização (28/11/2026)

**Aula continuava na agenda do professor — causa encontrada.** Cada aula sempre teve um único
documento (`contracts/{id}/proposals/{id}`), lido por aluno e professor; cancelar pela aula já
atualizava as duas agendas em tempo real. O problema era **encerrar a contratação** ("dispensar" o
professor): `confirmEnd` concluía a contratação mas deixava as aulas futuras como confirmadas, então
elas seguiam nas duas agendas, com link e lembretes. Verificado (somente leitura) em produção: 2 aulas
futuras confirmadas dentro de uma contratação concluída. Correção:
- `confirmEnd` cancela, **na mesma transação**, as aulas confirmadas que ainda não começaram (motivo
  "Contratação encerrada.", `cancelledBy`/`cancelledAt`), avisa a outra parte por aula e devolve a
  quantidade; aulas passadas e propostas não confirmadas ficam como estão. A confirmação informa
  quantas aulas serão canceladas.
- **Correção de dados antigos**: ao abrir o app, aulas futuras confirmadas em contratações já
  concluídas são canceladas (com registro e aviso). As regras passaram a aceitar **somente** esse
  cancelamento quando a contratação está concluída (aulas futuras, por um participante).
- O botão "Dispensar" do lembrete (que só fechava o aviso e podia ser confundido com cancelar) virou
  **"Fechar aviso"**.
- Nada é apagado: canceladas e concluídas ficam no histórico com estados distintos.

**Interface — causas e correções.**
- `PageBody` limitava a largura (640 px) mas não fazia o conteúdo ocupá-la: uma `Column` encolhia até
  o filho mais largo e a página mudava de largura e posição entre telas (visível na Web). Agora o
  conteúdo ocupa toda a largura disponível até 640 px, centralizado.
- Listas usavam `Column` com alinhamento padrão (centro): cartões sem `Row`/`Expanded` (aulas)
  encolhiam e ficavam centralizados com larguras diferentes (o desalinhamento da agenda). Novo
  `CardList` (`CrossAxisAlignment.stretch`) em agenda, contratações, avisos, favoritos e avaliações.
- Botões com alturas diferentes (preenchido 56 px; contorno/texto 48 px) desalinhavam quando lado a
  lado: todos com 48 px e o mesmo espaçamento interno. Espaçamentos padronizados em `AppSpacing`.

**"Tentar novamente" padronizado** (`shared/widgets/async_value_view.dart`): `AsyncValueView`,
`LoadErrorView` e `RetryButton` — mensagem compreensível, botão que repete a operação real, progresso
e botão desativado durante a tentativa (sem pedidos duplicados) e, se já havia dados, eles continuam
na tela com o aviso acima. Aplicado em agenda, histórico, detalhes da aula, contratações/solicitações,
detalhes da contratação, avaliações, chat (contratação e mensagens), avisos, favoritos, perfil do
professor, perfil do aluno (avaliações), apresentação do aluno e busca.

**Histórico de aulas paginado** (sem o limite de 200): janela em tempo real a partir de 12 h antes
de abrir o app (próximas aulas e recém-terminadas; índice crescente) + histórico anterior em páginas
de 50 com `startAfterDocument` (índice decrescente), carregadas ao tocar "Carregar mais aulas", sem
repetição, do mais recente ao mais antigo, com "Não há mais aulas no histórico." e erro com "Tentar
novamente". Os 4 índices de `proposals` (aluno/professor × crescente/decrescente) já estão ativos em
produção; total 21 no arquivo.

**Organização do código.**
- Chat dividido: `chat_screen.dart` (tela e lista), `widgets/chat_message_item.dart` (mensagens e
  notas), `widgets/proposal_card.dart` (proposta e horário confirmado), `widgets/chat_composer.dart`
  (envio). Envio de imagens não existe (Storage exige Blaze), então não há arquivo para isso.
- Repositório de contratações dividido em partes da mesma biblioteca (mesma API pública):
  `contract_operations.dart`, `chat_operations.dart`, `proposal_operations.dart`,
  `lesson_operations.dart`, `notification_operations.dart`. Detalhe da contratação dividido em
  `contract_detail_screen.dart`, `widgets/contract_end_section.dart` e `widgets/contract_reviews.dart`.
- Nomes do Firestore centralizados em `lib/core/firestore/firestore_schema.dart` (coleções,
  subcoleções e campos), usados por todos os repositórios e modelos. **Nenhum campo foi renomeado**;
  `test/organization_test.dart` confere os valores contra `firestore.rules` e os índices. Estados
  continuam nos enums (`ContractStatus`, `ProposalStatus`, `MessageType`, `NotificationType`): o valor
  gravado é o `name`.
- Textos: `flutter_localizations` + ARB (`lib/l10n/app_pt.arb`, português do Brasil, 236 textos;
  classes geradas em `lib/l10n/generated/`). Já migrados: mensagens de erro, estados, notificações,
  chat, propostas, contratações, encerramento, avaliações (ações), agenda, lembretes, avisos,
  favoritos e o componente de nova tentativa. **Ainda com textos no código** (próxima etapa, mesmo
  padrão): cadastro/login, formulário de perfil, busca e filtros, perfil do professor, editor de
  proposta, telas de avaliação (`review_sheets.dart`) e aparência.
- O repositório recebe a mesma fonte de hora do app (`clockProvider`).

**Limitação conhecida — nomes nas contratações antigas.** O nome (e a cidade) exibido numa
contratação é uma cópia feita quando ela foi criada (`studentSnapshot`/`teacherSnapshot`). Se o aluno
ou o professor mudar o nome depois, contratações, chat, aulas e avisos antigos continuam com o nome
anterior. Nada é alterado automaticamente nem migrado. *Proposta (não implementada):* exibir o nome
atual lendo `teachers/{uid}.publicName` (público) e, para o aluno, um campo `displayName` em
`studentProfiles/{uid}` legível pelos professores com contratação com ele (exige ajuste de regras),
mantendo a cópia como reserva para contas excluídas; os avisos (`actorName`) seguiriam como registro
histórico.

**Regras e índices**: regra de `proposals` reorganizada (`validCancellation`), permitindo o cancelamento
de aulas futuras também em contratação concluída. Índices: nenhum novo em produção (os 4 de
`proposals` já existem). **Publicar as regras** (o encerramento com cancelamento já funciona com as
regras atuais; a correção de dados antigos precisa das novas).

**Testes**: 26 novos — sincronização (aluna cancela e some das duas agendas; professora cancela com a
agenda da aluna aberta; encerrar a contratação cancela as futuras e avisa; correção de dados antigos;
repositório: só futuras canceladas, terceiros negados), histórico (230 aulas em 5 páginas reais, sem
repetição e em ordem; pedido duplicado ignorado; "Carregar mais"/fim da lista na tela; erro e nova
tentativa), interface (alinhamento em 320/390/768/1280 px, 320 px com texto ampliado, altura igual dos
botões, `PageBody`), "Tentar novamente" (componente e telas) e organização (nomes do Firestore, ARB e
rótulos). 2 novos testes de regras (lote encerramento + cancelamento; correção em contratação
concluída). Para os testes, a consulta paginada aplica o cursor antes do limite (o Firestore simulado
executa as etapas em ordem; o real é indiferente).

Validação: análise sem ocorrências, **212 testes Flutter** e **59 testes de regras** aprovados;
`flutter build web` concluído.

### 5.9 Conta e privacidade, documentos legais, qualidade de vida e Web (28/11/2026)

Estado conferido antes: sem Git neste computador (o envio ao GitHub
`Saitamajdjd/pertoprofmoblie` foi feito por outro meio; nada foi recriado); regras publicadas pelo
responsável; erro `weekday` considerado resolvido (sem evidência de regressão).

**Exclusão de conta** (Perfil/Painel › Conta e privacidade › Excluir minha conta) — no aparelho,
sem Cloud Functions, limitada pelas regras:
1. confirmação explícita ("entendo que é permanente") e senha (reautenticação exigida pelo Firebase);
   senha errada não apaga nada;
2. contratações: os dados de quem sai viram "Usuário removido" (nome, cidade, apresentação);
   abertas são encerradas (`closedReason: accountDeleted`), a trava é liberada, aulas futuras são
   canceladas e a outra parte recebe o aviso "a outra pessoa excluiu a conta";
3. apagados: favoritos, avisos, apresentação do aluno ou perfil de professor (sai da busca),
   cadastro `users/{uid}` e, depois dele, as avaliações privadas recebidas pelo aluno;
4. mantidos para o histórico da outra parte: contratações anonimizadas, mensagens, aulas, avaliações
   públicas (sem identificar o aluno) e denúncias; o login é excluído por último e os dados locais
   (lembretes, agenda offline) são limpos. Repetível se interrompida.

**Termos de Uso e Política de Privacidade** (`lib/features/legal/`): minutas estruturadas (LGPD:
controlador, dados, finalidades e bases legais, compartilhamento, transferência internacional,
retenção, direitos do titular, segurança, crianças e adolescentes). Informações não fornecidas
aparecem destacadas como **[PENDENTE: …]**, nunca inventadas. Links no cadastro, consulta em Conta
e privacidade, versão `2026-11-28` registrada com a data do aceite; quem aceitou a versão anterior
vê o aviso "Atualizamos os Termos…" e registra o novo aceite.

**Chat**: respostas rápidas (5 frases, um toque envia); indicador enviando (relógio) → entregue (✓)
→ lida (✓✓) com o horário de leitura gravado no próprio documento da contratação
(`studentReadAt`/`teacherReadAt`), uma gravação por nova mensagem recebida e nenhuma leitura extra.

**Agenda**: repetir aula semanalmente (aluno; dias, horários e semanas; prévia com alertas de
disponibilidade do professor e de conflito; envia propostas pendentes, nunca confirma sozinho; um
único aviso); adicionar ao calendário (.ics, RFC 5545, horário em UTC, link e alarme de 30 min; na
Web baixa o arquivo, nas demais plataformas copia o conteúdo); confirmação de presença (cada parte,
até o fim da aula; o professor vê a do aluno; não confirmar não cancela).

**Professor**: sugestões de horário pela disponibilidade cadastrada (sem conflitos, editáveis) e
resumo no painel (aulas da semana, horas dadas em 30 dias, alunos ativos, solicitações pendentes,
próximas aulas), calculado de uma consulta do período + agenda em tempo real.

**Busca**: buscas salvas no aparelho (salvar, aplicar, renomear, atualizar com a busca atual,
excluir; até 10) e aviso de professores novos compatíveis — verificado ao abrir o app, no máximo a
cada 6 h por busca. **Spark**: não há aviso com o app fechado (exigiria servidor/push).

**Offline**: a última agenda carregada fica salva no aparelho (por usuário, só o necessário) e é
exibida com o aviso "Sem conexão… dados de dd/mm" quando o servidor não responde; atualiza sozinha
quando a conexão volta; apagada ao sair da conta ou excluí-la. O cache completo do Firestore no
navegador continua desligado (decisão de privacidade anterior). Ações (cancelar, confirmar) só
mostram sucesso após a confirmação do servidor.

**Web**: título, descrição e metadados do PertoProf, `manifest.json` revisado, ícones e favicon
novos, tela de carregamento com a marca (respeita modo escuro e redução de movimento), aviso sem
JavaScript, `firebase.json` com Firebase Hosting (pasta `build/web`, reescrita para `index.html`,
cabeçalhos de segurança e cache). **Não publicado.** Rotas: estratégia de URL com `#` (atualizar a
página mantém a tela, sem configuração extra).

**Técnico**: registro de erros estruturado (`AppLogger`: só origem, tipo e código, sem mensagens
nem dados pessoais; erros de ações e não tratados); fonte única de hora (`clockProvider`) também
no repositório e nas telas; correções encontradas pelos testes (aviso do calendário enfileirado
atrás de outro; aviso de lembrete com 4 botões em telas pequenas).

**Regras (publicadas em 28/11/2026)**: exclusão do próprio `users/{uid}`, `teachers/{uid}` e
`studentProfiles/{uid}`; anonimização da contratação (`validAccountClosure`); aviso
`accountDeleted`; avaliações privadas do aluno removíveis por ele só depois de apagar o cadastro;
aceite de nova versão dos termos; marcador de leitura do chat (`validReadMarker`); confirmação de
presença. Índices: nenhum novo.

**Testes**: Flutter 237 (25 novos: conta e documentos, chat, repetição, .ics, presença,
sugestões, resumo, buscas salvas, offline, registro de erros); regras 66 (7 novos). Testes no
navegador: tentados com o Edge disponível no computador ("EdgeCore"), mas a execução trava mesmo
em testes sem interface — exige um Chrome/Edge completo (ver §6).

**Validação jurídica antes do lançamento**: dados do controlador, CNPJ, e-mail, DPO/canal,
retenção e foro; regras para menores de idade (LGPD art. 14); base legal e prazo para manter
mensagens/aulas anonimizadas e denúncias após a exclusão; transferência internacional (Firebase/
Google); texto final dos Termos e da Política; requisitos da Google Play (link público da política,
formulário de segurança de dados e página de exclusão de conta acessível fora do app).

### 5.10 Encerramento da contratação com prazo de 24 horas (28/11/2026)

**Comportamento**: aluno ou professor pede o encerramento → a outra parte recebe o aviso
("pediu para encerrar a contratação") e tem **24 horas, contadas a partir do pedido** (hora do
servidor, campo `endRequestedAt`), para responder:

| Resposta | Resultado | Avisos |
| --- | --- | --- |
| Aceitar | Encerra na hora (`status: completed`, `endResolution: accepted`) | quem pediu: `contractCompleted` |
| Rejeitar | Pedido apagado; contratação segue ativa | quem pediu: `endRejected` |
| Sem resposta em 24 h | Encerra automaticamente (`endResolution: expired`) | as duas partes: `endExpired` |

Quem pediu pode retirar o pedido enquanto o prazo corre (sem aviso de rejeição). Depois do prazo,
rejeitar/retirar deixa de ser possível (app e regras). No encerramento (aceito ou automático),
todas as aulas futuras confirmadas são canceladas no mesmo lote (`Contratação encerrada.`, com
`cancelledBy`/`cancelledAt`), saem das duas agendas e param de gerar lembretes. Aulas passadas,
chat, histórico, `completedAt` e `endResolution` ficam preservados; a tela da contratação mostra
como ela foi encerrada. O cancelamento individual de aulas não mudou.

**Plano Spark (sem servidor)**: o encerramento automático é gravado pelo app de **qualquer uma das
partes** quando estiver aberto após o prazo (`LessonReminderHost` verifica a cada tique do relógio
e ao receber as contratações). As regras só aceitam esse encerramento se
`request.time >= endRequestedAt + 24 h`, então o relógio do aparelho não consegue adiantá-lo.
Enquanto ninguém abrir o app, a contratação aparece como ativa no banco, mas a tela já mostra
"prazo encerrado" e, ao abrir, o encerramento é concluído.

**Campos novos em `contracts`**: `endRequestedAt` (timestamp ou null) e `endResolution`
(`accepted`/`expired`). Compatibilidade: pedidos antigos sem `endRequestedAt` não expiram
sozinhos (podem ser aceitos, rejeitados ou retirados normalmente).

**Regras (publicadas em 28/11/2026)**: pedido exige `endRequestedAt == request.time`;
rejeitar/retirar só antes do prazo; aceite da outra parte com `endResolution: accepted`;
encerramento automático por qualquer parte após o prazo com `endResolution: expired`; aviso para
si mesmo permitido apenas no tipo `endExpired`; novos tipos `endRejected` e `endExpired`.

**Testes**: Flutter 242 (5 novos em `test/end_request_test.dart`: prazo registrado e rejeição
avisando quem pediu; aceite; encerramento automático com aulas futuras canceladas, aula passada
preservada e avisos às duas partes; telas de pedido/prazo/rejeição; abertura do app após 25 h
encerrando e limpando agenda e lembretes); regras 72 (6 novos em `test_rules/end_request.test.cjs`).

---

## 6. Pendências externas (dependem do responsável)

1. **Git**: concluído em 28/11/2026 — repositório inicializado com o Git portátil
   (`.tools/git`) e enviado para `Saitamajdjd/pertoprofmoblie` (branch `main`). Nunca usar
   `push --force`; nenhuma chave privada (`key.properties`, `*.jks`, contas de serviço) deve ser
   versionada.
2. **Android SDK**: instalar para gerar e testar APK/AAB.
3. **Funcionalidades que dependem de Cloud Functions** (não implantáveis no Spark): ver §4.2.
4. **Dados jurídicos (LGPD)** — Etapa I: controlador, CNPJ/CPF, endereço, encarregado (DPO),
   canal de atendimento e política de retenção.
5. **Publicações futuras de regras e índices** — sempre com autorização explícita e
   seguindo o procedimento da §5.3 (índices `READY` antes de testar). As regras e os 5 índices
   novos da Etapa C ainda **não** foram publicados.
6. **Decisões da Etapa C** (§5.4): imagens no chat e push (ambos exigem Blaze ou servidor
   próprio). Google Agenda foi descartada (§5.7). Lembretes com o app fechado: notificações locais
   no Android dependem do Android SDK (item 2).
7. **Regras publicadas** (§5.9 e §5.10): publicadas pelo responsável em 28/11/2026 (19:07,
   horário de Brasília); conferido que as regras em produção são idênticas a `firestore.rules`.
   Nada pendente de publicação.
8. **Informações legais** (§5.9): controlador, CNPJ, e-mail, DPO/canal, retenção, foro e regras
   para menores; revisão jurídica dos documentos.
9. **Web**: publicar no Firebase Hosting quando autorizado (`flutter build web` +
   `firebase deploy --only hosting`); opcional: domínio próprio.
10. **Android (outra pessoa responsável)** — objetivo: **apresentação ao professor, sem
   publicação na Google Play** (decisão do responsável em 28/11/2026). Basta instalar Android SDK e
   JDK 17, `flutter pub get` e `flutter build apk --release` (a assinatura com a chave de debug
   já configurada serve para instalar no celular). Não são necessários: chave de assinatura
   própria, SHA-1/SHA-256 no console (login é por e-mail/senha), política em URL pública nem
   página de exclusão para a loja. O app Android já está registrado no Firebase
   (`google-services.json`). Opcional: notificações locais com o app fechado
   (`flutter_local_notifications`) e compartilhar o arquivo .ics (hoje o Android copia o texto).
   Se um dia for para a loja, voltam a valer: chave própria fora do Git, política pública e página
   de exclusão de conta.
11. **Testes no navegador**: instalar Chrome (ou Edge completo) para rodar
   `flutter test --platform chrome`.
