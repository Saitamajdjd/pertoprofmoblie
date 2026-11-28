
library;

const legalDocumentsVersion = '2026-11-28';

const legalDocumentsDate = '28 de novembro de 2026';

abstract final class LegalPending {
  static const controller = '{{Nome ou razão social do responsável}}';
  static const document = '{{CNPJ, se aplicável}}';
  static const email = '{{E-mail oficial de contato}}';
  static const retention =
      '{{Prazo de retenção dos dados e critérios de exclusão}}';
  static const dpo =
      '{{Encarregado pelo tratamento de dados (DPO) ou canal equivalente}}';
  static const forum = '{{Foro / comarca para resolução de conflitos}}';
  static const minimumAge =
      '{{Idade mínima e regras para alunos menores de idade (consentimento dos responsáveis)}}';
}

class LegalSection {
  const LegalSection(this.title, this.paragraphs);
  final String title;
  final List<String> paragraphs;
}

class LegalDocument {
  const LegalDocument({
    required this.title,
    required this.summary,
    required this.sections,
  });
  final String title, summary;
  final List<LegalSection> sections;

  Iterable<String> get pending sync* {
    final pattern = RegExp(r'\{\{[^}]+\}\}');
    for (final section in sections) {
      for (final paragraph in section.paragraphs) {
        for (final match in pattern.allMatches(paragraph)) {
          yield match.group(0)!;
        }
      }
    }
  }
}

const termsOfUse = LegalDocument(
  title: 'Termos de Uso',
  summary:
      'Regras para usar o PertoProf, a plataforma que aproxima alunos e '
      'professores particulares.',
  sections: [
    LegalSection('1. Quem somos', [
      'O PertoProf é oferecido por ${LegalPending.controller}, '
          '${LegalPending.document}. Contato: ${LegalPending.email}.',
    ]),
    LegalSection('2. O que o PertoProf faz', [
      'O PertoProf permite que alunos encontrem professores particulares, '
          'solicitem contratações, conversem, combinem horários e avaliem a '
          'experiência.',
      'O PertoProf não presta as aulas, não é empregador dos professores e não '
          'intermedeia pagamentos. Valores, forma de pagamento e conteúdo das '
          'aulas são combinados diretamente entre aluno e professor.',
    ]),
    LegalSection('3. Conta', [
      'Para usar o PertoProf é preciso criar uma conta com e-mail verificado e '
          'informar dados verdadeiros. A conta é pessoal: guarde sua senha e '
          'avise-nos se perceber uso indevido.',
      'Idade mínima e alunos menores de idade: ${LegalPending.minimumAge}.',
      'Você pode excluir sua conta a qualquer momento em Perfil › Conta e '
          'privacidade › Excluir minha conta. O que acontece com os dados está '
          'descrito na Política de Privacidade.',
    ]),
    LegalSection('4. Professores', [
      'O perfil profissional (nome público, matérias, formação, qualificações, '
          'descrição, valor, modalidade, cidade, estado e disponibilidade) fica '
          'visível para usuários verificados. Não inclua telefone, e-mail ou '
          'endereço nesses campos.',
      'O professor é responsável pelas informações que publica e pelas aulas '
          'que combina. Pausar o perfil o retira da busca.',
    ]),
    LegalSection('5. Contratações, aulas e cancelamentos', [
      'Uma contratação começa quando o professor aceita a solicitação do aluno. '
          'Os horários são propostos e confirmados pelo chat. Qualquer parte '
          'pode cancelar uma aula confirmada antes do início, informando um '
          'motivo opcional; a outra parte é avisada.',
      'O encerramento da contratação exige a confirmação das duas partes. Aulas '
          'futuras ainda confirmadas são canceladas no encerramento.',
      'Lembretes de aula são exibidos com o aplicativo aberto e não substituem '
          'o combinado entre as partes.',
    ]),
    LegalSection('6. Conduta', [
      'Não é permitido publicar conteúdo ilegal, ofensivo, discriminatório, '
          'enganoso ou que exponha dados de terceiros, nem usar o PertoProf para '
          'assédio, spam ou fraude.',
      'Conteúdos podem ser denunciados no próprio aplicativo. Contas que '
          'descumprirem estes Termos podem ser suspensas ou removidas.',
    ]),
    LegalSection('7. Avaliações', [
      'Ao concluir uma contratação, o aluno pode avaliar o professor '
          '(avaliação pública, sem identificar o aluno) e o professor pode '
          'avaliar o aluno (visível apenas para professores). Avaliações não '
          'podem ser editadas e devem ser respeitosas e verdadeiras.',
    ]),
    LegalSection('8. Responsabilidade', [
      'O PertoProf se esforça para manter o serviço disponível e seguro, mas '
          'não garante funcionamento ininterrupto e não responde pelo conteúdo '
          'das aulas nem por acordos feitos entre usuários, nos limites da lei.',
    ]),
    LegalSection('9. Alterações e contato', [
      'Estes Termos podem ser atualizados. Mudanças relevantes serão avisadas '
          'no aplicativo e um novo aceite será solicitado.',
      'Dúvidas: ${LegalPending.email}. Foro: ${LegalPending.forum}.',
    ]),
  ],
);

const privacyPolicy = LegalDocument(
  title: 'Política de Privacidade',
  summary:
      'Como o PertoProf trata seus dados pessoais, em conformidade com a Lei '
      'Geral de Proteção de Dados (Lei nº 13.709/2018 — LGPD).',
  sections: [
    LegalSection('1. Controlador', [
      'Controlador dos dados: ${LegalPending.controller}, '
          '${LegalPending.document}.',
      'Encarregado (DPO) / canal de privacidade: ${LegalPending.dpo}. '
          'E-mail: ${LegalPending.email}.',
    ]),
    LegalSection('2. Dados que tratamos', [
      'Cadastro: nome completo, e-mail, cidade, estado e tipo de conta (aluno '
          'ou professor), além da versão e da data de aceite destes documentos.',
      'Perfil do professor (público para usuários verificados): nome público, '
          'matérias, formação, qualificações, descrição, valor da hora-aula, '
          'modalidade, cidade, estado, disponibilidade e média de avaliações.',
      'Apresentação do aluno (opcional): descrição, matérias de interesse e '
          'objetivos, compartilhados com o professor ao solicitar uma '
          'contratação.',
      'Uso do serviço: favoritos, contratações, '
          'mensagens do chat, propostas e aulas (datas, modalidade e link de '
          'reunião), confirmações de presença, cancelamentos (quem e quando), '
          'avaliações, denúncias e avisos internos.',
      'No próprio aparelho (não enviados ao servidor): preferências de '
          'aparência, lembretes já exibidos, filtros salvos e a última agenda '
          'carregada para consulta sem internet.',
      'A senha é processada pelo Firebase Authentication e não é armazenada '
          'nos dados do aplicativo.',
    ]),
    LegalSection('3. Para que usamos e bases legais', [
      'Criar e manter a conta, exibir perfis, permitir contratações, chat, '
          'agenda, lembretes e avaliações: execução do contrato com o usuário '
          '(art. 7º, V, da LGPD).',
      'Segurança, prevenção a fraudes, moderação de denúncias e melhoria do '
          'serviço: legítimo interesse (art. 7º, IX), respeitados os direitos '
          'do titular.',
      'Cumprimento de obrigações legais ou regulatórias, quando aplicável '
          '(art. 7º, II).',
      'Não vendemos dados pessoais e não usamos os dados para publicidade de '
          'terceiros.',
    ]),
    LegalSection('4. Com quem compartilhamos', [
      'Com outros usuários, apenas o necessário para a funcionalidade: o perfil '
          'do professor na busca; a apresentação, o nome, a cidade e o estado '
          'do aluno para o professor de uma contratação; mensagens e aulas entre '
          'as duas partes. O e-mail nunca é exibido a outros usuários.',
      'Com o Google (Firebase), que hospeda o aplicativo, a autenticação e o '
          'banco de dados como operador. Os dados podem ser armazenados em '
          'servidores fora do Brasil, com as garantias do art. 33 da LGPD.',
      'Com autoridades, quando exigido por lei ou ordem judicial.',
    ]),
    LegalSection('5. Por quanto tempo guardamos', [
      'Prazo de retenção e critérios: ${LegalPending.retention}.',
      'Ao excluir a conta, apagamos o cadastro, o perfil de professor (que sai '
          'da busca), a apresentação do aluno, favoritos, avisos e as avaliações '
          'privadas recebidas pelo aluno, e excluímos o login. Contratações em '
          'andamento são encerradas e aulas futuras canceladas, com aviso à '
          'outra parte.',
      'Para preservar o histórico da outra parte, as contratações, mensagens e '
          'aulas já realizadas são mantidas com o nome substituído por "Usuário '
          'removido". Avaliações públicas de professores não identificam o '
          'aluno e são mantidas. Denúncias podem ser mantidas para fins de '
          'segurança e obrigações legais.',
    ]),
    LegalSection('6. Seus direitos', [
      'Você pode, nos termos do art. 18 da LGPD: confirmar a existência de '
          'tratamento, acessar e corrigir seus dados, pedir anonimização, '
          'bloqueio ou eliminação, portabilidade, informações sobre '
          'compartilhamento e revogar consentimentos.',
      'No aplicativo, você edita seus dados em Perfil e exclui a conta em '
          'Conta e privacidade. Demais pedidos: ${LegalPending.email}.',
      'Você também pode apresentar reclamação à Autoridade Nacional de '
          'Proteção de Dados (ANPD).',
    ]),
    LegalSection('7. Segurança', [
      'Usamos conexões criptografadas, regras de acesso no banco de dados (cada '
          'pessoa lê apenas o que lhe diz respeito) e verificação de e-mail. '
          'Nenhum sistema é totalmente imune a incidentes; em caso de incidente '
          'relevante, os titulares e a ANPD serão comunicados conforme a lei.',
    ]),
    LegalSection('8. Crianças e adolescentes', [
      'Regras aplicáveis a alunos menores de idade: ${LegalPending.minimumAge}.',
    ]),
    LegalSection('9. Alterações', [
      'Esta Política pode ser atualizada. Mudanças relevantes serão avisadas no '
          'aplicativo e um novo aceite será solicitado.',
    ]),
  ],
);
