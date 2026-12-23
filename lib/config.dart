/// Tout ce qu'il faut modifier pour adapter l'application à votre activité.
class Config {
  /// Nom affiché dans l'application.
  static const appName = 'Noujoum';
  static const tagline = 'Maisons d’hôtes';

  /// Devise affichée après les montants.
  static const currency = 'DH';

  /// Remplit l'application avec des maisons, chambres et réservations
  /// d'exemple, et affiche les accès de démonstration sur l'écran de connexion.
  /// Mettez `false` avant de publier l'application : au premier lancement,
  /// l'application demandera de créer le compte administrateur.
  static const demoMode = true;

  /// Nombre de jours pendant lesquels on peut réserver à l'avance.
  static const bookingWindowDays = 365;
}
