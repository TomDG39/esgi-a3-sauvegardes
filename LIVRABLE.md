# Git A3 · Contrôle des sauvegardes d’Inscriptions


- Projet réalisé en solo
- URL de notre dépôt GitHub public : https://github.com/TomDG39/esgi-a3-sauvegardes.git
- Participant 1 · Nom : Dupré-Gutierrez · Prénom : Tom · Compte GitHub : TomDG39


## Partie 1 · Version figée à 11 h 50

### Q1 · Travail avec l’IA

- Consigne donnée et contrainte à préserver : J'ai demandé à l'IA de modifier `scripts/verifier-sauvegardes.sh` et `config/services-production.txt` pour vérifier la sauvegarde d'`inscriptions` ainsi que son essai de restauration sur le même identifiant (`INS-20261209-001`). La contrainte était de garder les 3 arguments de base (`INVENTAIRE`, `JOURNAL`, `ENVIRONNEMENT`), d'ajouter un 4e argument facultatif pour le journal des restaurations, de ne pas casser les contrôles existants sur `portail` et `connexion`, et d'indiquer clairement la raison du blocage en cas de `STOP`.
- Proposition retenue ou corrigée, test exécuté et résultat observé : J'ai gardé la structure `awk` du script en ajoutant la lecture de l'identifiant de sauvegarde en colonne 5 de `journaux/nuit.tsv` pour le comparer avec la colonne 4 du journal des restaurations (et vérifier que le statut en colonne 5 est bien `OK`, en gérant aussi les fins de ligne Windows `\r`). J'ai lancé `bash tests/test-controle.sh` et retesté les 3 journaux un par un : les 3 anciens tests (`portail` et `connexion`) et les 3 nouveaux tests pour `inscriptions` passent tous sans erreur.

### Q2 · Commits et pull request

- Pour chaque membre : identifiant GitHub, SHA personnel, changement précis dans le diff et raison de ce découpage :
  - `TomDG39` · `336f407` : ajout de `inscriptions` dans `config/services-production.txt` et ajout de la vérification de restauration par identifiant dans `scripts/verifier-sauvegardes.sh`. J'ai fait ce premier commit uniquement pour la logique du script et la liste des services.
  - `TomDG39` · `6a59fbd` : ajout des 3 cas de test (`restaurations-ok.tsv`, `restaurations-absentes.tsv`, `restaurations-echec.tsv`) dans `tests/test-controle.sh`. J'ai séparé les tests dans un deuxième commit pour valider que le contrôle fonctionne bien indépendamment de sa modification.
- Lien de notre pull request : https://github.com/TomDG39/esgi-a3-sauvegardes/pull/1
- Retour reçu ou contrôle réellement rejoué en revue : Comme j'ai fait le TP en solo, j'ai retesté moi-même le script avant de fusionner (`bash scripts/verifier-sauvegardes.sh config/services-production.txt journaux/nuit.tsv production journaux/restaurations-echec.tsv`) et j'ai mis le retour dans la PR : le script détecte bien `restauration ECHEC (03:06)` sur l'identifiant `INS-20261209-001` et retourne `STOP : 2/3 sauvegardes OK (production)` avec le code de sortie `1`. La suite `bash tests/test-controle.sh` passe aussi intégralement.

### Q3 · Décision de livraison

- SHA du code testé avant la rédaction de cette réponse : `29edb94`
- Commandes, journaux, verdicts et codes de sortie :
  - `bash scripts/verifier-sauvegardes.sh config/services-production.txt journaux/nuit.tsv production journaux/restaurations-ok.tsv` → Verdict : `GO : 3/3 sauvegardes OK (production)` · Code de sortie : `0`
  - `bash scripts/verifier-sauvegardes.sh config/services-production.txt journaux/nuit.tsv production journaux/restaurations-absentes.tsv` → Verdict : `STOP : 2/3 sauvegardes OK (production)` (aucune preuve pour `INS-20261209-001`, le fichier ne contient que `INS-20261208-001`) · Code de sortie : `1`
  - `bash scripts/verifier-sauvegardes.sh config/services-production.txt journaux/nuit.tsv production journaux/restaurations-echec.tsv` → Verdict : `STOP : 2/3 sauvegardes OK (production)` (restauration en `ECHEC` à `03:06` sur `INS-20261209-001`) · Code de sortie : `1`
- Décision GO ou STOP et preuve éventuellement manquante : **GO** — les trois services attendus (`portail`, `connexion`, `inscriptions`) sont bien sauvegardés en `OK`, et sur le journal de restauration valide (`restaurations-ok.tsv`), l'essai de restauration d'`inscriptions` est bien `OK` pour l'identifiant exact `INS-20261209-001` (aucune preuve ne manque).