import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/firestore_provider.dart';
import '../../auth/application/auth_providers.dart';
import '../../contracts/application/contracts_providers.dart';
import '../../legal/domain/legal_documents.dart';
import '../../lessons/application/lessons_providers.dart';
import '../../lessons/data/agenda_cache.dart';
import '../data/account_service.dart';

final accountServiceProvider = Provider<AccountService>(
  (ref) => AccountService(
    ref.watch(firestoreProvider),
    ref.watch(authRepositoryProvider),
    ref.watch(contractsRepositoryProvider),
    ref.watch(reminderLogProvider),
    ref.watch(agendaCacheStoreProvider),
  ),
);

final termsUpdateNeededProvider = Provider<bool>((ref) {
  final accepted = ref.watch(profileProvider).value?.user.termsVersion;
  return accepted != null && accepted != legalDocumentsVersion;
});
