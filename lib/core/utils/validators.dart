class Validators {
  Validators._();

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return 'E-posta girin';
    if (!_emailRegex.hasMatch(value.trim())) return 'Geçerli bir e-posta adresi girin (örn. ad@ornek.com)';
    return null;
  }

  static String? required(String? value, String message) {
    return (value == null || value.trim().isEmpty) ? message : null;
  }

  /// Turns a raw exception (Supabase/Postgrest/Auth/network) into a short,
  /// user-facing Turkish message instead of leaking stack-trace-looking text.
  static String friendlyError(Object error) {
    final message = error.toString().toLowerCase();

    if (message.contains('invalid login credentials')) {
      return 'E-posta veya şifre hatalı';
    }
    if (message.contains('email') &&
        (message.contains('invalid') || message.contains('valid format'))) {
      return 'Geçerli bir e-posta adresi girin';
    }
    if (message.contains('already been registered') || message.contains('already exists')) {
      return 'Bu e-posta adresi zaten kayıtlı';
    }
    if (message.contains('password') && message.contains('character')) {
      return 'Şifre en az 6 karakter olmalı';
    }
    if (message.contains('socketexception') ||
        message.contains('failed host lookup') ||
        message.contains('network')) {
      return 'İnternet bağlantısı yok, lütfen tekrar deneyin';
    }
    if (message.contains('bu işlem için baş hemşire yetkisi')) {
      return 'Bu işlem için baş hemşire yetkisi gerekli';
    }

    return 'Bir şeyler ters gitti, lütfen tekrar deneyin';
  }
}
