#!/usr/bin/env bash
# Tests de factory/scripts/release-en-attente.sh (un fichier de tests par script testé, PRD 022 ; PRD 019, issue 019-01).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "release-en-attente.sh (rappel de la release à faire quand develop change de version)" \
  factory/scripts/release-en-attente.sh factory/scripts/lib-config.sh factory/scripts/config-factory.sh factory/templates/.factory.conf .factory.conf scripts/release-en-attente.sh factory/VERSION docs/issues/ scripts/config-factory.sh scripts/dashboard.sh factory/scripts/dashboard.sh factory/ABSENT factory/LIEN factory/LIEN_DEDANS; then

# rel_* : dépôts jetables (branche develop, fichier de version factory/VERSION, clé VERSION_FILE réglée par .factory.conf) ; on s'y place.
rel_depot() { # rel_depot <version initiale> : un commit qui porte factory/VERSION
  garde_git rel_depot || return $?
  p="$(nouveau_projet)"; cd "$p" || exit 1
  git init -q -b develop .; rm -f docs/issues/[0-9]*.md
  printf 'VERSION_FILE=factory/VERSION\n' > .factory.conf
  rel_version "$1"
}
rel_version() { # rel_version <contenu> : écrit factory/VERSION (une ligne) et commite
  garde_ecriture rel_version || return $?
  printf '%s\n' "$1" > factory/VERSION; gd_ add factory/VERSION; gd_ commit -q -m "version $1"
}
rel_commits() { # rel_commits <n> : n commits vides sur la branche courante
  garde_ecriture rel_commits || return $?
  local i; for i in $(seq 1 "$1"); do gd_ commit -q --allow-empty -m "c$i"; done
}
rel_tag() { garde_ecriture rel_tag || return $?; gd_ tag "$@"; } # rel_tag <nom> [commit]
rel_cmd() { scripts/release-en-attente.sh "$@"; }
aucun_fichier="RELEASE : aucun fichier de version configuré"

# CA-08 : la clé VERSION_FILE (vide ou absente = aucun rappel ; ordre de priorité habituel)
rel_depot 1.29.0; rm -f .factory.conf
verifier_exact "ca08_clé absente : aucun fichier de version configuré, code 0" 0 "$aucun_fichier" rel_cmd
printf 'VERSION_FILE=\n' > .factory.conf
verifier_exact "ca08_clé vide : aucun fichier de version configuré, code 0" 0 "$aucun_fichier" rel_cmd
verifier_exact "ca08_config-factory.sh affiche VERSION_FILE vide" 0 "VERSION_FILE=" sh -c 'scripts/config-factory.sh | grep "^VERSION_FILE="'
printf 'VERSION_FILE=factory/VERSION\n' > .factory.conf
verifier_exact "ca08_config-factory.sh affiche la valeur effective du .factory.conf" 0 "VERSION_FILE=factory/VERSION" sh -c 'scripts/config-factory.sh | grep "^VERSION_FILE="'
verifier_exact "ca08_FACTORY_VERSION_FILE l'emporte sur .factory.conf" 0 "VERSION_FILE=autre/V" sh -c 'FACTORY_VERSION_FILE=autre/V scripts/config-factory.sh | grep "^VERSION_FILE="'
# CA-01 : develop en 1.29.0, tags v1.20.1 et v1.9.0, 3 commits depuis v1.20.1 ; CS-05 : les deux lignes de commande
rappel_ca01="RELEASE EN ATTENTE : develop est en version 1.29.0, sans tag local v1.29.0
Dernier tag local : v1.20.1 (3 commit(s) sur develop depuis)
À lancer par l'utilisateur, dans un dossier de travail sur main (la session ne fusionne pas dans main et ne tague pas) :
  git merge --no-ff develop
  git tag v1.29.0"
rel_depot 1.0.0; rel_tag v1.9.0; rel_commits 1; rel_tag v1.20.1; rel_version 1.29.0; rel_commits 2
verifier_exact "ca01_rappel exact : 1.29.0, dernier tag 1.20.1, 3 commits, code 0" 0 "$rappel_ca01" rel_cmd
ligne_de() { rel_cmd | sed -n "${1}p"; }
verifier_exact "cs05_ligne de fusion exacte" 0 "  git merge --no-ff develop" ligne_de 4
verifier_exact "cs05_ligne de tag exacte, chiffres seulement" 0 "  git tag v1.29.0" ligne_de 5
nb_lignes() { rel_cmd | wc -l | tr -d ' '; }
verifier_exact "cs05_le rappel fait cinq lignes, rien après la commande de tag" 0 "5" nb_lignes
ligne_tag_stricte() { rel_cmd | sed -n 5p | LC_ALL=C grep -Ex '  git tag v[0-9]+\.[0-9]+\.[0-9]+'; }
verifier_exact "cs05_la ligne de tag ne contient que des chiffres et des points après v" 0 "  git tag v1.29.0" ligne_tag_stricte

# CA-02 : la version est taguée
rel_tag v1.29.0
verifier_exact "ca02_tag v1.29.0 présent : une seule ligne, code 0" 0 "AUCUNE RELEASE EN ATTENTE : v1.29.0 est taguée" rel_cmd

# CA-03 : dernier tag = plus grande version au sens numérique, noms hors motif ignorés
rel_depot 1.29.0; rel_tag v1.9.0; rel_tag v1.10.0; rel_tag v1.2; rel_tag v1.20.0-rc1; rel_tag release-1; rel_commits 2
lignes_1_et_2() { rel_cmd | sed -n 1,2p; }
verifier_exact "ca03_dernier tag v1.10.0 (numérique ; v1.9.0, v1.2, rc et release-1 écartés)" 0 "RELEASE EN ATTENTE : develop est en version 1.29.0, sans tag local v1.29.0
Dernier tag local : v1.10.0 (2 commit(s) sur develop depuis)" lignes_1_et_2

# CA-04 : release faite selon le modèle (fusion --no-ff dans main, tag sur le commit de fusion, non ancêtre de develop), puis 2 commits sur develop
rel_depot 1.0.0; gd_ branch main; rel_version 1.28.0
gd_ checkout -q main; gd_ merge -q --no-ff develop -m "release 1.28.0"; rel_tag v1.28.0; gd_ checkout -q develop
rel_version 1.29.0; rel_commits 1
verifier_exact "ca04_tag sur le commit de fusion de main (hors develop) : 2 commits depuis" 0 "RELEASE EN ATTENTE : develop est en version 1.29.0, sans tag local v1.29.0
Dernier tag local : v1.28.0 (2 commit(s) sur develop depuis)" lignes_1_et_2

# CA-05 : aucun tag de version, 7 commits sur develop
rel_depot 1.29.0; rel_commits 6; rel_tag v1.2; rel_tag release-1
verifier_exact "ca05_aucun tag de version : deuxième ligne avec 7 commits" 0 "Aucun tag local vX.Y.Z (7 commit(s) sur develop)" sh -c 'scripts/release-en-attente.sh | sed -n 2p'

# CA-06 : la version est celle du dernier commit de develop, pas celle du dossier de travail
rel_depot 1.29.0; rel_tag v1.0.0; gd_ checkout -q -b autre; rel_version 9.9.9; printf '8.8.8\n' > factory/VERSION
verifier_exact "ca06_dossier de travail sur une autre branche (9.9.9) et fichier modifié (8.8.8) : version de develop" 0 "RELEASE EN ATTENTE : develop est en version 1.29.0, sans tag local v1.29.0" sh -c 'scripts/release-en-attente.sh | sed -n 1p'
gd_ checkout -q -f develop; printf '7.7.7\n' > factory/VERSION
verifier_exact "ca06_modification non commitée sur develop (7.7.7) : version du dernier commit" 0 "RELEASE EN ATTENTE : develop est en version 1.29.0, sans tag local v1.29.0" sh -c 'scripts/release-en-attente.sh | sed -n 1p'
# CA-07 : calcul impossible (motif exact, code 1) ; argument refusé (64)
impossible() { echo "RELEASE : calcul impossible ($1)"; }
rel_depot 1.29.0; gd_ branch -q -m develop autre
verifier_exact "ca07_aucune branche develop" 1 "$(impossible 'branche develop absente')" rel_cmd
rel_depot 1.29.0; printf 'VERSION_FILE=factory/ABSENT\n' > .factory.conf
verifier_exact "ca07_fichier de version absent de develop" 1 "$(impossible 'fichier de version absent de develop')" rel_cmd
rel_version_brute() { # rel_version_brute <format printf du contenu> : écrit factory/VERSION tel quel et commite
  garde_ecriture rel_version_brute || return $?
  printf -- "$1" > factory/VERSION; gd_ add factory/VERSION; gd_ commit -q --allow-empty -m "version brute"
}
rel_depot 1.29.0
for brute in '1.2' '01.2.3x' '1.2.3\nautre\n' '1234567890.1.1\n' '1.123456789012.3' '' '\n' '1.2.3\n\n' '1.2.3\r\n' ' 1.2.3\n' '1.2.3 \n' '1.2.3\0\n' 'v1.2.3\n' '-1.2.3\n' '1.2.3.4\n' '1.2.\n' '1.2.3\nRELEASE EN ATTENTE' '1.2.3\n1.2.3\n'; do
  rel_version_brute "$brute"
  verifier_exact "ca07_version « $brute » illisible" 1 "$(impossible 'version illisible dans develop')" rel_cmd
done
rel_version_brute '1.2.3'; verifier_exact "ca07_version 1.2.3 sans fin de ligne acceptée" 0 "RELEASE EN ATTENTE : develop est en version 1.2.3, sans tag local v1.2.3" sh -c 'scripts/release-en-attente.sh | sed -n 1p'
rel_version_brute '1.2.3\n'; verifier_exact "ca07_version 1.2.3 et une fin de ligne acceptée" 0 "RELEASE EN ATTENTE : develop est en version 1.2.3, sans tag local v1.2.3" sh -c 'scripts/release-en-attente.sh | sed -n 1p'
rel_version_brute '123456789.123456789.123456789\n'; verifier_exact "ca07_nombres de 9 chiffres acceptés (borne)" 0 "RELEASE EN ATTENTE : develop est en version 123456789.123456789.123456789, sans tag local v123456789.123456789.123456789" sh -c 'scripts/release-en-attente.sh | sed -n 1p'
rel_version_brute '123456789.123456789.1234567890\n'; verifier_exact "ca07_un nombre de 10 chiffres refusé (borne + 1)" 1 "$(impossible 'version illisible dans develop')" rel_cmd
verifier_exact "ca07_un argument : usage et code 64" 64 "Usage : scripts/release-en-attente.sh" rel_cmd --aide
verifier_exact "ca07_un argument vide : usage et code 64" 64 "Usage : scripts/release-en-attente.sh" rel_cmd ''

# CA-08 (suite) : ordre de priorité de la clé et fichiers livrés
rel_depot 1.29.0; printf 'VERSION_FILE=\n' > .factory.conf
premiere_ligne() { rel_cmd | sed -n 1p; }
verifier_exact "ca08_FACTORY_VERSION_FILE par-dessus un .factory.conf vide : calcul" 0 "RELEASE EN ATTENTE : develop est en version 1.29.0, sans tag local v1.29.0" env FACTORY_VERSION_FILE=factory/VERSION bash -c 'scripts/release-en-attente.sh | sed -n 1p'
printf 'VERSION_FILE=factory/VERSION\n' > .factory.conf
verifier_exact "ca08_FACTORY_VERSION_FILE vide par-dessus un .factory.conf réglé : aucun fichier de version" 0 "$aucun_fichier" env FACTORY_VERSION_FILE= scripts/release-en-attente.sh
printf 'VERSION_FILE=\n' > .factory.local.conf
verifier_exact "ca08_.factory.local.conf vide l'emporte sur .factory.conf" 0 "$aucun_fichier" rel_cmd
printf 'VERSION_FILE=factory/VERSION\n' > .factory.local.conf; printf 'VERSION_FILE=\n' > .factory.conf
verifier_exact "ca08_.factory.local.conf réglé l'emporte sur .factory.conf vide : calcul" 0 "RELEASE EN ATTENTE : develop est en version 1.29.0, sans tag local v1.29.0" premiere_ligne
rm -f .factory.local.conf
modele_cle() { lire_depot "$depot" factory/templates/.factory.conf | grep -B1 -x 'VERSION_FILE=' | head -n 1 | grep -q '^# ' && ! lire_depot "$depot" factory/templates/.factory.conf | grep -Eq '^VERSION_FILE=.'; }
verifier "ca08_le modèle .factory.conf présente VERSION_FILE vide, précédée d'un commentaire" 0 "" modele_cle
conf_depot() { lire_depot "$depot" .factory.conf | grep -x 'VERSION_FILE=factory/VERSION'; }
verifier_exact "ca08_le .factory.conf de ce dépôt règle VERSION_FILE à factory/VERSION" 0 "VERSION_FILE=factory/VERSION" conf_depot
lien_depot() { [ -L "$depot/scripts/release-en-attente.sh" ] && readlink "$depot/scripts/release-en-attente.sh"; } # sans git : la copie propre de fin-issue.sh n'a pas de .git
verifier_exact "ca08_scripts/release-en-attente.sh est un lien vers le script de la factory" 0 "../factory/scripts/release-en-attente.sh" lien_depot

# CS-02 : un fichier de version hostile est une donnée, jamais une instruction ni du HTML
rel_depot 1.29.0
page_sans_carte() { scripts/dashboard.sh --sortie "$racine_tmp/rel.html" >/dev/null 2>&1 && ! grep -qi 'Release en attente' "$racine_tmp/rel.html"; }
for brute in '<img src=x onerror=alert(1)>\n' '$(touch pwned)\n'; do
  rel_version_brute "$brute"
  verifier_exact "cs02_version hostile « $brute » : calcul impossible" 1 "$(impossible 'version illisible dans develop')" rel_cmd
  verifier "cs02_version hostile « $brute » : aucun fichier pwned créé" 0 "" test ! -e pwned
  verifier "cs02_version hostile « $brute » : la page n'a pas de section « Release en attente »" 0 "" page_sans_carte
done

# CS-04 : la clé VERSION_FILE ne sort pas du dépôt, sans lire le fichier visé
rel_depot 1.29.0
printf '6.6.6\n' > "$racine_tmp/VERSION"; printf '6.6.6\n' > "$racine_tmp/dehors.txt"
ln -s "$racine_tmp/dehors.txt" factory/LIEN; gd_ add factory/LIEN; gd_ commit -q -m lien
cle_de() { printf 'VERSION_FILE=%s\n' "$1" > .factory.conf; rel_cmd; }
hors="$(impossible 'fichier de version hors du dépôt')"
verifier_exact "cs04_../VERSION refusé (le fichier visé vaut 6.6.6)" 1 "$hors" cle_de '../VERSION'
verifier_exact "cs04_factory/../VERSION refusé" 1 "$hors" cle_de 'factory/../VERSION'
verifier_exact "cs04_/etc/hosts refusé" 1 "$hors" cle_de '/etc/hosts'
verifier_exact "cs04_chemin absolu vers un fichier valide hors du dépôt refusé" 1 "$hors" cle_de "$racine_tmp/dehors.txt"
long="factory/$(printf 'a%.0s' $(seq 1 247))"; verifier_exact "cs04_(le chemin d'essai fait 255 caractères)" 0 "255" echo "${#long}"
verifier_exact "cs04_chemin de 255 caractères accepté (absent de develop)" 1 "$(impossible 'fichier de version absent de develop')" cle_de "$long"
verifier_exact "cs04_chemin de 256 caractères refusé" 1 "$hors" cle_de "${long}a"
verifier_exact "cs04_lien symbolique suivi dans develop vers un fichier hors du dépôt : refusé" 1 "$hors" cle_de 'factory/LIEN'
# Un chemin qui désigne un dossier (ou s'écrit autrement qu'un fichier ordinaire) n'est pas un fichier de version : jamais le contenu du dossier
mkdir -p d; printf '4.4.4\n' > d/VERSION; ln -s VERSION factory/LIEN_DEDANS; gd_ add d factory/LIEN_DEDANS; gd_ commit -q -m "dossier et lien interne"
absent="$(impossible 'fichier de version absent de develop')"
verifier_exact "cs04_d/ (dossier, avec d/VERSION = 4.4.4) : jamais lu" 1 "$absent" cle_de 'd/'
verifier_exact "cs04_./d/VERSION : forme non canonique, absent de develop" 1 "$absent" cle_de './d/VERSION'
verifier_exact "cs04_d (le dossier lui-même) : absent de develop" 1 "$absent" cle_de 'd'
verifier_exact "cs04_d//VERSION : forme non canonique, absent de develop" 1 "$absent" cle_de 'd//VERSION'
verifier_exact "cs04_d/VERSION (même fichier, forme canonique) : accepté" 0 "RELEASE EN ATTENTE : develop est en version 4.4.4, sans tag local v4.4.4" sh -c 'printf "VERSION_FILE=d/VERSION\n" > .factory.conf; scripts/release-en-attente.sh | sed -n 1p'
verifier_exact "cs04_lien symbolique vers un fichier valide DANS le dépôt (1.29.0) : refusé, jamais suivi" 1 "$hors" cle_de 'factory/LIEN_DEDANS'
verifier_exact "cs04_valeur avec saut de ligne refusée" 1 "$hors" env "FACTORY_VERSION_FILE=factory/VERSION"$'\n'"x" scripts/release-en-attente.sh
verifier_exact "cs04_valeur avec caractère de contrôle refusée" 1 "$hors" env "FACTORY_VERSION_FILE=factory/"$'\t'"VERSION" scripts/release-en-attente.sh

# --- Carte « Release en attente » du dashboard (issue 019-02 : CA-09, CA-10, CA-11, CS-01, CS-03) ---
carte_page() { scripts/dashboard.sh --sortie "$racine_tmp/carte.html" >/dev/null 2>&1; } # code 0 attendu ; page dans $racine_tmp/carte.html
carte_nb() { grep -c '<section id="release-en-attente">' "$racine_tmp/carte.html" || true; }
carte_texte() { # texte de la section (balises retirées, titre h2 exclu)
  awk '/<section id="release-en-attente">/ { s = 1; next } s && /<\/section>/ { exit } s && /<h2>/ { next } s' "$racine_tmp/carte.html" | sed -e 's/<[^>]*>//g' -e "s/&#39;/'/g" -e 's/&quot;/"/g' -e 's/&lt;/</g' -e 's/&gt;/>/g' -e 's/&amp;/\&/g'
}
carte_apres_genere() { grep -A1 '^<p>Généré le ' "$racine_tmp/carte.html" | sed -n 2p; }
page_sans_date() { grep -v '^<p>Généré le ' "$racine_tmp/carte.html"; }
# Double de git : journalise la sous-commande de chaque appel (fichier $GIT_JOURNAL), refuse les sous-commandes réseau (code 97), sinon exécute le vrai git.
double_git() { # double_git : crée le double dans $racine_tmp/dbl ; PATH à préfixer par ce dossier
  garde_ecriture double_git || return $?
  mkdir -p "$racine_tmp/dbl"; real_git="$(command -v git)"
  cat > "$racine_tmp/dbl/git" <<STUB
#!/bin/bash
sub=""; skip=0
for a in "\$@"; do
  if [ "\$skip" = 1 ]; then skip=0; continue; fi
  case "\$a" in -C|-c) skip=1 ;; -*) ;; *) sub="\$a"; break ;; esac
done
printf '%s\n' "\$sub" >> "\$GIT_JOURNAL"
case "\$sub" in fetch|ls-remote|push|remote|pull|clone) echo "double git : sous-commande réseau refusée (\$sub)" >&2; exit 97 ;; esac
exec "$real_git" "\$@"
STUB
  chmod +x "$racine_tmp/dbl/git"
}
double_git
avec_double() { GIT_JOURNAL="$racine_tmp/journal" PATH="$racine_tmp/dbl:$PATH" "$@"; }
appels() { : > "$racine_tmp/journal"; avec_double scripts/dashboard.sh --sortie "$racine_tmp/carte.html" >/dev/null 2>&1; wc -l < "$racine_tmp/journal" | tr -d ' '; }
cle_vide() { printf 'VERSION_FILE=\n' > .factory.conf; }
cle_reglee() { printf 'VERSION_FILE=factory/VERSION\n' > .factory.conf; }

# CA-09 : une seule section, juste après « Généré le », texte égal à la sortie de la commande
rel_depot 1.0.0; rel_tag v1.9.0; rel_commits 1; rel_tag v1.20.1; rel_version 1.29.0; rel_commits 2
verifier "ca09_situation CA-01 : la page est générée, code 0" 0 "" carte_page
verifier_exact "ca09_une seule section « Release en attente »" 0 "1" carte_nb
verifier_exact "ca09_la section suit juste la ligne « Généré le »" 0 '<section id="release-en-attente">' carte_apres_genere
verifier_exact "ca09_texte de la section (balises retirées) égal à la sortie de la commande" 0 "$rappel_ca01" carte_texte
verifier "ca09_les commandes sont en code" 0 "" grep -q '<code>  git tag v1.29.0</code>' "$racine_tmp/carte.html"
rel_tag v1.29.0
verifier "ca09_situation CA-02 (taguée) : code 0" 0 "" carte_page
verifier_exact "ca09_situation CA-02 : aucune section" 0 "0" carte_nb
verifier_exact "ca09_situation CA-02 : aucune ligne vide parasite après « Généré le » (page d'avant, sans carte)" 0 '<section id="agents-actifs">' carte_apres_genere
page_sans_date > "$racine_tmp/ref_taguee.txt"
cle_vide; carte_page; page_sans_date > "$racine_tmp/ref_vide.txt"
verifier "ca09_situation CA-02 : autres sections identiques à celles d'une page sans le calcul" 0 "" cmp -s "$racine_tmp/ref_taguee.txt" "$racine_tmp/ref_vide.txt"
verifier_exact "ca09_clé vide : aucune section" 0 "0" carte_nb
gd_ branch -q -m develop autre; cle_vide; carte_page; page_sans_date > "$racine_tmp/ref_vide.txt"; cle_reglee
verifier "ca09_situation CA-07 (develop absente) : code 0" 0 "" carte_page
verifier_exact "ca09_situation CA-07 : aucune section" 0 "0" carte_nb
verifier "ca09_situation CA-07 : autres sections identiques à celles d'une page sans le calcul" 0 "" sh -c 'grep -v "^<p>Généré le " "$1" | cmp -s - "$2"' _ "$racine_tmp/carte.html" "$racine_tmp/ref_vide.txt"

# CA-10 : au plus 4 appels Git ajoutés, avec 2 tags comme avec 200 tags et 500 commits ; aucun avec la clé vide
rel_depot 1.0.0; rel_tag v1.9.0; rel_tag v1.20.1; rel_version 1.29.0; rel_commits 2
cle_vide; vide_2="$(appels)"; sort "$racine_tmp/journal" > "$racine_tmp/j_vide_2"; cle_reglee; regle_2="$(appels)"; sort "$racine_tmp/journal" > "$racine_tmp/j_regle_2"
ajoutes_2() { local c; for c in for-each-ref ls-tree cat-file rev-list; do printf '%s=%s ' "$c" $(( $(grep -cx "$c" "$racine_tmp/j_regle_2" || true) - $(grep -cx "$c" "$racine_tmp/j_vide_2" || true) )); done; }
delta_2() { echo $((regle_2 - vide_2)); }
verifier "ca10_2 tags : le calcul ajoute au plus 4 appels Git (journal du double)" 0 "^[1-4]$" delta_2
rel_historique() { # rel_historique <n commits> <n tags> : n commits de plus sur develop et n tags v2.<i>.0 sur la pointe, en un seul processus git chacun (aucune boucle de commits)
  garde_ecriture rel_historique || return $?
  { printf 'commit refs/heads/develop\ncommitter t <t@t> 1700000000 +0000\ndata 1\nx\nfrom refs/heads/develop^0\n\n'
    local i; for i in $(seq 2 "$1"); do printf 'commit refs/heads/develop\ncommitter t <t@t> 1700000000 +0000\ndata 1\nx\n\n'; done
  } | git fast-import --quiet --force || return 1
  local tete; tete="$(git rev-parse refs/heads/develop)" || return 1
  for i in $(seq 1 "$2"); do printf 'create refs/tags/v2.%s.0 %s\n' "$i" "$tete"; done | git update-ref --stdin
}
rel_depot 1.0.0; rel_historique 499 200; rel_version 1.29.0
nb_tags() { git tag | wc -l | tr -d ' '; }
nb_commits() { git rev-list --count refs/heads/develop; }
verifier_exact "ca10_(fixture : 200 tags de version)" 0 "200" nb_tags
verifier "ca10_(fixture : au moins 500 commits sur develop)" 0 "" sh -c 'test "$(git rev-list --count refs/heads/develop)" -ge 500'
cle_vide; vide_200="$(appels)"; sort "$racine_tmp/journal" > "$racine_tmp/j_vide_200"; cle_reglee; regle_200="$(appels)"; sort "$racine_tmp/journal" > "$racine_tmp/j_regle_200"
ajoutes_200() { local c; for c in for-each-ref ls-tree cat-file rev-list; do printf '%s=%s ' "$c" $(( $(grep -cx "$c" "$racine_tmp/j_regle_200" || true) - $(grep -cx "$c" "$racine_tmp/j_vide_200" || true) )); done; }
delta_200() { echo $((regle_200 - vide_200)); }
verifier "ca10_200 tags et 500 commits : le calcul ajoute au plus 4 appels Git" 0 "^[1-4]$" delta_200
verifier_exact "ca10_mêmes appels ajoutés avec 200 tags qu'avec 2 (journal du double)" 0 "$(ajoutes_2)" ajoutes_200
verifier_exact "ca10_clé vide : aucun appel ajouté (autant d'appels avec 2 tags qu'avec 200)" 0 "$vide_2" echo "$vide_200"
cle_vide; appels >/dev/null
verifier_exact "ca10_clé vide : aucun appel de lecture du calcul (ls-tree, cat-file, rev-list)" 0 "0" sh -c 'grep -cE "^(ls-tree|cat-file|rev-list)$" "$1" || true' _ "$racine_tmp/journal"

# CA-11 : aucun appel réseau (distant injoignable), résultat sans attente, release dite en attente
rel_depot 1.29.0; gd_ remote add origin "s""sh://injoignable.invalid/depot.git" # schéma construit : le garde-fou « sans réseau » de statuts.sh (ca36) lit le texte des sections précédentes
cle_reglee
reseau_commande() { : > "$racine_tmp/journal"; avec_double perl -e 'alarm 20; exec @ARGV' scripts/release-en-attente.sh | sed -n 1p; }
verifier_exact "ca11_commande avec distant injoignable : release en attente, sans attente réseau" 0 "RELEASE EN ATTENTE : develop est en version 1.29.0, sans tag local v1.29.0" reseau_commande
reseau_page() { : > "$racine_tmp/journal"; avec_double perl -e 'alarm 20; exec @ARGV' scripts/dashboard.sh --sortie "$racine_tmp/carte.html" >/dev/null && carte_nb; }
verifier_exact "ca11_page avec distant injoignable : une section, sans attente réseau" 0 "1" reseau_page
verifier_exact "ca11_aucune sous-commande réseau dans le journal du double" 0 "0" sh -c 'grep -cE "^(fetch|ls-remote|push|remote|pull|clone)$" "$1" || true' _ "$racine_tmp/journal"

# CS-01 : noms de tags hostiles ignorés, jamais exécutés ni écrits dans la page
rel_depot 1.29.0; rel_tag v1.5.0; rel_commits 1
for t in 'v1.0.0<script>' 'v1.0.0;touch_x' 'v9.9.9$(touch_pwned)'; do gd_ update-ref "refs/tags/$t" HEAD; done
cs01_direct() { garde_ecriture cs01_direct || return $?; cp .git/refs/tags/v1.5.0 '.git/refs/tags/v9.9.9$(touch pwned)'; cp .git/refs/tags/v1.5.0 '.git/refs/tags/v1.0.0;touch x'; } # noms avec espace : créés directement dans refs/tags
cs01_direct
verifier "cs01_(les tags hostiles existent)" 0 "" sh -c 'test -e ".git/refs/tags/v1.0.0<script>" && test -e ".git/refs/tags/v1.0.0;touch x"'
verifier_exact "cs01_commande : le dernier tag est le tag valide v1.5.0" 0 "Dernier tag local : v1.5.0 (1 commit(s) sur develop depuis)" sh -c 'scripts/release-en-attente.sh | sed -n 2p'
verifier "cs01_page générée, code 0" 0 "" carte_page
verifier_exact "cs01_la section porte le tag valide" 0 "Dernier tag local : v1.5.0 (1 commit(s) sur develop depuis)" sh -c 'sed -n 2p' < <(carte_texte)
verifier "cs01_aucun fichier x ni pwned créé" 0 "" sh -c 'test ! -e x && test ! -e pwned'
verifier "cs01_la page ne contient aucune balise venue d'un nom de tag" 0 "" sh -c '! grep -qE "<script|touch x|touch pwned" "$1"' _ "$racine_tmp/carte.html"

# Double de la commande (sortie fixée par le test) : échappement HTML de la carte (CS-01, A03) et rendu indépendant du nombre de lignes
double_commande() { # double_commande <fichier de sortie> : remplace le lien scripts/release-en-attente.sh par un script qui écrit ce fichier
  garde_ecriture double_commande || return $?
  rm -f scripts/release-en-attente.sh
  printf '#!/bin/sh\ncat "%s"\n' "$1" > scripts/release-en-attente.sh; chmod +x scripts/release-en-attente.sh
}
rel_depot 1.29.0
double_commande "$racine_tmp/sortie_double"
printf 'RELEASE EN ATTENTE : <script>alert(1)</script>&"'"'"'\r\n' > "$racine_tmp/sortie_double"
verifier "cs01_sortie hostile de la commande : page générée, code 0" 0 "" carte_page
verifier "cs01_la page contient les formes échappées (<, >, &, \", ')" 0 "" grep -qF '&lt;script&gt;alert(1)&lt;/script&gt;&amp;&quot;&#39;' "$racine_tmp/carte.html"
verifier "cs01_la page ne contient aucune balise script ni onerror brut venu de la commande" 0 "" sh -c '! grep -qF "<script" "$1"' _ "$racine_tmp/carte.html"
# Nombre de lignes quelconque : tout est rendu, échappé, dans l'ordre ; seules les lignes en retrait sont du code
printf 'RELEASE EN ATTENTE : a\nL2\nL3\n  cmd1\n  cmd2\nL6 <b>\n  cmd3\n' > "$racine_tmp/sortie_double"
carte_page
lignes_double() { carte_texte; }
verifier_exact "ca09_sept lignes : texte rendu égal à la sortie, dans l'ordre, échappé" 0 "$(printf 'RELEASE EN ATTENTE : a\nL2\nL3\n  cmd1\n  cmd2\nL6 <b>\n  cmd3')" lignes_double
verifier "ca09_sept lignes : seules les lignes en retrait sont du code" 0 "" sh -c 'grep -qF "<p>L6 &lt;b&gt;</p>" "$1" && grep -qF "<code>  cmd3</code>" "$1" && ! grep -qF "<code>L" "$1"' _ "$racine_tmp/carte.html"
printf 'RELEASE EN ATTENTE : seule\n' > "$racine_tmp/sortie_double"; carte_page
verifier_exact "ca09_une seule ligne : rendue" 0 "RELEASE EN ATTENTE : seule" lignes_double

# CS-03 : lecture seule (références, tags, HEAD, état de l'arbre identiques avant et après)
etat_depot() { git for-each-ref; git tag; git rev-parse HEAD; git symbolic-ref HEAD; git status --porcelain; }
lecture_seule() { avant="$(etat_depot)"; rel_cmd >/dev/null; carte_page; apres="$(etat_depot)"; [ "$avant" = "$apres" ] && echo identique; }
rel_depot 1.0.0; rel_tag v1.20.1; rel_commits 3; rel_version 1.29.0; printf 'sale\n' > non_suivi.txt
verifier_exact "cs03_situation CA-01 : références, tags, HEAD et état de l'arbre identiques" 0 "identique" lecture_seule
rel_tag v1.29.0
verifier_exact "cs03_situation CA-02 : références, tags, HEAD et état de l'arbre identiques" 0 "identique" lecture_seule
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
