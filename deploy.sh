#!/usr/bin/env bash
# Déploiement : met à jour le code depuis main, reconstruit et relance les containers.
# Si la nouvelle version ne répond pas, on revient automatiquement à la version précédente.
# Usage : bash deploy.sh   (depuis n'importe quel dossier)

# -e : stop à la première erreur
# -u : erreur si une variable n'est pas définie (évite les fautes de frappe)
# -o pipefail : une commande qui échoue dans un pipe (a | b) fait échouer le pipe
set -euo pipefail

# Relance les containers de CE projet (pas de down, jamais de -v)
start_stack() {
  docker compose up -d
  # default.conf est monté en volume : on recrée nginx pour qu'il relise le fichier
  docker compose up -d --force-recreate --no-deps nginx
}

# Renvoie 0 si l'application répond, 1 sinon (30 essais, 2 s d'intervalle)
wait_for_app() {
  for i in $(seq 1 30); do
    if curl -fsS -o /dev/null http://127.0.0.1:7700/categories 2>/dev/null; then
      echo "OK : l'application répond (essai $i)"
      return 0
    fi
    sleep 2
  done
  return 1
}

show_logs() {
  echo "---- docker compose ps ----" >&2
  docker compose ps -a >&2
  echo "---- logs api / nginx ----" >&2
  docker compose logs --tail 50 api nginx >&2
}

# Tout le script est dans main(), appelée à la dernière ligne :
# bash lit donc le fichier en entier AVANT de l'exécuter, et un `git pull`
# qui modifie deploy.sh pendant l'exécution ne casse pas le déploiement en cours.
main() {
  # 1. Se placer dans le dossier du script (= racine du repo)
  cd "$(dirname "$(readlink -f "$0")")"
  echo "==> Dossier : $(pwd)"

  # 2. Vérifier la présence de .env
  if [ ! -f .env ]; then
    echo "ERREUR : fichier .env absent. Fais : cp .env.example .env puis remplis-le." >&2
    exit 1
  fi

  # 3. Mettre à jour le code depuis main, sans écraser de travail local
  if [ "$(git rev-parse --abbrev-ref HEAD)" != "main" ]; then
    echo "ERREUR : le serveur n'est pas sur la branche main." >&2
    exit 1
  fi
  if ! git diff --quiet || ! git diff --cached --quiet; then
    echo "ERREUR : modifications locales non commitées sur le serveur :" >&2
    git status --short >&2
    exit 1
  fi
  PREV=$(git rev-parse HEAD)          # version actuellement en ligne
  echo "==> git pull"
  git pull --ff-only origin main      # refuse si l'historique a divergé
  NEW=$(git rev-parse HEAD)

  # 4. Construire d'abord : si le build échoue, les anciens containers
  #    tournent toujours ; on remet juste le code dans son état précédent.
  echo "==> docker compose build"
  if ! docker compose build; then
    echo "ERREUR : build échoué, l'ancienne version reste en ligne." >&2
    git reset --hard "$PREV"
    exit 1
  fi

  # 5. Relancer les containers
  echo "==> docker compose up"
  start_stack

  # 6. Vérifier que la nouvelle version répond, sinon retour arrière
  echo "==> Vérification de l'application"
  if ! wait_for_app; then
    echo "ERREUR : la nouvelle version ne répond pas." >&2
    show_logs
    if [ "$PREV" != "$NEW" ]; then
      echo "==> ROLLBACK vers $PREV" >&2
      git reset --hard "$PREV"
      docker compose build
      start_stack
      if wait_for_app; then
        echo "Ancienne version remise en ligne." >&2
      else
        echo "ERREUR : l'ancienne version ne répond pas non plus." >&2
        show_logs
      fi
    fi
    exit 1   # le job reste rouge dans tous les cas
  fi

  # 7. Nettoyer les images orphelines (ne touche pas aux volumes)
  echo "==> Nettoyage des images orphelines"
  docker image prune -f

  echo "==> Déploiement terminé ($NEW)"
}

main "$@"