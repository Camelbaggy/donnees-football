# CLAUDE.md

Dépôt de **données** : `championnats/` (championnats nationaux du dashboard Coupes d'Europe), `internationales/` (Coupe du monde,
Euro, Ligue des nations, Coupe du monde des clubs, Coupe intercontinentale) et `coupes/` (Coupe de France, Trophée des champions), servi par GitHub Pages.
Tout est en français (logs, messages de commit).

- Il ne contient que des fichiers JSON générés par les workflows. Le code (`ligues.py`, `journees_wiki.py`,
  `run_ligues.py`, `run_internationales.py`), la page et toute la documentation (`CLAUDE.md`, `docs/etude_championnats.md`) sont dans
  Camelbaggy/coupes-europe : y modifier le code, pas ici. Les workflows d'ici prennent le code de `main` (entrée `ref`
  pour essayer une branche) : fusionner là-bas avant de relancer ici.
- **Ne jamais modifier `championnats/`, `internationales/` ni `coupes/` à la main** (ni committer de données générées en local) : les workflows sont seuls
  auteurs. Seuls `.github/` et README / CLAUDE.md se modifient ici.
- `collecte_championnats.yml` (dispatch : `date` ou `du` + `au`, `ligues`, `ref`) : `run_ligues.py`, puis
  `.github/scripts/publier.sh` (push robuste, rebase `-X theirs`).
- `battement.yml` (~330 min, se relance) + `veille_secours.yml` (cron :37) : veille de la collecte quotidienne (`veille_ligues.py`), qui
  relance `collecte_championnats.yml -f date=J` ; `etat_championnats.json` (racine) est lu par la veille et par la notification commune.
- `reconstitution_championnats.yml` (dispatch, auto-relance) : jours passés de la saison (`run_ligues.py --reconstituer`), classement recalculé.
- `championnats/clubs/` (fiches de club et de joueur, `fiches_ligues.py`) : régénéré après chaque collecte et chaque reconstitution ;
  `correspondances.json` = clubs ESPN rapprochés d'une fiche UEFA (preuve : un match de coupe commun).
- `.nojekyll` doit rester à la racine (Pages sans Jekyll).
- `reconstitution_internationales.yml` (dispatch : `comp`, `edition`, `ref` ; auto-relance, groupe `internationales`) : éditions récentes des
  compétitions internationales (`run_internationales.py --reconstituer`, liste `EDITIONS` du dépôt de code) -> `internationales/`.
- `collecte_internationales.yml` (dispatch : `date` obligatoire, `ref` ; groupe `internationales`, timeout 50 min) : UN jour de toutes les compétitions
  internationales qui jouent (`run_internationales.py --date J --etat`), puis `publier.sh` (ajoute aussi `etat_internationales.json`). Lancé par la veille
  (`battement.yml` / `veille_secours.yml` -> `veille_ligues.py`, famille « internationales » : jamais un jour sans match) ; pas d'alerte ntfy d'échec.
  `etat_internationales.json` (racine) est lu par la veille et par la notification commune (France, phases finales, clubs du monde).
- `historique_internationales.yml` (cron lundi 6 h 23 UTC + dispatch : `comps`, `relire`, `ref` ; auto-relance ; groupe `internationales`, timeout 58 min, budget 45) :
  `histoire_internationale.py` du dépôt de code -> `internationales/historique/` (`<comp>.json` = résultats de TOUTES les éditions, `equipes/<code>.json` = bilans et
  palmarès calculés, `index.json`, `etat.json`). Premier remplissage : `gh workflow run historique_internationales.yml --ref main` (un passage suffit, ~1 min). Ni état ni alerte.
- `rattrapage_ia_internationales.yml` (cron 6 h 41 et 15 h 41 UTC + dispatch : `comp`, `edition`, `max_cartes`, `depuis`, `ref` ; auto-relance ; groupe `internationales`) : résumés des matchs des clubs français et de l'équipe de France
  (`run_internationales.py --rattraper-ia`, `resumes_intl.py` du dépôt de code) -> cartes `french_clubs_focus` des fichiers de jour. Secret `GEMINI_API_KEY` (aussi passé à la collecte et à la reconstitution, `AI_BUDGET_SECONDS`) ; sans lui : résumés déterministes, aucun échec.
- `internationales/fiches/` : `collecte_internationales.yml` et `reconstitution_internationales.yml` exécutent `fiches_internationales.py` après la collecte
  (étape « Fiches (jamais bloquant) », 12 min au plus) : `fiches/selections/`, `fiches/clubs/`, `fiches/joueurs/`, `fiches/cache/`. Fichiers générés seulement.
- `collecte_coupes_nationales.yml` (dispatch : `date` facultative, `coupes`, `ref` ; groupe `coupes-nationales`, timeout 50 min) : UN jour de la Coupe de France (dès le 7e tour, ESPN) et du Trophée des champions
  (`coupes_nationales.py --etat`) -> `coupes/<cle>/<édition>/` (jour, `index.json`, `programme.json`), `coupes/index.json`, `coupes/clubs_pro.json`, puis `publier.sh` (ajoute aussi `etat_coupes_nationales.json`).
  Lancé par la veille (`battement.yml` / `veille_secours.yml` -> `veille_ligues.py`, famille « coupes nationales » : premier relevé du jour dès 9 h UTC même sans match, puis dès qu'un match est terminé depuis 2 h) ;
  pas d'alerte ntfy d'échec. `etat_coupes_nationales.json` (racine) est lu par la veille et par la notification commune (Trophée toujours, Coupe de France dès les 32es ou si un club de L1 / L2 joue).
- `reconstitution_coupes_nationales.yml` (dispatch : `coupes`, `du` ; auto-relance, groupe `coupes-nationales`) : jours passés sans fichier (`coupes_nationales.py --reconstituer`), jamais d'état ni de notification.
- `transferts_recents.yml` (dispatch : `ref` ; groupe `transferts-recents`, ~2 min) : derniers mouvements annoncés de chaque championnat (`alertes_transferts.py` du dépôt de code, FotMob) -> `championnats/transferts/alertes.json`
  (48 h, lu par le serveur de notifications de l'appli), `recents.json` (10 jours, page Transferts), `alertes_vus.json` (mémoire). Lancé par la veille : 60 min en mercato, 30 min les derniers jours, sinon 6 h.
- `videos.yml` (dispatch : `depuis` = rattrapage auto-relancé, `ref` ; groupe `videos`) : résumés vidéo officiels (`videos_matchs.py` du dépôt de code, règles dans `docs/regles/videos.md` là-bas) -> `championnats/videos/`.
  Lancé par la veille toutes les heures, nuit comprise. Secret facultatif `YOUTUBE_API_KEY` (pays bloqués, durée) ; pas d'alerte d'échec.
