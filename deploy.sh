#!/usr/bin/env bash
# Déploiement : met à jour le code depuis main, reconstruit et relance les containers.
# Usage : bash deploy.sh   (depuis n'importe quel dossier)

# -e : stop à la première erreur
# -u : erreur si une variable n'est pas définie (évite les fautes de frappe)
# -o pipefail : une commande qui échoue dans un pipe (a | b) fait échouer le pipe
set -euo pipefail

# Tout le script est dans une fonction appelée à la dernière ligne :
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
  echo "==> git pull"
  git pull --ff-only origin main   # refuse si l'historique a divergé

  # 4. Construire d'abord : si le build échoue, set -e arrête le script
  #    et les anciens containers continuent de tourner.
  echo "==> docker compose build"
  docker compose build

  # 5. Relancer uniquement les containers de CE projet (pas de down, jamais de -v)
  echo "==> docker compose up"
  docker compose up -d

  # 6. default.conf est monté en volume : on recrée nginx pour qu'il relise le fichier
  echo "==> Recréation de nginx (prise en compte de default.conf)"
  docker compose up -d --force-recreate --no-deps nginx

  # 7. Vérifier que l'application répond (30 essais, 2 s d'intervalle)
  echo "==> Vérification de l'application"
  for i in $(seq 1 30); do
    if curl -fsS -o /dev/null http://127.0.0.1:7700/categories; then
      echo "OK : l'application répond (essai $i)"
      break
    fi
    if [ "$i" -eq 30 ]; then
      echo "ERREUR : l'application ne répond pas. Logs :" >&2
      docker compose ps >&2
      docker compose logs --tail 50 api nginx >&2
      exit 1
    fi
    sleep 2
  done

  # 8. Nettoyer les images orphelines (ne touche pas aux volumes)
  echo "==> Nettoyage des images orphelines"
  docker image prune -f

  echo "==> Déploiement terminé"
}

main "$@"