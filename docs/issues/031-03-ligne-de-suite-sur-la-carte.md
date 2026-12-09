---
id: 031-03
titre: Ligne de suite complète sur la carte d'issue du dashboard
prd: docs/prd/031-lecteurs-uniques-et-suite-au-dashboard.md
besoin: F-49
statut: À faire
depend_de: [031-02]
criteres: [CA-12, CA-13, CA-14, CA-15, CA-16, CA-17, CA-18, CS-05]
branche: feat/031-03-ligne-de-suite-sur-la-carte
commits: []
revue:
---

## Objectif
La carte d'une issue qui a un worktree dit où en est la suite complète (en cours depuis une durée, verte, en échec avec son code, interrompue), lue par `lancer-suite.sh etat` ; aucun nouveau statut d'issue.

## Périmètre
- Dans : RG-14 à RG-23, RG-26 ; appel de `etat` pour `fin-issue` puis `avant-fusion` ; cartes concernées (worktree présent, hors Abandonnée) ; textes de la section 4.1 ; deux lignes quand les deux types ont un état ; ligne lue contre une liste blanche de formes ; place et forme de la ligne (détail de la carte, sans couleur nouvelle) ; table des statuts, colonnes, comptes, âge et limites inchangés.
- Hors : script absent ou sortie inattendue, durées limites, identifiants hostiles, lecture seule et coût, documentation et version de F-49 (031-04).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 031 (sections 6 et 7). Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca12_…`, `cs05_…`).

## Preuve attendue
Un test par critère avec un double de `lancer-suite.sh` placé dans le dépôt de test (aucune suite réelle), RED constaté puis GREEN ; `scripts/criteres-sans-test.sh 031-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-08 : Q-11 tranchée par l'utilisateur : F-49 reste indépendant de F-51 ; la carte d'une issue, y compris `En test`, affiche la suite.
