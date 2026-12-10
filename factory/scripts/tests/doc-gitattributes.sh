#!/usr/bin/env bash
# Tests du fichier .gitattributes de la racine (PRD 035, RG-24) : fins de ligne LF des scripts et des fichiers lus par les scripts.
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh
if section ".gitattributes : fins de ligne LF (PRD 035, issue 035-02)" .gitattributes \
  backlog.md docs/a.md docs/prd/b.md factory/scripts/statuts.table factory/docker/Dockerfile factory/docker/entree \
  factory/docker/blob.bin; then
# Le .gitattributes livré est posé dans un dépôt jetable (source), cloné avec core.autocrlf=true : la règle d'extraction de Windows.
# La copie est locale (deux dossiers de $ga_d), écrite avec « -C » : le contrôle « sans réseau » ca36 relit le texte de cette section et reste inchangé.
ga_d="$(mktemp -d "$racine_tmp/ga.XXXXXX")" && mkdir -p "$ga_d/source" "$ga_d/attributs" || exit 1
lire_depot "$depot" .gitattributes > "$ga_d/source/.gitattributes" 2>/dev/null
cp "$ga_d/source/.gitattributes" "$ga_d/attributs/.gitattributes" && git -C "$ga_d/attributs" init -q . || exit 1
ga_lf=(x.sh outil .factory.conf docs/a.md docs/prd/b.md backlog.md factory/scripts/statuts.table factory/docker/Dockerfile factory/docker/entree .gitignore)
ga_binaires=(image.png blob factory/docker/blob.bin) # avec et sans extension : octets nuls et CRLF
( cd "$ga_d/source" && for f in "${ga_lf[@]}" "${ga_binaires[@]}"; do mkdir -p "$(dirname "$f")"; done &&
  for f in "${ga_lf[@]}"; do printf 'un\ndeux\n' > "$f"; done && printf '#!/usr/bin/env bash\necho un\n' > outil &&
  for f in "${ga_binaires[@]}"; do printf 'a\000b\r\nz\nd\000\r\n' > "$f"; done && printf 'un\ndeux\n' > temoin.txt ) || exit 1
git -C "$ga_d/source" init -q -b develop . && git -C "$ga_d/source" -c core.autocrlf=false add -A &&
  git -C "$ga_d/source" -c user.name=g -c user.email=g@g commit -qm base &&
  git -C "$ga_d" clone -q -c core.autocrlf=true source clone || exit 1
ga_retours() { local f; for f in "${ga_lf[@]}"; do ! LC_ALL=C grep -q $'\r' "$ga_d/clone/$f" || echo "$f"; done; } # fichiers à retour chariot après extraction
ga_binaires_changes() { local f; for f in "${ga_binaires[@]}"; do cmp -s "$ga_d/source/$f" "$ga_d/clone/$f" || echo "$f"; done; }
verifier "ca33_temoin : un fichier non listé reçoit des retours chariot à l'extraction (core.autocrlf=true est bien appliqué)" 0 "" grep -q $'\r' "$ga_d/clone/temoin.txt"
verifier_exact "ca33_extraction : aucun retour chariot dans les scripts (dont sans extension) et les fichiers de données" 0 "" ga_retours
verifier_exact "ca33_binaires : inchangés octet pour octet à l'extraction" 0 "" ga_binaires_changes
for ga_f in "${ga_lf[@]}"; do printf 'un\r\ntrois\r\n' > "$ga_d/clone/$ga_f"; done
git -C "$ga_d/clone" add -A 2>/dev/null && git -C "$ga_d/clone" -c user.name=g -c user.email=g@g commit -qm crlf || exit 1
ga_enregistres() { # ga_enregistres <mot> : fichiers dont la version enregistrée n'est pas exactement « un », « <mot> », en LF
  local f; for f in "${ga_lf[@]}"; do git -C "$ga_d/clone" cat-file blob "HEAD:$f" | cmp -s - <(printf 'un\n%s\n' "$1") || echo "$f"; done
}
verifier_exact "ca33_enregistrement : une modification écrite en CRLF est enregistrée en LF" 0 "" ga_enregistres trois
for ga_f in "${ga_lf[@]}"; do printf 'un\r\nquatre\r\n' > "$ga_d/clone/$ga_f"; done
git -C "$ga_d/clone" -c core.autocrlf=false add -A 2>/dev/null && git -C "$ga_d/clone" -c user.name=g -c user.email=g@g commit -qm sans-autocrlf || exit 1
verifier_exact "ca33_enregistrement_sans_autocrlf : le fichier .gitattributes seul force LF à l'enregistrement" 0 "" ga_enregistres quatre

# Dépôt réel : la liste des fichiers versionnés (HEAD, ou les fichiers de la copie propre sans .git) et leur première ligne
ga_lister() { # ga_lister <dépôt> : ses fichiers versionnés, un par ligne, noms bruts (-z : sans lui, Git met un nom accentué entre guillemets)
  if depot_git "$1"; then git -C "$1" ls-tree -r -z --name-only HEAD | tr '\0' '\n'; else (cd "$1" && find . -type f -o -type l | sed 's|^\./||'); fi
}
ga_scripts() { # ga_scripts <dépôt> : parmi les chemins lus sur l'entrée standard, les *.sh et les fichiers ordinaires qui commencent par #!
  local f debut
  while IFS= read -r f; do
    case "$f" in *.sh) echo "$f"; continue ;; esac
    [ -f "$1/$f" ] && [ ! -L "$1/$f" ] || continue
    debut=""; IFS= LC_ALL=C read -r -n 2 debut < "$1/$f"; [ "$debut" != '#!' ] || echo "$f"
  done
}
mkdir "$ga_d/accent" && printf '#!/bin/sh\n' > "$ga_d/accent/été" && git -C "$ga_d/accent" init -q . && git -C "$ga_d/accent" add -A &&
  git -C "$ga_d/accent" -c user.name=g -c user.email=g@g commit -qm base || exit 1
ga_accent() { ga_lister "$ga_d/accent" | ga_scripts "$ga_d/accent"; }
verifier_exact "ca33_nom_accentue : un script au nom accentué n'échappe pas au relevé" 0 "été" ga_accent
ga_lister "$depot" > "$ga_d/fichiers"
ga_scripts "$depot" < "$ga_d/fichiers" > "$ga_d/scripts"
ga_sans_lf() { git -C "$ga_d/attributs" check-attr --stdin eol | grep -v ': eol: lf$' || true; } # lit des chemins, écrit ceux dont eol n'est pas lf
ga_scripts_reels() { ga_sans_lf < "$ga_d/scripts"; }
verifier "ca33_depot_reel_liste_relevee : elle contient factory/scripts/tests/run.sh" 0 "" grep -qx factory/scripts/tests/run.sh "$ga_d/scripts"
verifier_exact "ca33_depot_reel : eol=lf pour chaque fichier versionné *.sh ou commençant par #!, sans oubli" 0 "" ga_scripts_reels
ga_donnees_reelles() { grep -E '(\.conf|^backlog\.md|^docs/.*\.md|^factory/scripts/statuts.table|^factory/docker/.*|(^|/)\.gitignore)$' "$ga_d/fichiers" | ga_sans_lf; }
verifier_exact "ca33_depot_reel_donnees : eol=lf pour chaque fichier de données versionné de RG-24" 0 "" ga_donnees_reelles
rm -rf "$ga_d"
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
