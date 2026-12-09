#!/usr/bin/env bash
set -u

script_dir=$(cd "$(dirname "$0")" && pwd)
source "$script_dir/rapport-decision.sh"

if [[ $# -lt 3 || $# -gt 4 ]]; then
    printf 'Usage : bash %s INVENTAIRE JOURNAL ENVIRONNEMENT [JOURNAL_RESTAURATIONS]\n' "$0" >&2
    exit 2
fi

inventaire=$1
journal=$2
environnement=$3
restaurations=${4:-}

if [[ ! -r "$inventaire" || ! -r "$journal" ]]; then
    printf 'Inventaire ou journal illisible.\n' >&2
    exit 2
fi

if [[ -n "$restaurations" && ! -r "$restaurations" ]]; then
    printf 'Journal des restaurations illisible.\n' >&2
    exit 2
fi

code_awk=0
sortie_awk=$(awk -F '\t' -v environnement="$environnement" -v avec_restaurations="${restaurations:+1}" '
    { sub(/\r$/, "") }

    FNR == NR {
        if ($0 != "" && !($0 in attendu)) {
            attendu[$0] = 1
            ordre[++nombre] = $0
        }
        next
    }

    FILENAME == ARGV[2] {
        if ($3 in attendu && $2 == environnement) {
            if (!($3 in heure) || $1 >= heure[$3]) {
                heure[$3] = $1
                statut[$3] = $4
                id_sauvegarde[$3] = $5
            }
        }
        next
    }

    avec_restaurations == "1" && FILENAME == ARGV[3] {
        if ($2 == environnement && $3 == "inscriptions" && ("inscriptions" in id_sauvegarde) && id_sauvegarde["inscriptions"] != "" && $4 == id_sauvegarde["inscriptions"]) {
            if (!("inscriptions" in heure_rest) || $1 >= heure_rest["inscriptions"]) {
                heure_rest["inscriptions"] = $1
                statut_rest["inscriptions"] = $5
            }
        }
        next
    }

    END {
        if (nombre == 0) {
            print "Inventaire vide." > "/dev/stderr"
            exit 2
        }
        id_cible = "non-applicable"
        raison = ""
        for (i = 1; i <= nombre; i++) {
            service = ordre[i]
            if (!(service in statut)) {
                printf "%s : ABSENT\n", service
                if (raison == "") {
                    raison = "sauvegarde absente pour " service " en " environnement
                }
                continue
            }
            if (service == "inscriptions") {
                id_cible = (id_sauvegarde[service] != "" ? id_sauvegarde[service] : "inconnu")
                if (statut[service] != "OK") {
                    printf "%s : %s (%s)\n", service, statut[service], heure[service]
                    raison = "sauvegarde " statut[service] " pour inscriptions en " environnement
                } else if (!("inscriptions" in statut_rest)) {
                    printf "%s : STOP - sauvegarde OK (%s, id=%s) mais preuve de restauration absente pour cet identifiant en %s\n",
                        service, heure[service], id_cible, environnement
                    raison = "preuve de restauration manquante en " environnement " pour " id_cible
                } else if (statut_rest[service] != "OK") {
                    printf "%s : STOP - sauvegarde OK (%s, id=%s) mais restauration %s (%s) en %s\n",
                        service, heure[service], id_cible, statut_rest[service], heure_rest[service], environnement
                    raison = "preuve de restauration en " statut_rest[service] " (" heure_rest[service] ") en " environnement " pour " id_cible
                } else {
                    printf "%s : OK (%s, id=%s, restauration OK à %s en %s)\n",
                        service, heure[service], id_cible, heure_rest[service], environnement
                    raison = "preuve de restauration OK (" heure_rest[service] ") retenue en " environnement " pour " id_cible
                    succes++
                }
            } else {
                printf "%s : %s (%s)\n", service, statut[service], heure[service]
                if (statut[service] == "OK") {
                    succes++
                } else if (raison == "") {
                    raison = "sauvegarde " statut[service] " pour " service " en " environnement
                }
            }
        }
        verdict = (succes == nombre ? "GO" : "STOP")
        if (verdict == "GO" && raison == "") {
            raison = "tous les services attendus sont OK en " environnement
        }
        printf "%s : %d/%d sauvegardes OK (%s)\n", verdict, succes, nombre, environnement
        printf "__DECISION__\t%s\t%s\t%s\t%s\n", verdict, environnement, id_cible, raison
        exit (succes == nombre ? 0 : 1)
    }
' "$inventaire" "$journal" ${restaurations:+"$restaurations"}) || code_awk=$?

if [[ "$code_awk" -eq 2 ]]; then
    exit 2
fi

ligne_decision=$(printf '%s\n' "$sortie_awk" | grep '^__DECISION__' || true)
printf '%s\n' "$sortie_awk" | grep -v '^__DECISION__'

if [[ -n "$ligne_decision" ]]; then
    IFS=$'\t' read -r _ verdict env_dec id_dec raison_dec <<< "$ligne_decision"
    afficher_rapport_decision "$verdict" "$env_dec" "$id_dec" "$raison_dec"
fi

exit "$code_awk"