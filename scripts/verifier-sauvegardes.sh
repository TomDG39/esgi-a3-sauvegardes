#!/usr/bin/env bash
set -u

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

awk -F '\t' -v environnement="$environnement" -v avec_restaurations="${restaurations:+1}" '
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
        for (i = 1; i <= nombre; i++) {
            service = ordre[i]
            if (!(service in statut)) {
                printf "%s : ABSENT\n", service
                continue
            }
            if (service == "inscriptions") {
                if (statut[service] != "OK") {
                    printf "%s : %s (%s)\n", service, statut[service], heure[service]
                } else if (!("inscriptions" in statut_rest)) {
                    printf "%s : STOP - sauvegarde OK (%s, id=%s) mais preuve de restauration absente pour cet identifiant\n",
                        service, heure[service], id_sauvegarde[service]
                } else if (statut_rest[service] != "OK") {
                    printf "%s : STOP - sauvegarde OK (%s, id=%s) mais restauration %s (%s)\n",
                        service, heure[service], id_sauvegarde[service], statut_rest[service], heure_rest[service]
                } else {
                    printf "%s : OK (%s, id=%s, restauration OK à %s)\n",
                        service, heure[service], id_sauvegarde[service], heure_rest[service]
                    succes++
                }
            } else {
                printf "%s : %s (%s)\n", service, statut[service], heure[service]
                if (statut[service] == "OK") {
                    succes++
                }
            }
        }
        printf "%s : %d/%d sauvegardes OK (%s)\n",
            succes == nombre ? "GO" : "STOP", succes, nombre, environnement
        exit (succes == nombre ? 0 : 1)
    }
' "$inventaire" "$journal" ${restaurations:+"$restaurations"}