#!/usr/bin/env bash
# Rappel de release (PRD 019) : la version de develop a-t-elle un tag local ?
#
# Usage : scripts/release-en-attente.sh      (sans argument ; lecture seule, sans réseau)
# Le fichier de version est désigné par la clé VERSION_FILE (vide = aucun rappel).
# Code de sortie : 0 ; 1 si le calcul est impossible ; 64 si un argument est fourni.
set -uo pipefail

racine="$(cd "$(dirname "$0")/.." && pwd)"
dossier_scripts="$(cd "$(dirname "$0")" && pwd)"
cd "$racine" || exit 1
# shellcheck source=lib-config.sh
. "$dossier_scripts/lib-config.sh"

[ $# -eq 0 ] || { echo "Usage : scripts/release-en-attente.sh" >&2; exit 64; }

config_valeur_exacte VERSION_FILE "$VERSION_FILE_DEFAUT"
if [ -z "$CONFIG_VALEUR" ]; then echo "RELEASE : aucun fichier de version configuré"; exit 0; fi
