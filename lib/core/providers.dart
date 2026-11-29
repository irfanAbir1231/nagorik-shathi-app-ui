import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/application/auth_controller.dart';
import '../features/auth/data/google_auth.dart';
import 'config.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/chat/data/chat_repository.dart';
import '../features/plans/data/plan_repository.dart';
import '../features/saved/data/saved_repository.dart';
import '../features/opportunities/data/opportunity_repository.dart';
import 'network/api_client.dart';
import 'storage/app_cache.dart';
import 'storage/token_store.dart';

final tokenStoreProvider = Provider<TokenStore>((ref) => SecureTokenStore());

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    tokens: ref.watch(tokenStoreProvider),
    cache: ref.watch(appCacheProvider),
    // The refresh token was rejected: drop to the sign-in screen.
    onSessionExpired: () => ref.read(authControllerProvider.notifier).sessionExpired(),
  );
});

final googleAuthProvider = Provider<GoogleAuth>((ref) {
  return DeviceGoogleAuth(serverClientId: AppConfig.googleServerClientId);
});

/// Whether this build offers "Continue with Google".
final googleSignInEnabledProvider = Provider<bool>((ref) => AppConfig.googleServerClientId.isNotEmpty);

/// Whether this build offers email sign-up and sign-in.
final emailAuthEnabledProvider = Provider<bool>((ref) => AppConfig.emailAuth);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(api: ref.watch(apiClientProvider), tokens: ref.watch(tokenStoreProvider));
});

final opportunityRepositoryProvider = Provider<OpportunityRepository>((ref) {
  return OpportunityRepository(ref.watch(apiClientProvider));
});

final chatRepositoryProvider = Provider<ChatRepository>((ref) => ChatRepository(ref.watch(apiClientProvider)));

final savedRepositoryProvider = Provider<SavedRepository>((ref) => SavedRepository(ref.watch(apiClientProvider)));
final planRepositoryProvider = Provider<PlanRepository>((ref) => PlanRepository(ref.watch(apiClientProvider)));
