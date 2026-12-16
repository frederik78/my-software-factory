---
id: 042-02
titre: Base distante exacte de worktree-issue.sh creer, avertissement de retard
prd: docs/prd/042-base-exacte-worktree-creer.md
besoin: F-60
statut: Fait
depend_de: [042-01]
criteres: [CA-05, CA-06, CA-07, CA-08, CA-09, CS-02]
branche: feat/042-02-base-distante-exacte
commits: [e9409cb]
revue: docs/reviews/042-02.md
---

## Objectif
Une base `origin/<n>` n'est lue qu'après réception de la branche exacte `<n>`, et l'avertissement de retard lit la même base exacte.

## Périmètre
- Dans : réception ciblée et réécriture de `origin/<n>` comme `nettoyer` (PRD 027, RG-13), chaîne par défaut qui passe au candidat suivant, `--base` en 64 si la branche exacte manque, distant injoignable (base lue telle quelle avec l'avertissement existant, Q-02), avertissement de retard sur la bonne base.
- Hors : la base locale (042-01) ; documentation, version et périmètre des fichiers (042-03).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 042. Chaque critère doit être couvert par au moins un test
dont le nom ou le `@DisplayName` contient son identifiant (ex. `ca10_…`, `cs07_…`).

## Preuve attendue
Test RED par critère (écrasement `origin/DEVELOP` sur macOS reproduit, mesuré en 027-03) puis GREEN ; `scripts/criteres-sans-test.sh 042-02` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-16 : mineurs de la revue 1 laissés ouverts : trois connexions au lieu d'une sur un distant muet ; cible pendante d'origin/HEAD reçue, sans test ; --base origin sans réception.
- 2026-12-16 : en attente de l'utilisateur : (A) --base origin/develop^ part sans réception ; (B) suivi origin/<n> alimenté par un refspec personnalisé devient Base inconnue (RG-06 contre RG-10).
- 2026-12-16 : hors périmètre : le fetch ciblé de nettoyer (sans --refmap=) peut échouer sur un verrou avec develop et DEVELOP au distant ; candidat au backlog.
- 2026-12-16 : décisions de l'utilisateur : (A) à corriger dans 042-03 : recevoir <n> avant de résoudre une expression sur origin/<n> (ex. origin/develop^), avec test ; (B) le refus de --base origin/pr/5 est gardé, à noter au PRD 042 et dans UPGRADE en 042-03.

- 2026-12-16 : close par lot (décision de l'utilisateur du 2026-12-16) : pas de contrôle de fin d'issue séparé. Les six issues 035-08, 039-01, 041-02, 042-02, 043-01 et 043-02, assemblées en e0f2d8c, ont passé ensemble un contrôle de fin d'issue en conteneur (lancé pour 035-08 : 9004 tests, 0 échec) et la suite complète avec historique (9033 vérifications, 0 échec).
