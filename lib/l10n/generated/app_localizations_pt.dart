// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get retry => 'Tentar novamente';

  @override
  String get retrying => 'Tentando…';

  @override
  String get loadErrorTitle => 'Não foi possível carregar';

  @override
  String get loading => 'Carregando';

  @override
  String get confirm => 'Confirmar';

  @override
  String get send => 'Enviar';

  @override
  String get remove => 'Remover';

  @override
  String get accept => 'Aceitar';

  @override
  String get decline => 'Recusar';

  @override
  String get you => 'Você';

  @override
  String get youLower => 'você';

  @override
  String get roleStudent => 'Aluno';

  @override
  String get roleTeacher => 'Professor';

  @override
  String participant(String role, String name) {
    return '$role: $name';
  }

  @override
  String timeRange(String start, String end) {
    return '$start às $end';
  }

  @override
  String dateAndTimeRange(String date, String start, String end) {
    return '$date, $start às $end';
  }

  @override
  String withReason(String text, String reason) {
    return '$text: “$reason”';
  }

  @override
  String sentence(String text) {
    return '$text.';
  }

  @override
  String meetingLink(String url) {
    return 'Reunião: $url';
  }

  @override
  String noteLabel(String note) {
    return 'Observação: $note';
  }

  @override
  String reasonLabel(String reason) {
    return 'Motivo: $reason';
  }

  @override
  String get reasonOptional => 'Motivo (opcional)';

  @override
  String get linkOpenError => 'Não foi possível abrir este link.';

  @override
  String get errorInvalidEmail => 'Informe um e-mail válido.';

  @override
  String get errorWeakPassword =>
      'A senha não atende aos requisitos. Use uma senha mais forte.';

  @override
  String get errorEmailInUse =>
      'Este e-mail já está cadastrado. Entre na sua conta ou recupere a senha.';

  @override
  String get errorInvalidCredential =>
      'Não foi possível entrar. Confira seu e-mail e sua senha.';

  @override
  String get errorUserDisabled =>
      'Esta conta foi desativada. Entre em contato com o suporte.';

  @override
  String get errorNetwork =>
      'Não foi possível conectar. Confira sua internet e tente novamente.';

  @override
  String get errorTooManyRequests =>
      'Muitas tentativas. Aguarde alguns minutos e tente novamente.';

  @override
  String get errorEmailSignInDisabled =>
      'O acesso por e-mail ainda não foi habilitado no Firebase deste aplicativo.';

  @override
  String get errorIndexBuilding =>
      'A busca está sendo preparada pelo servidor. Tente novamente em alguns minutos.';

  @override
  String get errorPermissionDenied =>
      'Não foi possível acessar seus dados. Verifique a sessão e a configuração das regras do aplicativo.';

  @override
  String get errorSessionExpired =>
      'Sua sessão precisa ser renovada. Saia e entre novamente.';

  @override
  String get errorGeneric =>
      'Não foi possível concluir agora. Tente novamente.';

  @override
  String get contractStatusPending => 'Pendente';

  @override
  String get contractStatusAccepted => 'Ativa';

  @override
  String get contractStatusDeclined => 'Recusada';

  @override
  String get contractStatusCancelled => 'Cancelada';

  @override
  String get contractStatusCompleted => 'Concluída';

  @override
  String get proposalStatusPending => 'Aguardando resposta';

  @override
  String get proposalStatusAccepted => 'Horário confirmado';

  @override
  String get proposalStatusDeclined => 'Recusada';

  @override
  String get proposalStatusChangeRequested => 'Alteração solicitada';

  @override
  String get proposalStatusCancelled => 'Aula cancelada';

  @override
  String get lessonStateScheduled => 'Agendada';

  @override
  String get lessonStateInProgress => 'Em andamento';

  @override
  String get lessonStateCompleted => 'Concluída';

  @override
  String get lessonStateCancelled => 'Cancelada';

  @override
  String get notificationRequestCreated => 'Nova solicitação de contratação';

  @override
  String get notificationRequestAccepted => 'Solicitação aceita';

  @override
  String get notificationRequestDeclined => 'Solicitação recusada';

  @override
  String get notificationRequestCancelled => 'Solicitação cancelada';

  @override
  String get notificationNewMessage => 'Nova mensagem';

  @override
  String get notificationProposalCreated => 'Nova proposta de horário';

  @override
  String get notificationProposalUpdated => 'Proposta de horário alterada';

  @override
  String get notificationProposalAccepted => 'Horário confirmado';

  @override
  String get notificationProposalDeclined => 'Proposta recusada';

  @override
  String get notificationProposalChangeRequested =>
      'Alteração de horário solicitada';

  @override
  String get notificationProposalCancelled => 'Aula cancelada';

  @override
  String get notificationEndRequested => 'Pedido de encerramento';

  @override
  String get notificationContractCompleted =>
      'Contratação concluída: avaliação disponível';

  @override
  String get noticesTitle => 'Avisos';

  @override
  String get markAllRead => 'Marcar todas como lidas';

  @override
  String get allCaughtUp => 'Tudo em dia.';

  @override
  String unreadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count não lidas',
      one: '1 não lida',
    );
    return '$_temp0';
  }

  @override
  String get unreadPrefix => 'Não lida. ';

  @override
  String get loadingNotices => 'Carregando avisos';

  @override
  String get noticesErrorTitle => 'Não foi possível carregar os avisos';

  @override
  String get noNotices => 'Nenhum aviso';

  @override
  String get noNoticesDescription =>
      'Solicitações, mensagens e horários aparecerão aqui em tempo real.';

  @override
  String get agendaTitle => 'Agenda de aulas';

  @override
  String get agendaUpcoming => 'Próximas';

  @override
  String agendaUpcomingCount(int count) {
    return 'Próximas ($count)';
  }

  @override
  String get agendaHistory => 'Histórico';

  @override
  String agendaHistoryCount(int count) {
    return 'Histórico ($count)';
  }

  @override
  String agendaHistoryCountMore(int count) {
    return 'Histórico ($count+)';
  }

  @override
  String get loadingAgenda => 'Carregando agenda';

  @override
  String get agendaErrorTitle => 'Não foi possível carregar a agenda';

  @override
  String get upcomingEmptyTitle => 'Nenhuma aula agendada';

  @override
  String get upcomingEmptyDescription =>
      'Horários confirmados no chat das contratações aparecem aqui.';

  @override
  String get historyEmptyTitle => 'Nenhuma aula no histórico';

  @override
  String get historyEmptyDescription =>
      'Aulas concluídas e canceladas ficam guardadas aqui.';

  @override
  String get historyLoadMore => 'Carregar mais aulas';

  @override
  String get historyLoadingMore => 'Carregando mais aulas';

  @override
  String get historyEnd => 'Não há mais aulas no histórico.';

  @override
  String get historyLoadError =>
      'Não foi possível carregar mais aulas do histórico.';

  @override
  String get myLessons => 'Minhas aulas';

  @override
  String get myLessonsSubtitle => 'Próximas aulas e histórico';

  @override
  String get nextLessons => 'Próximas aulas';

  @override
  String get noLessonScheduledNow => 'Nenhuma aula agendada no momento.';

  @override
  String get openAgenda => 'Ver agenda e histórico';

  @override
  String get lessonDetailsTitle => 'Detalhes da aula';

  @override
  String get loadingLesson => 'Carregando aula';

  @override
  String get lessonLoadError => 'Não foi possível carregar a aula';

  @override
  String get lessonNotFound => 'Aula não encontrada';

  @override
  String get lessonNotFoundDescription =>
      'Ela pode ter sido substituída por outra proposta.';

  @override
  String get meetingLinkMissing => 'O link da reunião ainda não foi informado.';

  @override
  String get cancelled => 'Cancelada';

  @override
  String cancelledBy(String name) {
    return 'Cancelada por $name';
  }

  @override
  String cancelledByAt(String name, String date) {
    return 'Cancelada por $name em $date';
  }

  @override
  String get lessonCompletedNote =>
      'Aula concluída. O registro fica guardado no histórico.';

  @override
  String get joinMeeting => 'Entrar na reunião';

  @override
  String get openChat => 'Abrir conversa';

  @override
  String get viewLesson => 'Ver aula';

  @override
  String get modeToBeAgreed => 'Modalidade a combinar';

  @override
  String get cancelLesson => 'Cancelar aula';

  @override
  String get cancelLessonQuestion => 'Cancelar aula?';

  @override
  String get cancelLessonHint => 'A outra parte será avisada';

  @override
  String get cancelLessonSuccess =>
      'Aula cancelada. A outra parte foi avisada e a aula ficou no histórico.';

  @override
  String get noLessonsForContract =>
      'Nenhuma aula agendada. Combine um horário pelo chat.';

  @override
  String contractHistoryLessons(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count aulas',
      one: '1 aula',
    );
    return 'Histórico: $_temp0';
  }

  @override
  String get reminderSoon => 'Sua aula começa em 30 minutos';

  @override
  String get reminderStarting => 'Sua aula está começando';

  @override
  String reminderLink(String url) {
    return 'Link: $url';
  }

  @override
  String get remindersSection => 'Lembretes de aula';

  @override
  String get closeNotice => 'Fechar aviso';

  @override
  String get confirmPresence => 'Confirmar presença';

  @override
  String get presenceConfirmedSuccess => 'Presença confirmada.';

  @override
  String get presenceConfirmedByYou => 'Você confirmou presença.';

  @override
  String presenceConfirmedBy(String name) {
    return '$name confirmou presença.';
  }

  @override
  String presenceNotConfirmed(String name) {
    return '$name ainda não confirmou presença.';
  }

  @override
  String get addToCalendar => 'Adicionar ao calendário';

  @override
  String get icsDownloaded =>
      'Arquivo de calendário (.ics) baixado. Abra-o para adicionar a aula à sua agenda.';

  @override
  String get icsCopied =>
      'Conteúdo do arquivo de calendário copiado. Cole em um arquivo .ics para importar na sua agenda.';

  @override
  String get repeatWeekly => 'Repetir semanalmente';

  @override
  String get repeatTitle => 'Repetir aula semanalmente';

  @override
  String repeatSubtitle(String name) {
    return 'Com $name, na mesma modalidade. Cada horário vai como proposta para aprovação.';
  }

  @override
  String get repeatWeekdays => 'Dias da semana';

  @override
  String get repeatStart => 'Início';

  @override
  String get repeatEnd => 'Término';

  @override
  String repeatWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count semanas',
      one: '1 semana',
    );
    return '$_temp0';
  }

  @override
  String get repeatPreview => 'Prévia';

  @override
  String get repeatNothing => 'Nenhum horário futuro com essas escolhas.';

  @override
  String get repeatOutsideAvailability =>
      'Fora da disponibilidade do professor';

  @override
  String get repeatConflict => 'Conflito com outra aula';

  @override
  String get repeatNotice =>
      'Horários com alerta não são enviados. O professor aprova ou recusa cada proposta; nada é confirmado automaticamente.';

  @override
  String repeatSend(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Enviar $count propostas',
      one: 'Enviar 1 proposta',
      zero: 'Nenhum horário para enviar',
    );
    return '$_temp0';
  }

  @override
  String repeatSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count propostas enviadas ao professor.',
      one: '1 proposta enviada ao professor.',
    );
    return '$_temp0';
  }

  @override
  String get repeatNote => 'Repetição semanal';

  @override
  String get summaryTitle => 'Resumo';

  @override
  String get summaryLoading => 'Carregando resumo';

  @override
  String get summaryLessonsThisWeek => 'Aulas nesta semana';

  @override
  String get summaryHours => 'Horas dadas (30 dias)';

  @override
  String get summaryActiveStudents => 'Alunos ativos';

  @override
  String get summaryPending => 'Solicitações pendentes';

  @override
  String get suggestionsTitle => 'Sugestões pela sua disponibilidade';

  @override
  String get suggestionsEmpty =>
      'Sem horários livres na sua disponibilidade nos próximos 14 dias.';

  @override
  String get offlineAgenda =>
      'Sem conexão: mostrando a última agenda carregada. Ela será atualizada quando a internet voltar.';

  @override
  String offlineSavedAt(String date) {
    return 'Dados de $date; podem estar desatualizados.';
  }

  @override
  String get chatTitleFallback => 'Conversa';

  @override
  String get chatUnavailableTitle => 'Conversa indisponível';

  @override
  String get chatUnavailableDescription =>
      'O chat é liberado quando o professor aceita a solicitação.';

  @override
  String get chatReadOnly =>
      'Contratação concluída: a conversa fica disponível somente para leitura.';

  @override
  String get chatLoadingMessages => 'Carregando mensagens';

  @override
  String get chatMessagesError => 'Não foi possível carregar as mensagens';

  @override
  String get chatEmpty => 'Nenhuma mensagem ainda.';

  @override
  String get chatSending => 'Enviando…';

  @override
  String get chatStatusSending => 'Enviando';

  @override
  String get chatStatusSent => 'Enviada';

  @override
  String get chatMessageSent => 'Mensagem enviada';

  @override
  String chatMessageFrom(String sender) {
    return 'Mensagem de $sender';
  }

  @override
  String chatLessonCancelled(String sender) {
    return '$sender cancelou a aula';
  }

  @override
  String chatLessonCancelledOn(String sender, String date) {
    return '$sender cancelou a aula de $date';
  }

  @override
  String chatContractAccepted(String sender) {
    return '$sender aceitou a contratação. Combinem os horários por aqui.';
  }

  @override
  String chatEndRequested(String sender) {
    return '$sender pediu o encerramento da contratação.';
  }

  @override
  String chatProposalUpdated(String sender) {
    return '$sender editou a proposta de horário.';
  }

  @override
  String chatProposalDeclined(String sender) {
    return '$sender recusou a proposta de horário';
  }

  @override
  String chatProposalChangeRequested(String sender) {
    return '$sender pediu alteração do horário';
  }

  @override
  String get lessonCancelledTitle => 'Aula cancelada';

  @override
  String get lessonConfirmedTitle => 'Horário confirmado';

  @override
  String confirmedBy(String name) {
    return 'Confirmado por $name';
  }

  @override
  String confirmedByAt(String name, String date) {
    return 'Confirmado por $name em $date';
  }

  @override
  String proposalBy(String author) {
    return 'Proposta de horário · $author';
  }

  @override
  String get proposalExpired => 'Horário vencido';

  @override
  String proposalVersion(int version) {
    return 'versão $version (editada)';
  }

  @override
  String proposalResponse(String note) {
    return 'Resposta: $note';
  }

  @override
  String get suggestOtherTime => 'Sugerir outro horário';

  @override
  String get requestChange => 'Solicitar alteração';

  @override
  String get editProposal => 'Editar proposta';

  @override
  String get confirmTimeTitle => 'Confirmar horário';

  @override
  String get confirmTimeQuestion => 'Confirmar horário?';

  @override
  String get meetingLinkOptional => 'Link da reunião (opcional)';

  @override
  String get changeRequestLabel => 'O que precisa mudar?';

  @override
  String get declineProposalTitle => 'Recusar proposta';

  @override
  String get proposalTimeConfirmed => 'Horário confirmado.';

  @override
  String get proposalDeclinedSuccess => 'Proposta recusada.';

  @override
  String get changeRequestSent => 'Pedido de alteração enviado.';

  @override
  String get suggestedOtherNote => 'Sugeriu outro horário';

  @override
  String get otherTimeSuggested => 'Novo horário sugerido.';

  @override
  String get proposalUpdatedSuccess => 'Proposta atualizada.';

  @override
  String get proposalSent => 'Proposta enviada.';

  @override
  String get chatStatusRead => 'Lida';

  @override
  String get quickReplyArriving => 'Chego em 5 minutos.';

  @override
  String get quickReplyReschedule => 'Podemos remarcar?';

  @override
  String get quickReplyTimeWorks => 'Esse horário funciona para mim.';

  @override
  String get quickReplyMaterial => 'Vou enviar o material.';

  @override
  String get quickReplyConfirmed => 'A aula foi confirmada.';

  @override
  String get quickReplyTooltip => 'Enviar esta resposta rápida';

  @override
  String get proposeTime => 'Propor horário';

  @override
  String get messageHint => 'Escreva uma mensagem';

  @override
  String get sendMessage => 'Enviar mensagem';

  @override
  String get contractsTitle => 'Contratações';

  @override
  String get requestsTitle => 'Solicitações de alunos';

  @override
  String get filterPending => 'Pendentes';

  @override
  String get filterActive => 'Ativas';

  @override
  String get filterHistory => 'Histórico';

  @override
  String filterWithCount(String label, int count) {
    return '$label ($count)';
  }

  @override
  String get loadingContracts => 'Carregando contratações';

  @override
  String get emptyRequestsNew => 'Nenhuma solicitação nova';

  @override
  String get emptyRequestsNewDescription =>
      'Quando um aluno solicitar uma contratação, ela aparecerá aqui.';

  @override
  String get emptyPending => 'Nenhuma solicitação pendente';

  @override
  String get emptyPendingDescription =>
      'Encontre um professor na busca e toque em “Contratar professor”.';

  @override
  String get emptyActive => 'Nenhuma contratação ativa';

  @override
  String get emptyActiveDescription =>
      'Contratações aceitas aparecem aqui, com acesso ao chat.';

  @override
  String get emptyHistory => 'Histórico vazio';

  @override
  String get emptyHistoryDescription =>
      'Contratações concluídas, recusadas ou canceladas ficam registradas aqui.';

  @override
  String get reviewHighlight => 'Abra para ver ou registrar sua avaliação';

  @override
  String get acceptRequestQuestion => 'Aceitar solicitação?';

  @override
  String get declineRequestQuestion => 'Recusar solicitação?';

  @override
  String acceptRequestMessage(String name) {
    return 'A contratação com $name ficará ativa e o chat será liberado.';
  }

  @override
  String declineRequestMessage(String name) {
    return '$name verá que a solicitação foi recusada.';
  }

  @override
  String get requestAcceptedSuccess =>
      'Solicitação aceita. O chat foi liberado.';

  @override
  String get requestDeclinedSuccess => 'Solicitação recusada.';

  @override
  String requestedAt(String date) {
    return 'Solicitada em $date';
  }

  @override
  String respondedAt(String date) {
    return 'Respondida em $date';
  }

  @override
  String completedAt(String date) {
    return 'Concluída em $date';
  }

  @override
  String get endAwaitingYou =>
      'Encerramento solicitado: aguarda sua confirmação';

  @override
  String get endAwaitingOther =>
      'Você pediu o encerramento: aguardando a outra parte';

  @override
  String get contractTitle => 'Contratação';

  @override
  String get contractUnavailable => 'Contratação indisponível';

  @override
  String get contractNotFound => 'Contratação não encontrada';

  @override
  String get contractNotFoundDescription => 'Ela pode ter sido removida.';

  @override
  String get studentMessage => 'Mensagem do aluno';

  @override
  String get viewStudentProfile => 'Ver perfil do aluno';

  @override
  String get viewTeacherProfile => 'Ver perfil do professor';

  @override
  String get awaitingTeacher => 'Aguardando a resposta do professor.';

  @override
  String get cancelRequest => 'Cancelar solicitação';

  @override
  String get cancelRequestQuestion => 'Cancelar solicitação?';

  @override
  String get cancelRequestMessage =>
      'O professor será avisado e você poderá solicitar novamente depois.';

  @override
  String get requestCancelledSuccess => 'Solicitação cancelada.';

  @override
  String get declinedInfo =>
      'O professor recusou esta solicitação. Você pode buscar outros professores.';

  @override
  String get cancelledInfo => 'Esta solicitação foi cancelada pelo aluno.';

  @override
  String get openChatAndTimes => 'Abrir conversa e horários';

  @override
  String get viewChatHistory => 'Ver histórico da conversa';

  @override
  String get endTitle => 'Encerramento';

  @override
  String get endExplanation =>
      'A contratação é concluída quando uma parte pede o encerramento e a outra confirma. As avaliações são liberadas depois disso.';

  @override
  String endRequestedByOther(String name) {
    return '$name pediu para encerrar a contratação.';
  }

  @override
  String endRequestedByYou(String name) {
    return 'Você pediu o encerramento. Aguardando a confirmação de $name.';
  }

  @override
  String get endContract => 'Encerrar contratação';

  @override
  String get requestEndQuestion => 'Pedir encerramento?';

  @override
  String requestEndMessage(String name) {
    return '$name terá 24 horas para aceitar ou rejeitar. Sem resposta nesse prazo, a contratação será encerrada automaticamente.';
  }

  @override
  String get requestEnd => 'Pedir encerramento';

  @override
  String get endRequestSent => 'Pedido de encerramento enviado.';

  @override
  String get confirmEnd => 'Confirmar encerramento';

  @override
  String get confirmEndQuestion => 'Confirmar encerramento?';

  @override
  String get confirmEndMessage =>
      'A contratação será concluída, o chat ficará somente para leitura e as avaliações serão liberadas.';

  @override
  String endCancelsLessons(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count aulas futuras confirmadas serão canceladas e ficarão no histórico, e a outra parte será avisada.',
      one:
          '1 aula futura confirmada será cancelada e ficará no histórico, e a outra parte será avisada.',
    );
    return '$_temp0';
  }

  @override
  String get contractCompletedSuccess => 'Contratação concluída.';

  @override
  String contractCompletedWithLessons(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Contratação concluída. $count aulas futuras foram canceladas.',
      one: 'Contratação concluída. 1 aula futura foi cancelada.',
    );
    return '$_temp0';
  }

  @override
  String get keepActive => 'Rejeitar e manter ativa';

  @override
  String get keptActive => 'Pedido rejeitado: a contratação continua ativa.';

  @override
  String get withdrawRequest => 'Retirar pedido';

  @override
  String get requestWithdrawn => 'Pedido retirado.';

  @override
  String yourReviewOf(String name) {
    return 'Sua avaliação de $name';
  }

  @override
  String get reviewTeacher => 'Avaliar professor';

  @override
  String get studentEvaluationDone => 'Avaliação do aluno registrada';

  @override
  String get studentEvaluationDoneBody =>
      'Ela é visível apenas para professores e não pode ser alterada.';

  @override
  String get evaluateStudent => 'Avaliar aluno (visível só para professores)';

  @override
  String get notificationEndRejected =>
      'Pedido de encerramento rejeitado: a contratação continua';

  @override
  String get notificationEndExpired =>
      'Contratação encerrada automaticamente (sem resposta em 24 horas)';

  @override
  String endDeadlineForYou(String date) {
    return 'Responda até $date. Sem resposta, a contratação será encerrada automaticamente.';
  }

  @override
  String endDeadlineForOther(String name, String date) {
    return '$name tem até $date para responder. Sem resposta, a contratação será encerrada automaticamente.';
  }

  @override
  String get endDeadlinePassed =>
      'O prazo de 24 horas terminou: a contratação está sendo encerrada.';

  @override
  String get endResolutionAccepted =>
      'Encerrada a pedido de uma das partes, com a concordância da outra.';

  @override
  String get endResolutionExpired =>
      'Encerrada automaticamente: o pedido de encerramento não foi respondido em 24 horas.';

  @override
  String get notificationAccountDeleted =>
      'Contratação encerrada: a outra pessoa excluiu a conta';

  @override
  String get contractClosedAccountDeleted =>
      'Contratação encerrada porque uma das contas foi excluída. O histórico continua disponível.';

  @override
  String get accountPrivacyTitle => 'Conta e privacidade';

  @override
  String termsAcceptedOn(String date) {
    return 'Termos e Política aceitos em $date.';
  }

  @override
  String get deleteAccount => 'Excluir minha conta';

  @override
  String get deleteAccountSubtitle =>
      'Apaga seus dados pessoais de forma permanente';

  @override
  String get termsUpdatedTitle =>
      'Atualizamos os Termos de Uso e a Política de Privacidade';

  @override
  String get termsUpdatedBody =>
      'Leia as novas versões. Para continuar usando o PertoProf, confirme que você as aceita.';

  @override
  String get acceptTerms => 'Li e aceito';

  @override
  String get termsAccepted => 'Aceite registrado.';

  @override
  String get deleteAccountHeadline => 'Excluir sua conta do PertoProf';

  @override
  String get deleteAccountPermanent =>
      'Esta ação é permanente e não pode ser desfeita. Para usar o PertoProf de novo, será preciso criar outra conta.';

  @override
  String get deleteAccountRemovedTitle => 'O que será apagado';

  @override
  String get deleteAccountRemovedBody =>
      'Seu cadastro e login, seu perfil de professor (que sai da busca) ou sua apresentação de aluno, favoritos, avisos e as avaliações privadas que você recebeu como aluno.';

  @override
  String get deleteAccountKeptTitle => 'O que fica, sem o seu nome';

  @override
  String get deleteAccountKeptBody =>
      'Para não apagar o histórico da outra pessoa, contratações, mensagens e aulas passadas continuam com o seu nome trocado por “Usuário removido”. Contratações em andamento são encerradas e aulas futuras canceladas, com aviso à outra parte. Avaliações públicas de professores não identificam o aluno e são mantidas.';

  @override
  String get deleteAccountUnderstood => 'Entendo que a exclusão é permanente.';

  @override
  String get deleteAccountPasswordLabel => 'Senha atual';

  @override
  String get deleteAccountPasswordHelper =>
      'Por segurança, confirme sua senha.';

  @override
  String get deleteAccountPasswordRequired =>
      'Digite sua senha para confirmar.';

  @override
  String get deleteAccountWrongPassword =>
      'Senha incorreta. Nenhum dado foi apagado.';

  @override
  String deleteAccountFailed(String error) {
    return 'A exclusão não terminou: $error Você pode tentar novamente; o que já foi feito não se repete.';
  }

  @override
  String get deleteAccountConfirm => 'Excluir minha conta definitivamente';

  @override
  String get deletionStepVerifying => 'Confirmando sua senha…';

  @override
  String get deletionStepContracts =>
      'Encerrando contratações e anonimizando o histórico…';

  @override
  String get deletionStepPersonalData => 'Apagando favoritos, avisos e perfil…';

  @override
  String get deletionStepLogin => 'Excluindo o acesso…';

  @override
  String get deleteAccountDone => 'Sua conta foi excluída.';

  @override
  String get deleteAccountClose => 'Concluir';

  @override
  String get savedSearches => 'Buscas salvas';

  @override
  String get savedSearchesHint =>
      'Ficam neste aparelho. Ao abrir o app, avisamos quando surgirem professores novos compatíveis (não há aviso com o app fechado).';

  @override
  String get saveCurrentSearch => 'Salvar a busca atual';

  @override
  String get saveSearchTitle => 'Salvar busca';

  @override
  String get saveSearchName => 'Nome da busca';

  @override
  String get saveSearch => 'Salvar';

  @override
  String get noSavedSearches => 'Nenhuma busca salva ainda.';

  @override
  String newTeachersFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count professores novos',
      one: '1 professor novo',
    );
    return '$_temp0';
  }

  @override
  String get savedSearchOptions => 'Opções da busca salva';

  @override
  String get updateSearchWithCurrent => 'Atualizar com a busca atual';

  @override
  String get renameSearch => 'Renomear';

  @override
  String get deleteSearch => 'Excluir';

  @override
  String get favoritesTitle => 'Favoritos';

  @override
  String get loadingFavorites => 'Carregando favoritos';

  @override
  String get noFavorites => 'Nenhum favorito ainda';

  @override
  String get noFavoritesDescription =>
      'Toque no coração na busca ou no perfil de um professor para salvá-lo aqui.';

  @override
  String get pausedProfile =>
      'Perfil pausado no momento: não aceita novas contratações';

  @override
  String get teacherUnavailable => 'Professor indisponível';

  @override
  String get teacherGone =>
      'Este professor não está mais disponível no PertoProf.';
}
