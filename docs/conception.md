# Conception

## Histoire

- **Ligne alternative.** Morvaen, resté humain, est le guide. Le joueur est celui qui a fracturé le temps.
- **La boucle.** Mourir, c'est remonter le temps : les salles changent, Morvaen se souvient (`data/textes.json`).
- **But.** Dix éclats du temps, un par zone. La Sylvarche garde le premier.
- **Antagoniste.** Le héros d'Arcane Surge, capuche bleue, venu d'une ligne où Morvaen est le monstre. Il apparaît à la
  fin du prototype ; il est prévu comme boss final.

On reprend un genre (roguelike d'action par salles), jamais les noms, les personnages, l'art ou les textes d'un jeu existant.

## Boucle d'une partie

Salle (2 à 4 vagues) → cristal (1 Écho parmi 3 ou 4) ou source (soin) → 2 portails au choix → … → salle 5 → boss.

| Portail | Salle | Récompense |
|---|---|---|
| Écho | normale | 1 Écho parmi 3 |
| Source | normale | 45 % des PV |
| Tumulte | une vague de plus | 1 Écho parmi 4, rares garantis |
| Grand Cerf | gardien (une fois par partie) | 1 Écho rare et +15 PV max |

## Épéiste

- **Combo** : 10, 11, puis 21 dégâts. Le 3e coup repousse et interrompt. La visée va seule vers l'ennemi le plus proche,
  de préférence dans la direction du joystick.
- **Esquive** : 0,27 s d'invincibilité, recharge 0,85 s. voir les sorts ci-dessous.
- **Retour d'Écho** : rejoue à l'envers les 3 dernières secondes et rend les PV de ce moment (45 % au moins).

## Sorts

Quatre runes, deux équipées à la fois. Trois puissances selon la durée d'appui : court (faible), 0,28 s (moyen), 0,8 s (fort).

| Rune | Sort | Faible / moyen / fort | Recharge |
|---|---|---|---|
| Foudre | Fente-éclair, traverse | 22 / 32 / 56, puis la foudre retombe sur le sillage | 4 s |
| Vent | Moulinet, détruit les projectiles | 0,5 / 0,95 / 1,3 s, puis une rafale | 6 s |
| Feu | Vague ardente, brûle | 17 / 30 / 52 | 3,2 s |
| Givre | Éclats, ralentissent | 3 / 5 éclats / crête de glace | 3,6 s |

**Fusion** : deux runes différentes lancées à moins d'une seconde (le compte s'arrête pendant une charge ou la roue).
Feu + vent, Tornade de flammes. Feu + givre, Choc de vapeur. Feu + foudre, Nova de plasma. Givre + vent, Blizzard.
Foudre + vent, Œil de l'orage. Foudre + givre, Prison de cristal.

**Roue du grimoire**, au choix du joueur dans les Paramètres (accueil ou Pause), gardé dans son profil ; `?roue=1` ou `?roue=2` force
une version pour les essais. De base, la 2 : (1) un bouton à part équipe une
rune ; (2) deux appuis rapides, le second tenu, équipent la rune **et** la lancent, donc fusionnent avec le premier appui.
Dans les deux cas, le temps tombe à 10 % pendant que la roue est ouverte. Code : `gestes.gd` et `sorts.gd`.

## Créatures

| Créature | Rôle | Réponse |
|---|---|---|
| Champignon sauteur | bondit après s'être tassé | esquive de côté |
| Lapin-épine | rapide, zigzague | combo |
| Feu-follet | éventail de 3 orbes | se glisser entre, Moulinet |
| Pixie sombre | 3 aiguilles rapides, garde ses distances | Fente |
| Dryade flétrie | soigne, ou fait jaillir des racines | la viser d'abord |
| Grand Cerf | charge ; étourdi s'il percute un obstacle | l'attirer contre un rocher |

**La Sylvarche** : (1) racines, balayage, pétales, sbires ; (2) écorce à 10 % de dégâts tant que vivent ses 3
Fleurs-sèves, puis 5 s de vulnérabilité (+50 %) ; (3) les Fractures lumineuses du sol s'embrasent : ne pas rester dessus.

## Technique

- `scripts/principal.gd` : enchaînement des écrans. `scripts/monde/salle.gd` : une salle, tout avance par `tick()`
  (pause, arrêt sur image, ralenti). Pas de moteur physique : cercles et bord en superellipse.
- Monde rendu dans un SubViewport à part, interface par-dessus.
- Graphismes fins (les anciens restent avec `?hd=0`) : mêmes sculptures, deux fois plus fines, dégradés et lignes intérieures
  (`tools/art/hd.py`), monde en pleine définition, lueur dans `ecran.gdshader`. Le jeu et ses distances ne changent pas.
- Éclairage réaliste, en option dans les Paramètres (actif de base ; `?lumiere=0` le coupe, `?ips=1` affiche les images par seconde) : relief des images (`…_n.png`), huit lampes au plus (sorts,
  tirs, champignons, runes), ombres portées, flaques avec reflets, brume et rayons (`scripts/monde/eclairage.gd`, `shaders/`).
  `?coupe=brume+sol+acteurs+reflets+ombres` coupe des morceaux pour mesurer leur coût. Bruit et flaques : `tools/art/ambiance.py`.
- Impacts : secousse dans le sens du coup, au carré de ce qui reste, la même à 60 et à 120 images par seconde (`tremble()`, `salle.gd`).
  Arrêt sur image à 60 i/s : 50 ms coup simple, 67 ms critique, 83 ms coup lourd, 100 ms critique lourd. L'épée seule arrête l'image sur
  un critique, pas les Échos : sinon le jeu paraît ramer. Hauteur des sons de contact : ±8 %.
- Équilibrage dans `data/ennemis.json`, `data/echos.json`, et `COUPS` dans `heros.gd`.
- **Images** : l'Épéiste et Morvaen sortent du modèle en volume d'Arcane Surge (`tools/art/heros_atlas.gd`, à lancer
  dans ce dépôt-là, avec `W = 60` et `H = 56` dans `hero_model.gd`). Créatures, décor et sols : sculptés en Python
  (`tools/art/vox.py`). Les Fractures du sol, `tools/art/fractures.py` : le sol fin est brisé en plaques
  soulevées ou glissées, vues de biais, avec leur tranche de terre et de roche ; l'énergie violette coule au fond
  (`shaders/fracture.gdshader`). Peu de branches, sinon on croit voir des lianes. L'opacité de `sol_3_lueur.png` est aussi la
  zone qui blesse chez le boss (environ 7 000 pixels). Refaire ensuite `ambiance.py`. Portraits, icônes et une partie des sons : repris d'Arcane Surge.
- Éclairs : plasma, trois filaments recalculés à chaque image (`scripts/monde/foudre.gd`) ; ils éclairent la salle. Pour les revoir
  tous : `--salle=2 --graine=5 --demo=eclairs`.
- Musiques originales écrites par code (`tools/son/musique.py`), jouées avec la banque FluidR3 GM (Frank Wen, licence MIT) : titre,
  boss, et trois combats (`combat_1` guitares, `combat_2` électronique, `combat_3` tambours), chacun avec sa version calme
  (`calme_N`, même tempo) dès que la salle est vidée. Playlist de base : le morceau change à l'entrée d'une salle s'il a duré
  au moins 40 s, dans le désordre, sans répétition.
- Lames, impacts, morts et esquives : `tools/son/effets.py`, du bruit et des chocs, jamais de note tenue. Contact de l'épée : quatre
  familles (`c1_` tranchant, de base ; `c2_` lourd ; `c3_` arcade ; `c4_` acier), 12 variantes chacune, jamais deux fois la même
  de suite, force et hauteur un peu au hasard.
- Paramètres : volumes général, musique et effets ; « Options avancées » : contact de l'épée et musique de combat, avec essai
  immédiat. `?contact=1` à `4`, `?morceau=0` à `3` et `?sansmusique=1` pour les essais.

## Suite prévue

1. Les 6 autres classes (Mage, Archer, Clerc, Nécromancien, Chevalier, Berserker), avec leurs grimoires.
2. Havre-Aube : améliorations permanentes entre les parties.
3. Zones 2 à 10, leurs boss, et le Porteur de l'autre ligne en boss final.
