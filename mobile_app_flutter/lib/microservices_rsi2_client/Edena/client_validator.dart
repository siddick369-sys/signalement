// =============================================================
//  03_EDENA — Validation locale des identifiants (côté client)
//  Étape 3 du flux RSI 2
// =============================================================
class ValidationResult {
  final bool isValid;
  final String? error;
  const ValidationResult({required this.isValid, this.error});
}

class ClientValidator {
  static ValidationResult validate(String username, String password) {
    if (username.isEmpty) {
      return const ValidationResult(isValid: false, error: 'Identifiant obligatoire');
    }
    if (username.length < 3) {
      return const ValidationResult(isValid: false, error: 'Identifiant trop court (min. 3 caractères)');
    }
    final regex = RegExp(r'^[a-zA-Z0-9_\.-]+$');
    if (!regex.hasMatch(username)) {
      return const ValidationResult(isValid: false, error: 'Caractères non autorisés dans l\'identifiant');
    }
    if (password.isEmpty) {
      return const ValidationResult(isValid: false, error: 'Mot de passe obligatoire');
    }
    if (password.length < 6) {
      return const ValidationResult(isValid: false, error: 'Mot de passe trop court (min. 6 caractères)');
    }
    return const ValidationResult(isValid: true);
  }

  /// Validation complète pour le formulaire d'inscription
  static ValidationResult validateRegister(String username, String password, String confirmPassword) {
    final base = validate(username, password);
    if (!base.isValid) return base;
    if (confirmPassword.isEmpty) {
      return const ValidationResult(isValid: false, error: 'Veuillez confirmer votre mot de passe');
    }
    if (password != confirmPassword) {
      return const ValidationResult(isValid: false, error: 'Les mots de passe ne correspondent pas');
    }
    return const ValidationResult(isValid: true);
  }
}
