#!/usr/bin/env bash

afficher_rapport_decision() {
    local verdict=$1
    local environnement=$2
    local identifiant=$3
    local raison=$4

    printf 'Decision : %s | Environnement : %s | Identifiant : %s | Motif : %s\n' \
        "$verdict" "$environnement" "$identifiant" "$raison"
}