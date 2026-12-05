# Rôles de la factory

Prompts des agents (trois rôles, plus les trois relecteurs du mode `MODE_REVUE=parallele`), sans dépendance à un outil ni à un modèle. L'orchestrateur n'a pas de prompt ici : c'est la session principale, et son rôle est décrit dans `AGENTS.md` (section « Orchestration »). Chacun se lit tel quel dans n'importe quel agent de code (l'en-tête YAML peut être ignoré).

| Rôle | Fichier | Produit |
|---|---|---|
| Analyste | `spec-writer.md` | `docs/prd/<numéro>-<module>.md` (QUOI + sécurité), puis le découpage en issues |
| Développeur | `developer.md` | Code + tests (TDD), commits atomiques, rapport |
| Reviewer | `code-reviewer.md` | Rapport BLOQUANT / IMPORTANT / MINEUR, puis APPROUVÉ ou CHANGEMENTS DEMANDÉS ; seul relecteur du mode `unique` |
| Relecteur, conformité et tests | `code-reviewer-conformite.md` | Rapport d'un relecteur (mode `parallele`) : conformité au PRD, critères, tests |
| Relecteur, qualité | `code-reviewer-qualite.md` | Rapport d'un relecteur : qualité du code, structure, framework |
| Relecteur, sécurité | `code-reviewer-securite.md` | Rapport d'un relecteur : OWASP, secrets, entrées non fiables |
| (commun) | `report-format.md` | Format obligatoire des rapports du développeur, du reviewer et des relecteurs |
| (modèles) | `briefs/developer.md`, `briefs/reviewer.md`, `briefs/relecteurs.md` | Briefs types donnés aux sous-agents par la skill `deliver` ; le dernier est commun aux trois relecteurs |

La boucle d'une issue (développer, vérifier, relire, corriger) est la skill `deliver` (`factory/skills/deliver/`).
Les trois rôles chargent la skill `owasp-check` ; le développeur charge aussi `tdd`.

## En-tête YAML (source des agents) et factory/claude/roles.conf
Un prompt qui définit un agent commence par un en-tête qui ne porte que `name`, `description` et `skills` :
```
---
name: developer
description: <quand l'utiliser, une phrase>
skills: owasp-check tdd          # séparés par des espaces
---
```
Les outils, le modèle et l'effort d'un rôle sont propres à Claude Code : ils ne figurent pas dans l'en-tête, mais dans `factory/claude/roles.conf`, une entrée par rôle de la forme `<rôle> | <outils> | <modèle> | <effort>` (les outils sont des noms d'outils de Claude Code, séparés par des virgules ; modèle et effort vides : héritage de `AGENT_MODELE` / `AGENT_EFFORT`, voir `.factory.conf`). Chaque prompt à `name:` a une et une seule entrée ; un prompt sans entrée, ou l'inverse, est refusé.
`./factory/sync-claude.sh` (appelé par `sync.sh` pour un projet Claude Code) génère `.claude/agents/<name>.md` à partir de l'en-tête et de l'entrée de rôle. Un prompt sans `name:` (l'orchestrateur) n'a pas d'enveloppe.
Ne jamais éditer les enveloppes générées : modifier le prompt ou l'entrée de rôle, puis relancer `sync.sh` (ou `sync-claude.sh`). `roles.conf` fait partie de `factory/` et est remplacé à chaque mise à jour : un réglage local durable passe par `.factory.conf` ou `.factory.local.conf`.

**Relecture par un autre modèle** : un modèle relit souvent mieux le code d'un autre (duplications, code mort, structure) que le sien. Si votre outil permet de choisir le modèle d'un agent, donnez au relecteur un modèle différent de celui qui écrit le code : en mode `parallele`, par les six clés `AGENT_MODELE_CONFORMITE`, `AGENT_MODELE_QUALITE`, `AGENT_MODELE_SECURITE` (et leurs `AGENT_EFFORT_…`) de `.factory.conf`, qui l'emportent sur l'entrée de rôle ; en mode `unique`, par le modèle de l'entrée `code-reviewer` de `factory/claude/roles.conf` (remplacée à chaque mise à jour : de préférence `AGENT_MODELE`) ; puis relancez `sync.sh`. Non imposé : sans valeur, l'agent hérite du modèle de la session.
