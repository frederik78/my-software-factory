---
id: 007-03
titre: Reprise des issues existantes, documentation, version et tests réunis
prd: docs/prd/007-champ-branche-renseigne.md
besoin: F-06
statut: Fait
depend_de: [007-01, 007-02]
criteres: [CA-15, CA-16, CA-17, CA-18, CA-19, CS-04]
branche: feat/007-03-reprise-documentation-version
commits: [0a2f4e7, a763493, 0fcfdd6, 1124fad, d54a79b, d5317c9, ac104fc, 08576cc, d3681af, 9178b60, cb845af, cb0db42]
revue: docs/reviews/007-03.md
---

## Objectif
Les issues existantes à champ vide sont complétées d'après l'historique, avec preuve ; la documentation, la version et le CHANGELOG décrivent F-06.

## Périmètre
- Dans : Reprise des issues à `branche:` vide (noms vérifiés, nom non vérifié laissé vide), documentation, version suivante libre, CHANGELOG et UPGRADE, tests regroupés dans `run.sh`.
- Hors : tout nouveau comportement (007-01 et 007-02).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca10_…`, `cs07_…`).

## Preuve attendue
Un test par critère qui échoue puis réussit (RED constaté), suite verte, `scripts/criteres-sans-test.sh 007-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-27 : reprise (RG-11) par `factory/scripts/tests/reprise-branches.sh --ecrire` (commit cb845af, une ligne `branche:` par fichier) : `REPRISE : 3 retenu(s), 0 non vérifié(s)` ; aucune issue au nom non vérifié. Preuves lues par `git log --first-parent --merges --format='%h %s' develop` (aucune branche locale 005-0x) :
- 2026-11-27 : reprise : 005-01 branche: feat/005-01-format-consolide-et-retouches ; preuve : fusion dans develop c89764b (Merge branch 'feat/005-01-format-consolide-et-retouches' into develop).
- 2026-11-27 : reprise : 005-02 branche: feat/005-02-avis-a16-revue-mal-formee ; preuve : fusion dans develop f8bb44a (Merge branch 'feat/005-02-avis-a16-revue-mal-formee' into develop).
- 2026-11-27 : reprise : 005-03 branche: feat/005-03-documentation-version-non-regression ; preuve : fusion dans develop 3de854b (Merge branch 'feat/005-03-documentation-version-non-regression' into develop).
- 2026-11-27 : CS-04 demande d'appliquer « la procédure de la reprise » à des fixtures : elle est un outil de maintenance, `factory/scripts/tests/reprise-branches.sh` (hors `scripts/`, non livré comme commande), éprouvé par les cas cs04_reprise (mutations exécutées : validation des caractères, règle « .. », borne de 200, type, ambiguïté et recopie du nom retirées : chacune fait échouer au moins un cas). Un candidat ambigu (deux noms valides) n'est pas écrit.
- 2026-11-27 : cas réécrits de la suite existante : ca34 (en-tête de statuts.sh et ligne de AGENTS.md et de son modèle) attend désormais « A01 à A17 » au lieu de « A01 à A16 » (RG-13 : la liste des codes d'avis s'allonge d'A17). Aucun autre cas existant modifié.
- 2026-11-27 : version 1.29.0 (1.27.0 et 1.28.0 réservées à 011-03 et 006-07) ; les tests de place (version_a_sa_place) tolèrent une version plus récente ajoutée au-dessus.
- 2026-11-28 : fusion de develop (011-03, 1.27.0) : ca34 reprend la version de develop (A01 à A18), les cas ca17 de 007-03 attendent A01 à A18 ; VERSION 1.29.0, sections 1.29.0 et 1.27.0 gardées, 1.28.0 laissée à 006-07 (D-107).
- 2026-11-28 : `reprise-branches.sh` délimite l'en-tête par des lignes « --- » exactes, comme lib-issues.sh (une ligne « ---\r » au milieu de l'en-tête le fermait pour l'outil seul : champ déclaré absent) ; un fichier entièrement en CRLF est non vérifié (en-tête non fermé) et laissé intact ; témoins cs04 007-84 à 007-90 (borne 200/201, Notes, CR, champ absent, CRLF).
- 2026-12-02 : FIN-ISSUE OK 007-03 8fe607f (relevé dans l'historique : commit 0750f18 « docs: issue 007-03 faite (FIN-ISSUE OK 8fe607f) », ligne omise des Notes à l'époque).
