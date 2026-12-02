# Guide GitHub

Les branches existent déjà sur le dépôt distant actuel :

- `main`
- `develop`
- `feature/administration`
- `feature/livreur`
- `feature/client`
- `feature/database`

Repository GitHub actuel : `lbibuya/examen_mobile`.
Le nom visé reste `gestion-livraison-colis`; son renommage doit être fait
après validation du coordinateur technique.

## Première configuration

```bash
git init
git branch -M main
git remote add origin <URL_DU_DEPOT>
git add .
git commit -m "Initialisation complète de la plateforme"
git push -u origin main
```

Créer ensuite la branche d’intégration :

```bash
git switch -c develop
git push -u origin develop
```

Créer les branches de fonctionnalité :

```bash
git switch develop
git switch -c feature/administration
git push -u origin feature/administration

git switch develop
git switch -c feature/livreur
git push -u origin feature/livreur

git switch develop
git switch -c feature/client
git push -u origin feature/client

git switch develop
git switch -c feature/database
git push -u origin feature/database
```

## Workflow des membres

```bash
git clone <URL_DU_DEPOT>
git switch feature/<votre-fonction>
git pull origin develop --rebase
# développer et tester
git add .
git commit -m "Description précise"
git push origin feature/<votre-fonction>
```

Ouvrir ensuite une Pull Request vers `develop`. Ne jamais pousser directement sur `main`.
