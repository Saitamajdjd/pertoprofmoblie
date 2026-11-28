import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('pt')];

  /// Geral
  ///
  /// In pt, this message translates to:
  /// **'Tentar novamente'**
  String get retry;

  /// Geral
  ///
  /// In pt, this message translates to:
  /// **'Tentando…'**
  String get retrying;

  /// Geral
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível carregar'**
  String get loadErrorTitle;

  /// Geral
  ///
  /// In pt, this message translates to:
  /// **'Carregando'**
  String get loading;

  /// Geral
  ///
  /// In pt, this message translates to:
  /// **'Confirmar'**
  String get confirm;

  /// Geral
  ///
  /// In pt, this message translates to:
  /// **'Enviar'**
  String get send;

  /// Geral
  ///
  /// In pt, this message translates to:
  /// **'Remover'**
  String get remove;

  /// Geral
  ///
  /// In pt, this message translates to:
  /// **'Aceitar'**
  String get accept;

  /// Geral
  ///
  /// In pt, this message translates to:
  /// **'Recusar'**
  String get decline;

  /// Geral
  ///
  /// In pt, this message translates to:
  /// **'Você'**
  String get you;

  /// Geral
  ///
  /// In pt, this message translates to:
  /// **'você'**
  String get youLower;

  /// Geral
  ///
  /// In pt, this message translates to:
  /// **'Aluno'**
  String get roleStudent;

  /// Geral
  ///
  /// In pt, this message translates to:
  /// **'Professor'**
  String get roleTeacher;

  /// Geral
  ///
  /// In pt, this message translates to:
  /// **'{role}: {name}'**
  String participant(String role, String name);

  /// Geral
  ///
  /// In pt, this message translates to:
  /// **'{start} às {end}'**
  String timeRange(String start, String end);

  /// Geral
  ///
  /// In pt, this message translates to:
  /// **'{date}, {start} às {end}'**
  String dateAndTimeRange(String date, String start, String end);

  /// Geral
  ///
  /// In pt, this message translates to:
  /// **'{text}: “{reason}”'**
  String withReason(String text, String reason);

  /// Geral
  ///
  /// In pt, this message translates to:
  /// **'{text}.'**
  String sentence(String text);

  /// Geral
  ///
  /// In pt, this message translates to:
  /// **'Reunião: {url}'**
  String meetingLink(String url);

  /// Geral
  ///
  /// In pt, this message translates to:
  /// **'Observação: {note}'**
  String noteLabel(String note);

  /// Geral
  ///
  /// In pt, this message translates to:
  /// **'Motivo: {reason}'**
  String reasonLabel(String reason);

  /// Geral
  ///
  /// In pt, this message translates to:
  /// **'Motivo (opcional)'**
  String get reasonOptional;

  /// Geral
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível abrir este link.'**
  String get linkOpenError;

  /// Erros (mensagens do Firebase)
  ///
  /// In pt, this message translates to:
  /// **'Informe um e-mail válido.'**
  String get errorInvalidEmail;

  /// Erros (mensagens do Firebase)
  ///
  /// In pt, this message translates to:
  /// **'A senha não atende aos requisitos. Use uma senha mais forte.'**
  String get errorWeakPassword;

  /// Erros (mensagens do Firebase)
  ///
  /// In pt, this message translates to:
  /// **'Este e-mail já está cadastrado. Entre na sua conta ou recupere a senha.'**
  String get errorEmailInUse;

  /// Erros (mensagens do Firebase)
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível entrar. Confira seu e-mail e sua senha.'**
  String get errorInvalidCredential;

  /// Erros (mensagens do Firebase)
  ///
  /// In pt, this message translates to:
  /// **'Esta conta foi desativada. Entre em contato com o suporte.'**
  String get errorUserDisabled;

  /// Erros (mensagens do Firebase)
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível conectar. Confira sua internet e tente novamente.'**
  String get errorNetwork;

  /// Erros (mensagens do Firebase)
  ///
  /// In pt, this message translates to:
  /// **'Muitas tentativas. Aguarde alguns minutos e tente novamente.'**
  String get errorTooManyRequests;

  /// Erros (mensagens do Firebase)
  ///
  /// In pt, this message translates to:
  /// **'O acesso por e-mail ainda não foi habilitado no Firebase deste aplicativo.'**
  String get errorEmailSignInDisabled;

  /// Erros (mensagens do Firebase)
  ///
  /// In pt, this message translates to:
  /// **'A busca está sendo preparada pelo servidor. Tente novamente em alguns minutos.'**
  String get errorIndexBuilding;

  /// Erros (mensagens do Firebase)
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível acessar seus dados. Verifique a sessão e a configuração das regras do aplicativo.'**
  String get errorPermissionDenied;

  /// Erros (mensagens do Firebase)
  ///
  /// In pt, this message translates to:
  /// **'Sua sessão precisa ser renovada. Saia e entre novamente.'**
  String get errorSessionExpired;

  /// Erros (mensagens do Firebase)
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível concluir agora. Tente novamente.'**
  String get errorGeneric;

  /// Estados
  ///
  /// In pt, this message translates to:
  /// **'Pendente'**
  String get contractStatusPending;

  /// Estados
  ///
  /// In pt, this message translates to:
  /// **'Ativa'**
  String get contractStatusAccepted;

  /// Estados
  ///
  /// In pt, this message translates to:
  /// **'Recusada'**
  String get contractStatusDeclined;

  /// Estados
  ///
  /// In pt, this message translates to:
  /// **'Cancelada'**
  String get contractStatusCancelled;

  /// Estados
  ///
  /// In pt, this message translates to:
  /// **'Concluída'**
  String get contractStatusCompleted;

  /// Estados
  ///
  /// In pt, this message translates to:
  /// **'Aguardando resposta'**
  String get proposalStatusPending;

  /// Estados
  ///
  /// In pt, this message translates to:
  /// **'Horário confirmado'**
  String get proposalStatusAccepted;

  /// Estados
  ///
  /// In pt, this message translates to:
  /// **'Recusada'**
  String get proposalStatusDeclined;

  /// Estados
  ///
  /// In pt, this message translates to:
  /// **'Alteração solicitada'**
  String get proposalStatusChangeRequested;

  /// Estados
  ///
  /// In pt, this message translates to:
  /// **'Aula cancelada'**
  String get proposalStatusCancelled;

  /// Estados
  ///
  /// In pt, this message translates to:
  /// **'Agendada'**
  String get lessonStateScheduled;

  /// Estados
  ///
  /// In pt, this message translates to:
  /// **'Em andamento'**
  String get lessonStateInProgress;

  /// Estados
  ///
  /// In pt, this message translates to:
  /// **'Concluída'**
  String get lessonStateCompleted;

  /// Estados
  ///
  /// In pt, this message translates to:
  /// **'Cancelada'**
  String get lessonStateCancelled;

  /// Notificações
  ///
  /// In pt, this message translates to:
  /// **'Nova solicitação de contratação'**
  String get notificationRequestCreated;

  /// Notificações
  ///
  /// In pt, this message translates to:
  /// **'Solicitação aceita'**
  String get notificationRequestAccepted;

  /// Notificações
  ///
  /// In pt, this message translates to:
  /// **'Solicitação recusada'**
  String get notificationRequestDeclined;

  /// Notificações
  ///
  /// In pt, this message translates to:
  /// **'Solicitação cancelada'**
  String get notificationRequestCancelled;

  /// Notificações
  ///
  /// In pt, this message translates to:
  /// **'Nova mensagem'**
  String get notificationNewMessage;

  /// Notificações
  ///
  /// In pt, this message translates to:
  /// **'Nova proposta de horário'**
  String get notificationProposalCreated;

  /// Notificações
  ///
  /// In pt, this message translates to:
  /// **'Proposta de horário alterada'**
  String get notificationProposalUpdated;

  /// Notificações
  ///
  /// In pt, this message translates to:
  /// **'Horário confirmado'**
  String get notificationProposalAccepted;

  /// Notificações
  ///
  /// In pt, this message translates to:
  /// **'Proposta recusada'**
  String get notificationProposalDeclined;

  /// Notificações
  ///
  /// In pt, this message translates to:
  /// **'Alteração de horário solicitada'**
  String get notificationProposalChangeRequested;

  /// Notificações
  ///
  /// In pt, this message translates to:
  /// **'Aula cancelada'**
  String get notificationProposalCancelled;

  /// Notificações
  ///
  /// In pt, this message translates to:
  /// **'Pedido de encerramento'**
  String get notificationEndRequested;

  /// Notificações
  ///
  /// In pt, this message translates to:
  /// **'Contratação concluída: avaliação disponível'**
  String get notificationContractCompleted;

  /// Notificações
  ///
  /// In pt, this message translates to:
  /// **'Avisos'**
  String get noticesTitle;

  /// Notificações
  ///
  /// In pt, this message translates to:
  /// **'Marcar todas como lidas'**
  String get markAllRead;

  /// Notificações
  ///
  /// In pt, this message translates to:
  /// **'Tudo em dia.'**
  String get allCaughtUp;

  /// Notificações
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 não lida} other{{count} não lidas}}'**
  String unreadCount(int count);

  /// Notificações
  ///
  /// In pt, this message translates to:
  /// **'Não lida. '**
  String get unreadPrefix;

  /// Notificações
  ///
  /// In pt, this message translates to:
  /// **'Carregando avisos'**
  String get loadingNotices;

  /// Notificações
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível carregar os avisos'**
  String get noticesErrorTitle;

  /// Notificações
  ///
  /// In pt, this message translates to:
  /// **'Nenhum aviso'**
  String get noNotices;

  /// Notificações
  ///
  /// In pt, this message translates to:
  /// **'Solicitações, mensagens e horários aparecerão aqui em tempo real.'**
  String get noNoticesDescription;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Agenda de aulas'**
  String get agendaTitle;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Próximas'**
  String get agendaUpcoming;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Próximas ({count})'**
  String agendaUpcomingCount(int count);

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Histórico'**
  String get agendaHistory;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Histórico ({count})'**
  String agendaHistoryCount(int count);

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Histórico ({count}+)'**
  String agendaHistoryCountMore(int count);

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Carregando agenda'**
  String get loadingAgenda;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível carregar a agenda'**
  String get agendaErrorTitle;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma aula agendada'**
  String get upcomingEmptyTitle;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Horários confirmados no chat das contratações aparecem aqui.'**
  String get upcomingEmptyDescription;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma aula no histórico'**
  String get historyEmptyTitle;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Aulas concluídas e canceladas ficam guardadas aqui.'**
  String get historyEmptyDescription;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Carregar mais aulas'**
  String get historyLoadMore;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Carregando mais aulas'**
  String get historyLoadingMore;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Não há mais aulas no histórico.'**
  String get historyEnd;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível carregar mais aulas do histórico.'**
  String get historyLoadError;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Minhas aulas'**
  String get myLessons;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Próximas aulas e histórico'**
  String get myLessonsSubtitle;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Próximas aulas'**
  String get nextLessons;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma aula agendada no momento.'**
  String get noLessonScheduledNow;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Ver agenda e histórico'**
  String get openAgenda;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Detalhes da aula'**
  String get lessonDetailsTitle;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Carregando aula'**
  String get loadingLesson;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível carregar a aula'**
  String get lessonLoadError;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Aula não encontrada'**
  String get lessonNotFound;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Ela pode ter sido substituída por outra proposta.'**
  String get lessonNotFoundDescription;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'O link da reunião ainda não foi informado.'**
  String get meetingLinkMissing;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Cancelada'**
  String get cancelled;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Cancelada por {name}'**
  String cancelledBy(String name);

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Cancelada por {name} em {date}'**
  String cancelledByAt(String name, String date);

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Aula concluída. O registro fica guardado no histórico.'**
  String get lessonCompletedNote;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Entrar na reunião'**
  String get joinMeeting;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Abrir conversa'**
  String get openChat;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Ver aula'**
  String get viewLesson;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Modalidade a combinar'**
  String get modeToBeAgreed;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Cancelar aula'**
  String get cancelLesson;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Cancelar aula?'**
  String get cancelLessonQuestion;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'A outra parte será avisada'**
  String get cancelLessonHint;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Aula cancelada. A outra parte foi avisada e a aula ficou no histórico.'**
  String get cancelLessonSuccess;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma aula agendada. Combine um horário pelo chat.'**
  String get noLessonsForContract;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Histórico: {count, plural, =1{1 aula} other{{count} aulas}}'**
  String contractHistoryLessons(int count);

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Sua aula começa em 30 minutos'**
  String get reminderSoon;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Sua aula está começando'**
  String get reminderStarting;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Link: {url}'**
  String reminderLink(String url);

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Lembretes de aula'**
  String get remindersSection;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Fechar aviso'**
  String get closeNotice;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Confirmar presença'**
  String get confirmPresence;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Presença confirmada.'**
  String get presenceConfirmedSuccess;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Você confirmou presença.'**
  String get presenceConfirmedByYou;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'{name} confirmou presença.'**
  String presenceConfirmedBy(String name);

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'{name} ainda não confirmou presença.'**
  String presenceNotConfirmed(String name);

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Adicionar ao calendário'**
  String get addToCalendar;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Arquivo de calendário (.ics) baixado. Abra-o para adicionar a aula à sua agenda.'**
  String get icsDownloaded;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Conteúdo do arquivo de calendário copiado. Cole em um arquivo .ics para importar na sua agenda.'**
  String get icsCopied;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Repetir semanalmente'**
  String get repeatWeekly;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Repetir aula semanalmente'**
  String get repeatTitle;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Com {name}, na mesma modalidade. Cada horário vai como proposta para aprovação.'**
  String repeatSubtitle(String name);

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Dias da semana'**
  String get repeatWeekdays;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Início'**
  String get repeatStart;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Término'**
  String get repeatEnd;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 semana} other{{count} semanas}}'**
  String repeatWeeks(int count);

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Prévia'**
  String get repeatPreview;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Nenhum horário futuro com essas escolhas.'**
  String get repeatNothing;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Fora da disponibilidade do professor'**
  String get repeatOutsideAvailability;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Conflito com outra aula'**
  String get repeatConflict;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Horários com alerta não são enviados. O professor aprova ou recusa cada proposta; nada é confirmado automaticamente.'**
  String get repeatNotice;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =0{Nenhum horário para enviar} =1{Enviar 1 proposta} other{Enviar {count} propostas}}'**
  String repeatSend(int count);

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 proposta enviada ao professor.} other{{count} propostas enviadas ao professor.}}'**
  String repeatSent(int count);

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Repetição semanal'**
  String get repeatNote;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Resumo'**
  String get summaryTitle;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Carregando resumo'**
  String get summaryLoading;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Aulas nesta semana'**
  String get summaryLessonsThisWeek;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Horas dadas (30 dias)'**
  String get summaryHours;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Alunos ativos'**
  String get summaryActiveStudents;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Solicitações pendentes'**
  String get summaryPending;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Sugestões pela sua disponibilidade'**
  String get suggestionsTitle;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Sem horários livres na sua disponibilidade nos próximos 14 dias.'**
  String get suggestionsEmpty;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Sem conexão: mostrando a última agenda carregada. Ela será atualizada quando a internet voltar.'**
  String get offlineAgenda;

  /// Agenda e lembretes
  ///
  /// In pt, this message translates to:
  /// **'Dados de {date}; podem estar desatualizados.'**
  String offlineSavedAt(String date);

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Conversa'**
  String get chatTitleFallback;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Conversa indisponível'**
  String get chatUnavailableTitle;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'O chat é liberado quando o professor aceita a solicitação.'**
  String get chatUnavailableDescription;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Contratação concluída: a conversa fica disponível somente para leitura.'**
  String get chatReadOnly;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Carregando mensagens'**
  String get chatLoadingMessages;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível carregar as mensagens'**
  String get chatMessagesError;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma mensagem ainda.'**
  String get chatEmpty;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Enviando…'**
  String get chatSending;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Enviando'**
  String get chatStatusSending;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Enviada'**
  String get chatStatusSent;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Mensagem enviada'**
  String get chatMessageSent;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Mensagem de {sender}'**
  String chatMessageFrom(String sender);

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'{sender} cancelou a aula'**
  String chatLessonCancelled(String sender);

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'{sender} cancelou a aula de {date}'**
  String chatLessonCancelledOn(String sender, String date);

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'{sender} aceitou a contratação. Combinem os horários por aqui.'**
  String chatContractAccepted(String sender);

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'{sender} pediu o encerramento da contratação.'**
  String chatEndRequested(String sender);

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'{sender} editou a proposta de horário.'**
  String chatProposalUpdated(String sender);

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'{sender} recusou a proposta de horário'**
  String chatProposalDeclined(String sender);

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'{sender} pediu alteração do horário'**
  String chatProposalChangeRequested(String sender);

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Aula cancelada'**
  String get lessonCancelledTitle;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Horário confirmado'**
  String get lessonConfirmedTitle;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Confirmado por {name}'**
  String confirmedBy(String name);

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Confirmado por {name} em {date}'**
  String confirmedByAt(String name, String date);

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Proposta de horário · {author}'**
  String proposalBy(String author);

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Horário vencido'**
  String get proposalExpired;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'versão {version} (editada)'**
  String proposalVersion(int version);

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Resposta: {note}'**
  String proposalResponse(String note);

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Sugerir outro horário'**
  String get suggestOtherTime;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Solicitar alteração'**
  String get requestChange;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Editar proposta'**
  String get editProposal;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Confirmar horário'**
  String get confirmTimeTitle;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Confirmar horário?'**
  String get confirmTimeQuestion;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Link da reunião (opcional)'**
  String get meetingLinkOptional;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'O que precisa mudar?'**
  String get changeRequestLabel;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Recusar proposta'**
  String get declineProposalTitle;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Horário confirmado.'**
  String get proposalTimeConfirmed;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Proposta recusada.'**
  String get proposalDeclinedSuccess;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Pedido de alteração enviado.'**
  String get changeRequestSent;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Sugeriu outro horário'**
  String get suggestedOtherNote;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Novo horário sugerido.'**
  String get otherTimeSuggested;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Proposta atualizada.'**
  String get proposalUpdatedSuccess;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Proposta enviada.'**
  String get proposalSent;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Lida'**
  String get chatStatusRead;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Chego em 5 minutos.'**
  String get quickReplyArriving;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Podemos remarcar?'**
  String get quickReplyReschedule;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Esse horário funciona para mim.'**
  String get quickReplyTimeWorks;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Vou enviar o material.'**
  String get quickReplyMaterial;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'A aula foi confirmada.'**
  String get quickReplyConfirmed;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Enviar esta resposta rápida'**
  String get quickReplyTooltip;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Propor horário'**
  String get proposeTime;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Escreva uma mensagem'**
  String get messageHint;

  /// Chat e propostas
  ///
  /// In pt, this message translates to:
  /// **'Enviar mensagem'**
  String get sendMessage;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Contratações'**
  String get contractsTitle;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Solicitações de alunos'**
  String get requestsTitle;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Pendentes'**
  String get filterPending;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Ativas'**
  String get filterActive;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Histórico'**
  String get filterHistory;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'{label} ({count})'**
  String filterWithCount(String label, int count);

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Carregando contratações'**
  String get loadingContracts;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma solicitação nova'**
  String get emptyRequestsNew;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Quando um aluno solicitar uma contratação, ela aparecerá aqui.'**
  String get emptyRequestsNewDescription;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma solicitação pendente'**
  String get emptyPending;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Encontre um professor na busca e toque em “Contratar professor”.'**
  String get emptyPendingDescription;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma contratação ativa'**
  String get emptyActive;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Contratações aceitas aparecem aqui, com acesso ao chat.'**
  String get emptyActiveDescription;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Histórico vazio'**
  String get emptyHistory;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Contratações concluídas, recusadas ou canceladas ficam registradas aqui.'**
  String get emptyHistoryDescription;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Abra para ver ou registrar sua avaliação'**
  String get reviewHighlight;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Aceitar solicitação?'**
  String get acceptRequestQuestion;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Recusar solicitação?'**
  String get declineRequestQuestion;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'A contratação com {name} ficará ativa e o chat será liberado.'**
  String acceptRequestMessage(String name);

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'{name} verá que a solicitação foi recusada.'**
  String declineRequestMessage(String name);

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Solicitação aceita. O chat foi liberado.'**
  String get requestAcceptedSuccess;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Solicitação recusada.'**
  String get requestDeclinedSuccess;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Solicitada em {date}'**
  String requestedAt(String date);

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Respondida em {date}'**
  String respondedAt(String date);

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Concluída em {date}'**
  String completedAt(String date);

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Encerramento solicitado: aguarda sua confirmação'**
  String get endAwaitingYou;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Você pediu o encerramento: aguardando a outra parte'**
  String get endAwaitingOther;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Contratação'**
  String get contractTitle;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Contratação indisponível'**
  String get contractUnavailable;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Contratação não encontrada'**
  String get contractNotFound;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Ela pode ter sido removida.'**
  String get contractNotFoundDescription;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Mensagem do aluno'**
  String get studentMessage;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Ver perfil do aluno'**
  String get viewStudentProfile;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Ver perfil do professor'**
  String get viewTeacherProfile;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Aguardando a resposta do professor.'**
  String get awaitingTeacher;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Cancelar solicitação'**
  String get cancelRequest;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Cancelar solicitação?'**
  String get cancelRequestQuestion;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'O professor será avisado e você poderá solicitar novamente depois.'**
  String get cancelRequestMessage;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Solicitação cancelada.'**
  String get requestCancelledSuccess;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'O professor recusou esta solicitação. Você pode buscar outros professores.'**
  String get declinedInfo;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Esta solicitação foi cancelada pelo aluno.'**
  String get cancelledInfo;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Abrir conversa e horários'**
  String get openChatAndTimes;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Ver histórico da conversa'**
  String get viewChatHistory;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Encerramento'**
  String get endTitle;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'A contratação é concluída quando uma parte pede o encerramento e a outra confirma. As avaliações são liberadas depois disso.'**
  String get endExplanation;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'{name} pediu para encerrar a contratação.'**
  String endRequestedByOther(String name);

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Você pediu o encerramento. Aguardando a confirmação de {name}.'**
  String endRequestedByYou(String name);

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Encerrar contratação'**
  String get endContract;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Pedir encerramento?'**
  String get requestEndQuestion;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'{name} terá 24 horas para aceitar ou rejeitar. Sem resposta nesse prazo, a contratação será encerrada automaticamente.'**
  String requestEndMessage(String name);

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Pedir encerramento'**
  String get requestEnd;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Pedido de encerramento enviado.'**
  String get endRequestSent;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Confirmar encerramento'**
  String get confirmEnd;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Confirmar encerramento?'**
  String get confirmEndQuestion;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'A contratação será concluída, o chat ficará somente para leitura e as avaliações serão liberadas.'**
  String get confirmEndMessage;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 aula futura confirmada será cancelada e ficará no histórico, e a outra parte será avisada.} other{{count} aulas futuras confirmadas serão canceladas e ficarão no histórico, e a outra parte será avisada.}}'**
  String endCancelsLessons(int count);

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Contratação concluída.'**
  String get contractCompletedSuccess;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{Contratação concluída. 1 aula futura foi cancelada.} other{Contratação concluída. {count} aulas futuras foram canceladas.}}'**
  String contractCompletedWithLessons(int count);

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Rejeitar e manter ativa'**
  String get keepActive;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Pedido rejeitado: a contratação continua ativa.'**
  String get keptActive;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Retirar pedido'**
  String get withdrawRequest;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Pedido retirado.'**
  String get requestWithdrawn;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Sua avaliação de {name}'**
  String yourReviewOf(String name);

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Avaliar professor'**
  String get reviewTeacher;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Avaliação do aluno registrada'**
  String get studentEvaluationDone;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Ela é visível apenas para professores e não pode ser alterada.'**
  String get studentEvaluationDoneBody;

  /// Contratações
  ///
  /// In pt, this message translates to:
  /// **'Avaliar aluno (visível só para professores)'**
  String get evaluateStudent;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Pedido de encerramento rejeitado: a contratação continua'**
  String get notificationEndRejected;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Contratação encerrada automaticamente (sem resposta em 24 horas)'**
  String get notificationEndExpired;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Responda até {date}. Sem resposta, a contratação será encerrada automaticamente.'**
  String endDeadlineForYou(String date);

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'{name} tem até {date} para responder. Sem resposta, a contratação será encerrada automaticamente.'**
  String endDeadlineForOther(String name, String date);

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'O prazo de 24 horas terminou: a contratação está sendo encerrada.'**
  String get endDeadlinePassed;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Encerrada a pedido de uma das partes, com a concordância da outra.'**
  String get endResolutionAccepted;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Encerrada automaticamente: o pedido de encerramento não foi respondido em 24 horas.'**
  String get endResolutionExpired;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Contratação encerrada: a outra pessoa excluiu a conta'**
  String get notificationAccountDeleted;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Contratação encerrada porque uma das contas foi excluída. O histórico continua disponível.'**
  String get contractClosedAccountDeleted;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Conta e privacidade'**
  String get accountPrivacyTitle;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Termos e Política aceitos em {date}.'**
  String termsAcceptedOn(String date);

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Excluir minha conta'**
  String get deleteAccount;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Apaga seus dados pessoais de forma permanente'**
  String get deleteAccountSubtitle;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Atualizamos os Termos de Uso e a Política de Privacidade'**
  String get termsUpdatedTitle;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Leia as novas versões. Para continuar usando o PertoProf, confirme que você as aceita.'**
  String get termsUpdatedBody;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Li e aceito'**
  String get acceptTerms;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Aceite registrado.'**
  String get termsAccepted;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Excluir sua conta do PertoProf'**
  String get deleteAccountHeadline;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Esta ação é permanente e não pode ser desfeita. Para usar o PertoProf de novo, será preciso criar outra conta.'**
  String get deleteAccountPermanent;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'O que será apagado'**
  String get deleteAccountRemovedTitle;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Seu cadastro e login, seu perfil de professor (que sai da busca) ou sua apresentação de aluno, favoritos, avisos e as avaliações privadas que você recebeu como aluno.'**
  String get deleteAccountRemovedBody;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'O que fica, sem o seu nome'**
  String get deleteAccountKeptTitle;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Para não apagar o histórico da outra pessoa, contratações, mensagens e aulas passadas continuam com o seu nome trocado por “Usuário removido”. Contratações em andamento são encerradas e aulas futuras canceladas, com aviso à outra parte. Avaliações públicas de professores não identificam o aluno e são mantidas.'**
  String get deleteAccountKeptBody;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Entendo que a exclusão é permanente.'**
  String get deleteAccountUnderstood;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Senha atual'**
  String get deleteAccountPasswordLabel;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Por segurança, confirme sua senha.'**
  String get deleteAccountPasswordHelper;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Digite sua senha para confirmar.'**
  String get deleteAccountPasswordRequired;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Senha incorreta. Nenhum dado foi apagado.'**
  String get deleteAccountWrongPassword;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'A exclusão não terminou: {error} Você pode tentar novamente; o que já foi feito não se repete.'**
  String deleteAccountFailed(String error);

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Excluir minha conta definitivamente'**
  String get deleteAccountConfirm;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Confirmando sua senha…'**
  String get deletionStepVerifying;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Encerrando contratações e anonimizando o histórico…'**
  String get deletionStepContracts;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Apagando favoritos, avisos e perfil…'**
  String get deletionStepPersonalData;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Excluindo o acesso…'**
  String get deletionStepLogin;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Sua conta foi excluída.'**
  String get deleteAccountDone;

  /// Conta e privacidade
  ///
  /// In pt, this message translates to:
  /// **'Concluir'**
  String get deleteAccountClose;

  /// Buscas salvas
  ///
  /// In pt, this message translates to:
  /// **'Buscas salvas'**
  String get savedSearches;

  /// Buscas salvas
  ///
  /// In pt, this message translates to:
  /// **'Ficam neste aparelho. Ao abrir o app, avisamos quando surgirem professores novos compatíveis (não há aviso com o app fechado).'**
  String get savedSearchesHint;

  /// Buscas salvas
  ///
  /// In pt, this message translates to:
  /// **'Salvar a busca atual'**
  String get saveCurrentSearch;

  /// Buscas salvas
  ///
  /// In pt, this message translates to:
  /// **'Salvar busca'**
  String get saveSearchTitle;

  /// Buscas salvas
  ///
  /// In pt, this message translates to:
  /// **'Nome da busca'**
  String get saveSearchName;

  /// Buscas salvas
  ///
  /// In pt, this message translates to:
  /// **'Salvar'**
  String get saveSearch;

  /// Buscas salvas
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma busca salva ainda.'**
  String get noSavedSearches;

  /// Buscas salvas
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 professor novo} other{{count} professores novos}}'**
  String newTeachersFound(int count);

  /// Buscas salvas
  ///
  /// In pt, this message translates to:
  /// **'Opções da busca salva'**
  String get savedSearchOptions;

  /// Buscas salvas
  ///
  /// In pt, this message translates to:
  /// **'Atualizar com a busca atual'**
  String get updateSearchWithCurrent;

  /// Buscas salvas
  ///
  /// In pt, this message translates to:
  /// **'Renomear'**
  String get renameSearch;

  /// Buscas salvas
  ///
  /// In pt, this message translates to:
  /// **'Excluir'**
  String get deleteSearch;

  /// Favoritos
  ///
  /// In pt, this message translates to:
  /// **'Favoritos'**
  String get favoritesTitle;

  /// Favoritos
  ///
  /// In pt, this message translates to:
  /// **'Carregando favoritos'**
  String get loadingFavorites;

  /// Favoritos
  ///
  /// In pt, this message translates to:
  /// **'Nenhum favorito ainda'**
  String get noFavorites;

  /// Favoritos
  ///
  /// In pt, this message translates to:
  /// **'Toque no coração na busca ou no perfil de um professor para salvá-lo aqui.'**
  String get noFavoritesDescription;

  /// Favoritos
  ///
  /// In pt, this message translates to:
  /// **'Perfil pausado no momento: não aceita novas contratações'**
  String get pausedProfile;

  /// Favoritos
  ///
  /// In pt, this message translates to:
  /// **'Professor indisponível'**
  String get teacherUnavailable;

  /// Favoritos
  ///
  /// In pt, this message translates to:
  /// **'Este professor não está mais disponível no PertoProf.'**
  String get teacherGone;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
