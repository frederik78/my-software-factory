---
id: 040-04
titre: Reste des attentes et pauses fixes, non-régression, version et preuve réelle à deux suites
prd: docs/prd/040-tests-sans-faux-echec.md
besoin: F-61
statut: Fait
depend_de: [040-01, 040-02, 040-03]
criteres: [CA-11, CA-12, CA-13, CA-14, CS-03]
branche: feat/040-04-reste-non-regression-preuve-reelle
commits: [780b5aa, 6b3a5eb, 0855be7, 968ba3e, 1b952e0, 9885b65, a22bd1b, 566a828, 00829fc, 5e2a17b, b15e1b2, d57ca7e, 833de2b, 8d8f721, a80aea2, e91308a, afe4ed2, 5a125d6, 7085911, fe6e8e6]
revue: docs/reviews/040-04.md
---

## Objectif
Plus aucune vérification de la suite ne suppose un état au bout d'une durée choisie, rien n'est perdu par rapport à avant, et deux suites en même temps finissent OK sur la machine comme en conteneur.

## Périmètre
- Dans : reste de I-02 et I-03 (dont `consigner.sh`, `controle-fusion.sh` et `dashboard.sh` sous `factory/scripts/tests/`) ; liste de toutes les entrées de 1.3 et de celles ajoutées par RG-12, corrigées ou gardées avec leur raison ; comparaison avant / après de la suite (l'« avant » est `develop` sans aucune issue 040) ; `factory/VERSION`, `factory/CHANGELOG.md`, `factory/UPGRADE.md` (RG-14).
- Dans : preuve réelle, faite une fois : deux suites en conteneur de cibles différentes puis un `fin-issue.sh` réel en conteneur (preuve attendue par CA-26 du PRD 035) ; deux suites complètes en même temps directement sur macOS.
- Dans : contrôle de la liste des fichiers modifiés sur l'ensemble du besoin (040-01 à 040-04) (CS-03).
- Hors : modification d'un script de la factory sans accord de l'utilisateur sur preuve (RG-11) ; dépendance ajoutée ; alignement de la règle « jamais deux suites » dans `AGENTS.md` et la skill `deliver` (035-08) ; réduction de la durée des suites (PRD 038) ; réécritures d'anciens PRD (040-01 à 040-03).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 040. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca11_…`, `cs03_…`). Aucune vérification supprimée, ignorée ni relancée jusqu'au succès (RG-13).

## Preuve attendue
CA-11 : inventaire dans « Notes » et attente expirée qui fait échouer à cet endroit ; CA-12 : identifiants couverts, nombre de vérifications et cas sautés, avant / après ; CA-13 et CA-14 : commandes, verdicts, durées de chaque suite, aucun conteneur ni copie restant, sans relance ni exclusion ; CS-03 : sortie de la liste des fichiers modifiés ; `scripts/criteres-sans-test.sh 040-04` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).

### CA-11 : inventaire de 1.1 à 1.3 (RG-12), état au 2026-12-15
Déjà traités par les autres issues du besoin : T-01 à T-03, I-01 et les attentes de `lancer-suite.sh` (040-01) ; T-04 à T-08, `suite-conteneur.sh`, hook, boucle du dashboard cs05 (040-02) ; C-01 à C-08 (040-03).
Reste traité ici (fichiers relus sur leurs limites, pauses, alarmes et boucles d'attente). « 120 s » : limite de sécurité, contre le blocage seulement.

| Fichier, entrée | Avant | Suite donnée |
|---|---|---|
| `consigner.sh`, `cn_lent` | statuts.sh doublé : `sleep 2` | corrigée : attend le feu vert du test, trace d'abandon à 120 s |
| `consigner.sh`, `cn_signal`, attente de la marque | 100 x 0,1 s, expiration silencieuse (signal envoyé quand même) | corrigée : 120 s ; expirée, « préparation », aucun signal envoyé, le cas échoue |
| `consigner.sh`, ca18 et ca39 après le signal | `sleep 2.5` avant de comparer l'état (2 fois) | corrigée : feu vert donné après le signal, puis fin du statuts.sh doublé attendue |
| `controle-fusion.sh`, `cf_cs06_lent` | statuts.sh doublé : `sleep 3` | corrigée : feu vert, trace d'abandon à 120 s |
| `controle-fusion.sh`, cs06, contrôle en cours | 100 x 0,1 s silencieux | corrigée : vérification « préparation », 120 s |
| `controle-fusion.sh`, cs06, fin du contrôle | 100 x 0,1 s silencieux | corrigée : vérification propre (`cf_fin_controle`), 120 s, pid contrôlé, absence de trace d'abandon |
| `dashboard.sh`, « --boucle régénère en continu » | `alarm 4` : la page était supposée écrite en 4 s | corrigée : page de la première génération retirée, attente de sa recréation par une deuxième (120 s), puis arrêt |
| `dashboard.sh`, temporaire après interruption | `date` doublé : `sleep 2` ; marque attendue 50 x 0,1 s | corrigée : feu vert, trace d'abandon vérifiée absente ; marque attendue 120 s |
| `dashboard.sh`, tous les `b8_attendre 60`, `75`, `100` | 12 à 20 s | corrigées : 600 sondages (120 s) |
| `lib/communs.sh`, `b8_arreter` | KILL après 10 s (code 137 au lieu de 143 sur machine lente) | corrigée : 120 s |
| `dashboard.sh`, `b8_pause` (git doublé, ca08) | reprenait en silence après 20 s | corrigée : 120 s, trace d'abandon, vérifiée par ca08 |
| `dashboard.sh`, `b8_interrompre`, survivants | `kill -0` aussitôt après l'arrêt de la boucle | corrigée : fin de chaque processus attendue (120 s) avant de le dire survivant ; aucun ne peut finir de lui-même avant (contrôle doublé tenu par un feu vert avec trace d'abandon vérifiée absente, attente de la boucle à 600 s) |
| `dashboard.sh`, ca10 | 60 lectures en 6 s, script cassé à la 20e, rétabli à la 40e | corrigée : lectures jusqu'à 2 réussites, puis 2 erreurs, puis 2 réussites et 50 lectures au moins (120 s par phase) |
| `dashboard.sh`, `cl_boucle` (PRD 016 ca09) | `sleep 2.5` avant « boucle vivante, page intacte » | corrigée : attente d'un deuxième essai en erreur |
| `dashboard.sh`, `alarm 10`, `20` (x4), `60` | 10 à 60 s | corrigées : 120 s (code 142 à l'expiration, le cas échoue) |
| `suite.sh`, `gf_illisible` | `alarm 10` | corrigée : 120 s |
| `suite.sh`, lancements de suites jetables | `alarm 60` (6 fois) | corrigées : 120 s |
| `verify-clean.sh`, bloc des 10 000 échecs | `alarm 60` (2 fois) | corrigées : 120 s |
| `statuts.sh`, ca11 dossier ou tube `x.md` | `alarm 20` | corrigée : 120 s |
| `statuts.sh`, dashboard sur un cycle de 300 besoins (cs04) | `alarm 120` | corrigée : 180 s (RG-15 : strictement plus de 120 s) |
| `statuts.sh`, veilleur de verrou d'index, `sleep 0.1` avant de l'arrêter (3 fois) | pause fixe | gardée : elle laisse un dernier sondage à un veilleur qui cherche une absence (aucun événement à attendre) ; un verrou vu fait échouer, une pause trop courte ne peut pas donner de faux échec |
| `statuts.sh`, `alarm 180`, `borne_groupe 180` et `300` | déjà au moins 120 s | gardées : limites de sécurité |
| `dashboard.sh`, `alarm 280` (Pilotage, volume) | déjà au moins 120 s | gardée : limite de sécurité |
| `dashboard.sh`, `sleep 30` du contrôle doublé de ca09 (`B8_LENT`) | pause d'un double : la génération « en cours » finissait seule en 30 s | corrigée (revue 1) : le double attend le feu vert du cas, donné après le relevé des survivants ; trace d'abandon à 120 s, vérifiée absente |
| `dashboard.sh`, `sleep` doublé qui envoie TERM au 2e appel (ca20, cs06) ; `sleep` de comptage (`b3_boucle`) | doubles de `sleep` | gardées : ils comptent des tours, aucune durée n'est supposée |
| `suite.sh`, `ca09_fils` : `borne_groupe 1` et `sleep 600` | expiration à 1 s | gardée : l'expiration est le comportement testé ; la fin du fils est attendue 120 s |
| `sleep 0.05` et `sleep 0.2` à l'intérieur des boucles de sondage | intervalle de sondage | gardées : la boucle conclut sur l'état, la durée n'est que le pas |

Garde : `ca11_*` dans `factory/scripts/tests/suite.sh` (section « lignes ok et ECHEC neutralisées »). RED avant les corrections de `dashboard.sh` : `TESTS PARTIELS EN ECHEC : 4 sur 21` ; après : `TESTS PARTIELS OK : 21 vérifications`.
Preuve par retard injecté (copies jetables, `sleep 12` avant que le statuts.sh doublé de cs06 se déclare) : sur 47a0202, `TESTS PARTIELS EN ECHEC : 3 sur 69` (« le cas est réel » en échec pour TERM, INT, HUP) ; sur la branche, `TESTS PARTIELS OK : 75 vérifications`.

### CA-12 : avant / après, par lecture (`git grep`, sans lancer la suite complète)
Avant : 52224c0 (`develop` sans aucune issue 040). Après : branche 040-04, dernier commit de tests.

| Mesure sur `factory/scripts/tests/` | 52224c0 | branche |
|---|---|---|
| Fichiers `.sh` | 47 | 47 |
| Déclarations `verifier`, `verifier_exact`, `verdict_cas` | 4003 | 4053 |
| Lignes d'appel direct `ok "…"` | 361 | 356 |
| Total des deux | 4364 | 4409 (+45) |
| Couples (fichier, identifiant `caNN`/`csNN`) | 508 | 512 : aucun disparu ; ajoutés : ca07 et cs02 (hook-agents-claude), ca15 (lancer-suite), cs02 (suite-conteneur) |
| Cas sautés | aucune ligne du diff 52224c0..branche n'ajoute ni ne retire de saut (`sauté`, `non faite`, `non exécuté`, `suite_uid`) | aucun nouveau saut |

La baisse de 5 lignes `ok "…"` est dans `hook-agents-claude.sh` seul (15 à 10), qui gagne 7 déclarations `verifier` (0 à 7) : 15 à 17. Aucun autre fichier ne baisse.
En complément, totaux d'exécution déjà relevés par la session : 7881 vérifications à 3a6ebbe (`FIN-ISSUE OK 035-06` ; `factory/scripts/tests/` y est identique à 52224c0) et 7951 à 7e26b9c (`FIN-ISSUE OK 040-03` ; tests identiques à 47a0202), 0 ignoré dans les deux cas. Le total de la branche finale sera celui du `fin-issue.sh` de 040-04.

### CS-03 : fichiers modifiés par le besoin (040-01 à 040-04)
Base exacte : 52224c0 (`a42d9d4^`, `a42d9d4` étant le premier commit de 040-01). `develop` a reçu entre-temps des branches d'autres besoins (041, 042) : la liste est donc l'union de ce que chaque fusion 040 a apporté et de la branche courante.
`{ for m in 7c338a6 554b0e8 47a0202; do git diff --name-only $m^1 $m; done; git diff --name-only 47a0202 HEAD; } | sort -u` (cette issue comprise) :

```
backlog.md
docs/issues/040-01-attentes-lancer-suite.md
docs/issues/040-02-attentes-conteneur-hook-dashboard.md
docs/issues/040-03-tests-de-cout.md
docs/issues/040-04-reste-non-regression-preuve-reelle.md
docs/prd/008-boucle-dashboard-code-a-jour.md
docs/prd/011-dependances-entre-besoins.md
docs/prd/021-procedures-deliver-en-scripts.md
docs/prd/033-suites-detachees-sans-faux-echec.md
docs/prd/037-lien-prd-vers-besoin.md
docs/reviews/040-01.md
docs/reviews/040-02.md
docs/reviews/040-03.md
factory/CHANGELOG.md
factory/UPGRADE.md
factory/VERSION
factory/scripts/tests/consigner.sh
factory/scripts/tests/controle-fusion.sh
factory/scripts/tests/dashboard.sh
factory/scripts/tests/hook-agents-claude.sh
factory/scripts/tests/lancer-suite.sh
factory/scripts/tests/lib/communs.sh
factory/scripts/tests/statuts.sh
factory/scripts/tests/suite-conteneur.sh
factory/scripts/tests/suite.sh
factory/scripts/tests/verify-clean.sh
```

Le même flux filtré par `grep -v -E '^(factory/scripts/tests/|docs/|factory/VERSION$|factory/CHANGELOG.md$|factory/UPGRADE.md$|backlog.md$)'` ne rend aucune ligne : aucun script de la factory hors tests, aucune dépendance.

Mutations de la revue 1 (copies jetables, section isolée) : arrêt de la boucle sans arrêt de l'étape, `TESTS PARTIELS EN ECHEC : 2 sur 11` (ca09 TERM pendant l'attente : survivant ; ca09 TERM pendant une génération : contrôle doublé abandonné faute de feu vert) ; `--boucle` qui sort après une génération, `TESTS PARTIELS EN ECHEC : 1 sur 71` (« deuxième génération attendue avant le signal : code 0, boucle vivante non, page absente »).

### CA-13 et CA-14 : preuve réelle du 2026-12-15, commit 7085911 (branche finale, `develop` fusionné)
- CA-13, deux suites en conteneur de cibles différentes, ensemble (18:32:41) : `lancer-suite.sh lancer fin-issue 040-04` : `FIN-ISSUE OK`, 8327 tests, 0 échec, 0 ignoré, 1154 s ; `lancer-suite.sh lancer docs docs/preuve-040-04` (suite avec l'historique) : `TESTS OK : 8356 vérifications`, 1230 s. Aucun conteneur ni copie restant.
- CA-13, puis `scripts/fin-issue.sh 040-04` réel en conteneur (18:53:11) : `FIN-ISSUE OK 040-04 7085911 : 8327 tests, 0 échec, 0 ignoré ; suite en conteneur`, 4779 s (durée anormale par rapport aux 1154 s ci-dessus, cause non établie). Aucun conteneur ni copie restant.
- CA-13 sans relance ni exclusion. Durées de référence de CA-25 (PRD 035) : voir 035-07.
- CA-14, deux `factory/scripts/tests/run.sh` simultanés sur macOS, deux worktrees au même commit (21:01:35 à 21:54:48) : `TESTS OK : 8357 vérifications` en 3191 s et `TESTS OK : 8357 vérifications` en 3190 s. Aucune exclusion.
- CA-14, essai précédent (20:12:50) invalide et arrêté par la session : le script de preuve lançait les suites avec `&` sans `set -m`, donc avec INT et QUIT ignorés ; 9 échecs identiques dans les deux suites, tous `INT=IGNORE QUIT=IGNORE`. Relancé avec `set -m`, même commit, aucun changement de code ni de test.
- 2026-12-15 : FIN-ISSUE OK 040-04 7085911 : 8327 tests, 0 échec, 0 ignoré ; suite en conteneur
