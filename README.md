# EnduroTune

Application Flutter pour garder l’historique des réglages de ses VTT d’enduro.

## MVP actuel

- Créer des fiches vélo.
- Modifier les fiches vélo, ajouter des composants et leurs numéros de série.
- Définir des paramètres de réglage libres avec leur unité (par exemple SAG en %).
- Enregistrer plusieurs modifications dans un même réglage daté, sans ressaisir
  les anciennes valeurs : elles sont déduites de l’historique, et la dernière
  valeur de chaque paramètre est affichée comme réglage actuel.
- Modifier un réglage existant, y compris sa date, ses paramètres, son avis et
  son commentaire.
- Ouvrir depuis un paramètre du vélo son historique de modifications, avec les
  dates, les valeurs, le terrain et le lieu.
- Renseigner pour chaque réglage le type de terrain et le lieu de la sortie.
- Exporter les vélos et/ou l’historique dans une sauvegarde JSON, puis importer
  les catégories choisies en remplacement ou en fusion.
- Noter chaque essai sur 5 et ajouter un commentaire.
- Consulter localement l’historique des réglages et la liste des vélos.

Les données sont stockées sur l’appareil. Les intégrations Strava et Trailforks
ne sont pas encore implémentées.

## Développement

Installer le SDK Flutter, puis exécuter :

```shell
flutter pub get
flutter run
```

Les tests se lancent avec `flutter test`.
