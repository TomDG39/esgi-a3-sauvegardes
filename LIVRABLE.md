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


## Partie 2 · Reprise sur incident avant 12 h 40

### Q4 · Première hypothèse et reproduction du ticket

- Hypothèse vérifiée en premier : En lisant le rapport de l'équipe de garde (qui indique `GO` en `production` pour `INS-20261209-001` alors qu'aucune preuve de restauration réussie n'est trouvée en production), mon hypothèse était que l'équipe s'était basée sur un essai réussi dans un autre environnement (comme la `recette`) plutôt qu'en `production`, ou que l'essai en `production` avait échoué. Pour le vérifier, j'ai lu `journaux/restaurations-ticket.tsv` et rejoué la commande du matin sur `production`.
- Résultat obtenu en rejouant le ticket sur la version du matin (`db73a04`) : La commande `bash scripts/verifier-sauvegardes.sh config/services-production.txt journaux/nuit.tsv production journaux/restaurations-ticket.tsv` affiche `inscriptions : STOP - sauvegarde OK (01:15, id=INS-20261209-001) mais restauration ECHEC (03:00)` puis `STOP : 2/3 sauvegardes OK (production)` avec le code de sortie `1`. Dans `restaurations-ticket.tsv`, la ligne `03:00	production	inscriptions	INS-20261209-001	ECHEC` justifie le `STOP` en production, alors que la ligne `03:25	recette	inscriptions	INS-20261209-001	OK` concerne uniquement `recette`.

### Q5 · Reprise depuis le commit du matin et changements réalisés

- Commit du matin repris : `db73a04` (branche `livraison-matin`, utilisée pour créer la branche `incident`).
- Changements effectués dans le contrôle :
  - Vérification du filtrage d'environnement dans `scripts/verifier-sauvegardes.sh` (`$2 == environnement`) pour garantir que seule une preuve en `production` est retenue, avec ajout d'un test prouvant que la preuve `OK` de `recette` est bien ignorée.
  - Création de la fonction `afficher_rapport_decision` dans un fichier séparé (`scripts/rapport-decision.sh`) recevant les 4 valeurs (`verdict`, `environnement`, `identifiant`, `raison`), et test direct de cette fonction dans `tests/test-rapport.sh` sur un exemple `GO` et un exemple `STOP`.
  - Appel de `afficher_rapport_decision` depuis `scripts/verifier-sauvegardes.sh` pour afficher l'environnement et l'identifiant retenu (ou manquant), et ajout des tests sur `restaurations-ticket.tsv` et `restaurations-temoin.tsv` dans `tests/test-controle.sh`.
- SHA des commits de reprise sur `incident` :
  - `b4f33b1` : ajout des journaux `restaurations-ticket.tsv` et `restaurations-temoin.tsv`
  - `dcabb20` : création de `scripts/rapport-decision.sh` et de son test direct `tests/test-rapport.sh`
  - `037c39a` : appel du rapport dans `scripts/verifier-sauvegardes.sh` et ajout des tests ticket et témoin dans `tests/test-controle.sh`

### Q6 · Résultats finaux et décision pour l’équipe de garde

- Résultats obtenus sur le ticket et le témoin sain :
  - `bash scripts/verifier-sauvegardes.sh config/services-production.txt journaux/nuit.tsv production journaux/restaurations-ticket.tsv` → Verdict : `STOP : 2/3 sauvegardes OK (production)` et `Decision : STOP | Environnement : production | Identifiant : INS-20261209-001 | Motif : preuve de restauration en ECHEC (03:00) en production pour INS-20261209-001` · Code de sortie : `1`
  - `bash scripts/verifier-sauvegardes.sh config/services-production.txt journaux/nuit.tsv production journaux/restaurations-temoin.tsv` → Verdict : `GO : 3/3 sauvegardes OK (production)` et `Decision : GO | Environnement : production | Identifiant : INS-20261209-001 | Motif : preuve de restauration OK (03:00) retenue en production pour INS-20261209-001` · Code de sortie : `0`
- Décision transmise à l’équipe de garde : **STOP — ne pas lancer la restauration d'`inscriptions` en production.** Bien que la sauvegarde `INS-20261209-001` soit valide, son essai de restauration en `production` a échoué à `03:00` (`ECHEC`) ; la preuve `OK` de `03:25` concerne uniquement l'environnement `recette` et ne garantit pas la restauration en production.

## Vérification finale

- [ok] Notre dépôt GitHub et ses branches s’ouvrent sans connexion.
- [ok] LIVRABLE.md est sur main avec les deux parties et les six réponses.
- [ok] Les SHA, la pull request et les résultats cités sont consultables.
- [ok] La branche du matin pointe toujours sur le SHA figé à 11 h 50.
- [ok] Le dépôt contient seulement des données fictives et des preuves du TP.
- [ok] J’ai envoyé le lien avant 12 h 50 et conservé la référence du formulaire.