---
id: 008-02
titre: Boucle du dashboard : erreur de génération sans arrêt, signaux, page atomique
prd: docs/prd/008-boucle-dashboard-code-a-jour.md
besoin: F-11
statut: En cours
depend_de: [008-01]
criteres: [CA-07, CA-08, CA-09, CA-10, CS-03, CS-04, CS-05]
branche: feat/008-02-erreur-generation-sans-arret
commits: []
revue:
---

## Objectif
Erreur de génération sans arrêt, signaux, page atomique, pas de boucle serrée, sortie d'erreur et temporaires.

## Périmètre
- Dans : Erreur de génération sans arrêt, signaux, page atomique, pas de boucle serrée, sortie d'erreur et temporaires.
- Hors : les autres issues du PRD 008 (voir le découpage de sa section 9).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca10_…`, `cs07_…`).

## Preuve attendue
Un test par critère qui échoue puis réussit (RED constaté), suite verte, `scripts/criteres-sans-test.sh 008-02` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-25 : RED constaté : ca07, cs03, cs05 (2196106, 3 sur 3) ; ca08 bibliothèque absente (a69de52 ; les variantes script absent ou illisible passaient déjà après 45152b5, lib-config illisible donnait déjà une erreur) ; ca09 6 sur 6 et cs04 4 sur 5 (b9bf249 ; lien vers un fichier déjà remplacé sans suivre la cible).
- 2026-11-25 : ca10 sans RED (écriture atomique existante conservée) ; utilité prouvée par mutation (écriture directe dans la page : 4 lectures incomplètes sur 60).
- 2026-11-25 : effets visibles aussi en mode une génération (choix du développeur, à confirmer) : bibliothèque absente ou illisible = code 1 sans page (avant : page sans ses fonctions, code 0) ; lien symbolique à la place de la page = remplacé par la page, jamais suivi.
