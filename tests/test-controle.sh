#!/usr/bin/env bash
set -eu

controle=scripts/verifier-sauvegardes.sh
inventaire=tests/fixtures/services-initial.txt

resultat=$(bash "$controle" "$inventaire" tests/fixtures/production-ok.tsv production)
printf '%s\n' "$resultat" | grep -Fxq 'GO : 2/2 sauvegardes OK (production)'
printf 'OK : les deux sauvegardes attendues sont présentes.\n'

code=0
resultat=$(bash "$controle" "$inventaire" tests/fixtures/production-incomplete.tsv production) || code=$?
[[ "$code" -eq 1 ]]
printf '%s\n' "$resultat" | grep -Fxq 'connexion : ABSENT'
printf '%s\n' "$resultat" | grep -Fxq 'STOP : 1/2 sauvegardes OK (production)'
printf 'OK : un service absent déclenche STOP.\n'

code=0
resultat=$(bash "$controle" "$inventaire" tests/fixtures/production-echec.tsv production) || code=$?
[[ "$code" -eq 1 ]]
printf '%s\n' "$resultat" | grep -Fxq 'connexion : ECHEC (01:07)'
printf '%s\n' "$resultat" | grep -Fxq 'STOP : 1/2 sauvegardes OK (production)'
printf 'OK : le dernier échec du service déclenche STOP.\n'

resultat=$(bash "$controle" config/services-production.txt journaux/nuit.tsv production journaux/restaurations-ok.tsv)
printf '%s\n' "$resultat" | grep -Fxq 'GO : 3/3 sauvegardes OK (production)'
printf 'OK : inscriptions sauvegarde et restauree avec le bon identifiant.\n'

code=0
resultat=$(bash "$controle" config/services-production.txt journaux/nuit.tsv production journaux/restaurations-absentes.tsv) || code=$?
[[ "$code" -eq 1 ]]
printf '%s\n' "$resultat" | grep -Fq 'preuve de restauration absente'
printf '%s\n' "$resultat" | grep -Fxq 'STOP : 2/3 sauvegardes OK (production)'
printf 'OK : preuve de restauration absente ou autre identifiant declenche STOP.\n'

code=0
resultat=$(bash "$controle" config/services-production.txt journaux/nuit.tsv production journaux/restaurations-echec.tsv) || code=$?
[[ "$code" -eq 1 ]]
printf '%s\n' "$resultat" | grep -Fq 'restauration ECHEC'
printf '%s\n' "$resultat" | grep -Fxq 'STOP : 2/3 sauvegardes OK (production)'
printf 'OK : echec de restauration declenche STOP.\n'

code=0
resultat=$(bash "$controle" config/services-production.txt journaux/nuit.tsv production journaux/restaurations-ticket.tsv) || code=$?
[[ "$code" -eq 1 ]]
printf '%s\n' "$resultat" | grep -Fxq 'STOP : 2/3 sauvegardes OK (production)'
printf '%s\n' "$resultat" | grep -Fxq 'Decision : STOP | Environnement : production | Identifiant : INS-20261209-001 | Motif : preuve de restauration en ECHEC (03:00) en production pour INS-20261209-001'
printf 'OK : le ticket ignore la preuve OK de recette et declenche STOP en production.\n'

resultat=$(bash "$controle" config/services-production.txt journaux/nuit.tsv production journaux/restaurations-temoin.tsv)
printf '%s\n' "$resultat" | grep -Fxq 'GO : 3/3 sauvegardes OK (production)'
printf '%s\n' "$resultat" | grep -Fxq 'Decision : GO | Environnement : production | Identifiant : INS-20261209-001 | Motif : preuve de restauration OK (03:00) retenue en production pour INS-20261209-001'
printf 'OK : le temoin sain valide GO avec environnement et identifiant retenus.\n'