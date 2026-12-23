#!/usr/bin/env bash
# Publie championnats/, internationales/, coupes/, etat_championnats.json, etat_coupes_nationales.json, etat_secondaires.json, etat_ameriques.json, etat_monde.json et etat_internationales.json (fichiers générés) sur main, push robuste (5 essais, rebase -X theirs : nos fichiers l'emportent).
# Usage : publier.sh "message de commit"
set -u
msg=${1:-"chore: championnats (mise à jour automatique)"}
git config user.name "github-actions[bot]"
git config user.email "github-actions[bot]@users.noreply.github.com"
[ -d championnats ] && git add championnats
[ -d internationales ] && git add internationales
[ -d coupes ] && git add coupes
[ -d agenda ] && git add agenda
[ -f etat_championnats.json ] && git add etat_championnats.json
[ -f etat_secondaires.json ] && git add etat_secondaires.json
[ -f etat_ameriques.json ] && git add etat_ameriques.json
[ -f etat_monde.json ] && git add etat_monde.json
[ -f etat_internationales.json ] && git add etat_internationales.json
[ -f etat_coupes_nationales.json ] && git add etat_coupes_nationales.json
if git diff --staged --quiet; then
  echo "Aucune modification de championnats/, internationales/, coupes/ ni des fichiers d'état à publier."
  exit 0
fi
git commit -q -m "$msg"
for essai in 1 2 3 4 5; do
  if git push; then exit 0; fi
  echo "Push refusé (essai $essai/5) : rebase sur origin puis nouvelle tentative"
  sleep $(( (RANDOM % 16) + 5 ))
  git pull --rebase -X theirs origin main || { git rebase --abort 2>/dev/null; true; }
  # Deux collectes simultanées : le fichier agrégé de l'onglet Matchs est reconstruit d'après les fichiers réunis par le rebase (jamais bloquant)
  if [ -f code/agrege_matchs.py ] && [ -d championnats ]; then
    python3 code/agrege_matchs.py --donnees . || true
    git add championnats/agrege_matchs.json 2>/dev/null || true
    git diff --staged --quiet || git commit -q -m "chore: fichier agrégé des matchs"
  fi
done
echo "::error::Échec du push après 5 essais"
exit 1
