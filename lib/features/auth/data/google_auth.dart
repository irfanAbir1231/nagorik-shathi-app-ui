import 'package:google_sign_in/google_sign_in.dart';

/// The phone's Google account chooser. Behind an interface so tests need no
/// platform plugin.
abstract class GoogleAuth {
  /// An ID token for the account the person picked, or null if they closed the
  /// chooser. Throws when Google sign-in cannot complete.
  Future<String?> idToken();

  /// Forgets the picked account, so the next sign-in shows the chooser again.
  Future<void> signOut();
}

class DeviceGoogleAuth implements GoogleAuth {
  DeviceGoogleAuth({required this.serverClientId});

  /// The OAuth "Web application" client ID: the token is addressed to it, and
  /// the backend accepts no other.
  final String serverClientId;

  Future<void>? _ready;

  /// The plugin must be initialised exactly once; a failed attempt is retried.
  Future<void> _initialise() => _ready ??= GoogleSignIn.instance
          .initialize(serverClientId: serverClientId)
          .onError((Object error, StackTrace stack) {
        _ready = null;
        Error.throwWithStackTrace(error, stack);
      });

  @override
  Future<String?> idToken() async {
    await _initialise();
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final token = account.authentication.idToken;
      if (token == null) throw StateError('Google returned no ID token');
      return token;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }

  @override
  Future<void> signOut() async {
    if (serverClientId.isEmpty) return;
    await _initialise();
    await GoogleSignIn.instance.signOut();
  }
}
