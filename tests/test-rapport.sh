#!/usr/bin/env bash
set -eu

source scripts/rapport-decision.sh

sortie_go=$(afficher_rapport_decision "GO" "production" "INS-20261209-001" "preuve de restauration OK retenue en production pour INS-20261209-001")
printf '%s\n' "$sortie_go" | grep -Fxq 'Decision : GO | Environnement : production | Identifiant : INS-20261209-001 | Motif : preuve de restauration OK retenue en production pour INS-20261209-001'
printf 'OK : affichage direct du verdict GO valide.\n'

sortie_stop=$(afficher_rapport_decision "STOP" "production" "INS-20261209-001" "preuve de restauration en ECHEC en production pour INS-20261209-001")
printf '%s\n' "$sortie_stop" | grep -Fxq 'Decision : STOP | Environnement : production | Identifiant : INS-20261209-001 | Motif : preuve de restauration en ECHEC en production pour INS-20261209-001'
printf 'OK : affichage direct du verdict STOP valide.\n'