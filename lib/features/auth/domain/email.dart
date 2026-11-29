/// Firebase's minimum.
const minPasswordLength = 6;

/// Something typed in the sign-in box is an email address, not a phone number,
/// as soon as it has an `@`.
bool looksLikeEmail(String value) => value.contains('@');

/// A loose check: the server and the confirmation link do the real one.
bool isValidEmail(String value) => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(value.trim());
