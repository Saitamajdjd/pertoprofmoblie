# PertoProf

Aplicativo que aproxima **alunos** e **professores particulares**. O aluno encontra professores
da sua cidade (ou online), conversa pelo chat, combina os horários das aulas e acompanha tudo em
uma agenda. O professor recebe pedidos de contratação, organiza a disponibilidade e as aulas.

Feito em **Flutter** com **Firebase** (Authentication e Cloud Firestore), pensado para
**Android**.

<p>
  <img src="docs/previews/home-professores.png" alt="Lista de professores" width="240">
  <img src="docs/previews/professor-detalhes.png" alt="Detalhes de um professor" width="240">
</p>

<sub>Imagens com dados de exemplo.</sub>

## O que o app faz

- **Cadastro e login** por e-mail e senha, com perfil de aluno ou de professor.
- **Busca de professores** por matéria e cidade, com selo de modalidade: presencial (verde),
  online (azul) ou os dois (roxo). Buscas podem ser salvas.
- **Perfil do professor** com formação, preço por hora, disponibilidade e avaliações.
- **Favoritos** para guardar professores.
- **Contratação**: o aluno pede, o professor aceita ou recusa.
- **Chat** em tempo real entre aluno e professor, com respostas rápidas e confirmação de leitura.
- **Aulas**: proposta de horário, aceite, repetição semanal, cancelamento (registrando quem
  cancelou e quando), confirmação de presença e exportação para o calendário (.ics).
- **Agenda** com próximas aulas e histórico, que continua visível mesmo sem internet.
- **Lembretes** 30 minutos antes e no início da aula (com o app aberto).
- **Encerramento da contratação**: uma parte pede e a outra tem 24 horas para aceitar ou
  rejeitar. Sem resposta, encerra automaticamente e as aulas futuras são canceladas.
- **Avaliações** nos dois sentidos ao fim da contratação.
- **Avisos** dentro do app para cada novidade.
- **Painel do professor** com resumo das aulas e sugestões de horários.
- **Conta e privacidade**: Termos de Uso, Política de Privacidade e exclusão da conta pelo app.
- **Acessibilidade**: modo escuro e paletas para daltonismo.

## Tecnologias

| Parte | Ferramenta |
| --- | --- |
| Aplicativo | Flutter 3 / Dart 3, Material 3 |
| Estado | Riverpod 3 |
| Backend | Firebase Authentication e Cloud Firestore (plano gratuito Spark, sem Cloud Functions) |
| Segurança | Regras do Firestore (`firestore.rules`), testadas no emulador |
| Textos | Arquivos de tradução em `lib/l10n/app_pt.arb` |

## Como rodar

Pré-requisito: [Flutter](https://docs.flutter.dev/get-started/install) instalado.

```bash
flutter pub get
```

**No celular Android** (precisa do Android Studio / Android SDK):

```bash
flutter run                  # com o celular conectado ou um emulador aberto
flutter build apk --release  # gera build/app/outputs/flutter-apk/app-release.apk
```

O APK pode ser instalado direto no celular (é preciso permitir a instalação fora da loja).

**No navegador** (para ver rapidamente no computador):

```bash
flutter run -d web-server --web-port 8080
```

Depois abra `http://localhost:8080`.

## Testes

```bash
flutter analyze
flutter test
```

Os testes das regras de segurança rodam no emulador do Firebase (precisa de Node.js e Java):

```bash
npm ci
npm run test:rules
```

## Estrutura

```
lib/
  core/        configuração, tema, Firebase, utilidades
  features/    uma pasta por funcionalidade (busca, contratações, aulas, conta...)
  l10n/        textos do app
  shared/      componentes visuais reutilizados
test/          testes do app
test_rules/    testes das regras do Firestore
docs/          roadmap, decisões e imagens
```

Detalhes de implementação, decisões e pendências estão em
[docs/ROADMAP_IMPLEMENTACAO.md](docs/ROADMAP_IMPLEMENTACAO.md).
