# Développement du navigateur ph sur macOS

Ces consignes concernent le dépôt `helium-macos`, ses scripts et sa personnalisation ph. Le sous-module amont `helium-chromium` a son propre `AGENTS.md`.

## Compiler et lancer

Depuis la racine du dépôt, charger les commandes de développement avec `source ./dev.sh` dans zsh. Les commandes de build supposent les sources Chromium préparées.

| Commande | Comportement |
| --- | --- |
| `he build` | Applique les personnalisations de `helium-chromium/ph/`, compile Chromium et assemble le bundle de développement `ph Dev.app` avec Ghostery. L’étape de personnalisation embarque les assets de l’accueil produits par `npm run build:browser-home` dans le dépôt voisin `ph.fr`. |
| `he run` et `he run-demo` | Lancent le même bundle `ph Dev.app` depuis `build/src/out/Default/`, où le build de développement retrouve ses bibliothèques. Le profil persistant se trouve dans `build/local-run/dev/ph-local`. `he run-demo` démarre aussi le laboratoire isolé des protections. |
| `he activation-test [a\|b]` | Exécute la recette d’enrôlement d’une officine fictive avec un profil distinct dans `build/activation-test/`. |
| `he cyber-demo` | Ouvre le parcours de démo cybersécurité dédié. |

Après une modification du navigateur ou du rendu embarqué, utiliser `he build && he run-demo`. Pour rouvrir le dernier build, `he run-demo` suffit. Voir `dev.sh`, `devutils/shared.sh` et `helium-chromium/ph/README.md`.

## Identité macOS

`ph Dev.app` porte l’identifiant `fr.ph.browser.dev`, l’icône jaune au logo noir et sa propre clé de trousseau `ph Dev Storage Key`. Un lancement direct utilise `~/Library/Application Support/ph Dev`. Utiliser `he run` pour retrouver le profil enrôlé sur le serveur local. La première utilisation requiert un nouvel enrôlement. L’ancien profil `build/local-run/ph-local` reste intact. Les anciens bundles locaux `ph.app` fermés sont renommés en `ph.app.disabled` au prochain build ou lancement local.

Vérifier l’assemblage avec `bash devutils/check_ph_dev.sh`. Les icônes macOS se trouvent dans `helium-chromium/ph/custom/assets/`. Après une modification de l’icône verte dans `production/` ou des calques de `development/icon.json`, exécuter `bash resources/generate_ph_dev_icons.sh` avec Xcode 26 ou ultérieur et ImageMagick 7 puis versionner les deux ressources produites dans `development/`. La distribution conserve `ph.app`, `fr.ph.browser` et les ressources couleur.

## Environnement local et accueil

- Le lanceur de `he run` et `he run-demo` démarre ou réutilise Laravel sur `127.0.0.1:8000` avec l’API normale `/api/v2/browser` et le PostgreSQL configuré dans le `.env` local de `ph.fr`. `PH_DASHBOARD_SOURCE_DIR` permet de viser un autre checkout.
- Au premier lancement d’un profil vierge, entrer le code d’activation de l’officine. Le lanceur valide le SMS simulé avec `BROWSER_SMS_TRANSPORT=test`. Le profil garde l’enrôlement entre les lancements.
- L’enrôlement rattache le poste à l’officine pour `ph://ph-home/`. Le compte ph.fr se connecte séparément avec une session nominative. Les widgets personnels de l’accueil exigent l’accès de ce compte à l’officine du poste.
- L’accueil embarqué et `/accueil` en contexte officine avec publication partagent le rendu du portail. La logique métier, les widgets et la proposition de niveaux d’habilitation sont documentés dans `../ph.fr/AGENTS.md`. Aujourd’hui, la gestion repose sur les rôles et les périmètres ph.fr.
