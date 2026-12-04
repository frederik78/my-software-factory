## Sans sous-agents (autre outil, ou outil qui n'en a pas)
La boucle ne dépend pas d'une fonction propre à un éditeur. Si l'outil ne sait pas lancer de sous-agent, joue les rôles à la suite dans des sessions NEUVES
(contexte vide) : une session par rôle et par itération, à qui tu donnes le brief (`factory/prompts/briefs/`, champ « Constats récurrents » compris) et le prompt du rôle (`factory/prompts/<rôle>.md`,
en-tête YAML ignoré). La session développeur écrit son rapport dans un fichier (ex. `docs/reviews/<id>-dev.md`) que tu lis ; tu ne réutilises jamais la session
qui a écrit le code pour la relire. Les vérifications des étapes 2 et 5 sont identiques. Les règles d'AGENTS.md (pas de push, pas de fusion) valent dans tous les cas.
En mode `parallele`, les trois rôles (`code-reviewer-conformite`, `code-reviewer-qualite`, `code-reviewer-securite`) se jouent à la suite dans des sessions neuves, une par relecteur et par tour, sans jamais réutiliser la session qui a écrit le code ; seule la simultanéité disparaît.
