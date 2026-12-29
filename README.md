# Module Notes & Absences

## Lancer
1. Démarrer MongoDB (port 27017).
2. Optionnel, pour l'IA : définir la variable ANTHROPIC_API_KEY (sans clé : analyse par règles locales).
3. Backend : `cd backend` puis `mvn spring-boot:run` (Java 17+).
4. Mobile : `cd mobile`, `flutter create .`, `flutter pub get`, `flutter run`.
   En build release Android, ajouter la permission INTERNET au manifest.

## API
- GET /api/classes, GET /api/etudiants?classe=X
- GET ?etudiantId=X, POST, PUT /{id}, DELETE /{id} sur /api/notes et /api/absences
- GET /api/ia/analyse/{etudiantId}

## Intégration avec l'équipe
- `Etudiant` est provisoire : utiliser la collection du module étudiants (mêmes ids).
- Pas d'authentification : à brancher sur le module login, puis limiter chaque enseignant à ses classes.
