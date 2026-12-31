# Conception

## Histoire

- **Où on est.** Au fond du Cœur du Surge, à la fin d'Arcane Surge, le temps s'est fendu et quelqu'un est tombé dedans. Ce monde
  est un **Écho** : une seconde de l'ancien monde, coincée à 5 h 59. Mourir, c'est remonter le fil. L'**Orbe d'Écho** garde
  les trois dernières secondes : elle se brise, on revient en arrière.
- **L'Horloge du monde** a perdu ses trois aiguilles, tombées en éclats : Hier (la Sylvarche, Bois des Lucioles),
  Aujourd'hui (Gharok, Collines d'Ambre), Demain (l'Hydre, Marais Murmurants). Au Cœur de l'Écho attend l'Autre Porteur.
- **La vérité** (à ne pas dire trop tôt) : le Porteur d'Arcane Surge a gagné, et il est rentré. Le héros est la copie que le temps a
  gardée. L'enfant perdu dans le bois et le vieux Tobin du village sont la même personne.
- **Quatre fins** : refermer la Fracture, garder la seconde, prendre la couronne (deux pactes avec la Voix), ou poser deux
  mains sur l'aiguille (avoir épargné la Sylvarche, Gharok et l'Hydre). Chaque fin ouvre une boucle de plus (9 au plus),
  choisie au départ : vie des ennemis +30 %, coups +20 %, XP et éclats +25 % par boucle (`Jeu.tour()`).

On reprend un genre (roguelike d'action par salles) ; les clins d'œil (gâteau, borne, tuyau vert, code au titre…) restent des
allusions écrites à notre façon : jamais les noms, les personnages, l'art ou les textes d'un jeu existant.

## Boucle d'une partie

Havre-Aube → la Fracture → 4 régions. Une région : 5 salles puis un boss. Salle (2 à 4 vagues) → cristal (1 Écho parmi 3 ou 4) ou
source → portails au choix. Après un boss : une décision, une halte au feu, la région suivante. Région 4 : le boss, tout de suite.

| Portail | Salle | Récompense |
|---|---|---|
| Écho | normale | 1 Écho parmi 3 |
| Source | normale | 45 % des PV |
| Tumulte | une vague de plus | 1 Écho parmi 4, rares garantis |
| Gardien | Grand Cerf, Ogre ou Sorcière (une fois par région) | 1 Écho rare et +15 PV max |
| Rencontre | pas de combat (salles 2 et 4) | un choix, souvent un fil du temps |

La partie est gardée à chaque portail (`profil.partie`) : on peut fermer le jeu et reprendre.

## Fils du temps

Un choix noue un **fil** (`destin.gd`), gardé d'une partie à l'autre, lu par les scènes, les boss et le village. Exemples : moitié de
l'éclat laissée à la Sylvarche → elle combat à contrecœur, donne une graine, et glisse une racine dans le cadran au dernier
combat. Hache volée → Gharok frappe moins fort, court plus vite. Lapin « récolté » → tous les lapins-épines sont plus coriaces.
Stèle brisée → les Fractures s'embrasent pendant le prochain boss. Liste montrée au joueur : `data/fils.json`.

| Fichier | Contenu |
|---|---|
| `data/dialogues.json` | scènes (répliques, conditions `si`, `choix`, effets `e`, suites) et habitants (`gens`) |
| `data/rencontres.json` | qui, quel décor, quelle scène, dans quelles régions, à quelle condition |
| `data/quetes.json`, `data/chroniques.json` | 18 quêtes (certaines donnent un bonus pour toujours), 25 chroniques |
| `data/village.json` | bâtiments, prix en éclats, effets par niveau |
| `data/regions.json` | décor, sols, ennemis par salle, gardien, boss, teinte de la nuit |

Effets possibles dans un choix : voir `Destin.applique()`. Conditions : `fil`, `!fil`, `fil=valeur`, `compteur>2`, `classe=mage`.

## Classes

Sept classes, huit runes chacune (quatre connues au départ, une de plus tous les trois niveaux, quatre dans la roue), 28 fusions
communes avec l'accent de chaque classe, un ultime (jauge remplie en combattant).

| Classe | Don | Ultime |
|---|---|---|
| Épéiste | Lame vive. Ton 3e coup touché retire 0,5 s à toutes les recharges. | Mille lames. Vingt lames spectrales traversent tout ce qui respire autour de toi. |
| Mage | Résonance. Tes fusions frappent 25 % plus fort et rendent la moitié de la recharge des deux runes. | Météore arcanique. Un météore déchire le ciel de l'Écho et tombe où tu regardes. |
| Archer | Œil du chasseur. Plus la cible est loin, plus tu frappes fort : jusqu'à +40 %. | Pluie d'étoiles. Seize étoiles tombent sur tes ennemis. Fais un vœu. |
| Clerc | Grâce. Les soins en trop deviennent un bouclier, et chaque fusion te rend 6 PV. | Jugement solaire. Un pilier de lumière brûle tes ennemis et te rend 35 PV. |
| Nécromancien | Moisson. Un ennemi vaincu sur quatre se relève en squelette à ton service (3 au plus). | Armée des morts. Une onde d'ombre, puis six squelettes se lèvent ensemble. |
| Chevalier | Bastion. Armure de 14 %. Une esquive au dernier moment donne 12 de bouclier. | Rempart sacré. Une onde repousse tout, et 60 de bouclier t'enveloppent. |
| Berserker | Fureur. Jusqu'à +60 % de dégâts quand ta vie baisse. Chaque ennemi vaincu te rend 2 PV. | Déchaînement. Un choc de titan, puis 8 s de frénésie. |

**Niveaux** : 1 à 30 par classe. Chaque niveau donne 2 points d'attribut et 1 de compétence. Trois branches par classe, sept nœuds
et une clé de voûte chacune (13 points dans la branche ; deux clés au plus). Données : `data/classes.json`, `data/competences.json`.

## Sorts

Trois puissances selon la durée d'appui : court (faible), 0,28 s (moyen), 0,8 s (fort). Runes de l'Épéiste au départ :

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

| Région | Créatures | Gardien | Boss |
|---|---|---|---|
| Bois des Lucioles | champignon, lapin-épine, feu-follet, pixie, dryade | Grand Cerf | la Sylvarche |
| Collines d'Ambre | gobelin, archer gobelin, loup d'ambre, chaman, brute | Ogre | Gharok, le Possédé |
| Marais Murmurants | crapaud, vipère, noyé, feu-follet | Sorcière | l'Hydre des Brumes |
| Cœur de l'Écho | tes Reflets : les classes que tu as jouées | | l'Autre Porteur |

- **La Sylvarche** : racines, balayage, pétales ; écorce tant que vivent ses 3 Fleurs-sèves ; Fractures qui s'embrasent.
- **Gharok** : balayage, saut, tourbillon, crevasses ; à genoux à la fin, le héros décide.
- **L'Hydre** : trois têtes, une seule barre ; chaque tête vaincue rend les autres plus rapides.
- **L'Autre Porteur** : il fusionne, il esquive, et il a sa propre Orbe d'Écho.
- **Sa Majesté le Roi-Poule** : frapper cinq fois une poule du village, puis insister.

## Technique

- `scripts/principal.gd` : enchaînement des écrans. `jeu.gd` : partie, niveaux, sauvegarde. `destin.gd` : fils, quêtes, village.
  `recit.gd` joue les scènes, `monde/lieux.gd` plante village, haltes et rencontres, `monde/boss.gd` est la base des boss. `scripts/monde/salle.gd` : une salle, tout avance par `tick()`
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
- Difficulté par région : `Jeu.durete()` (vie) et `Jeu.danger()` (coups). Repères au robot : adresse 0,6 depuis le niveau 1, environ
  une victoire sur deux avec le butin (2 sur 14 sans lui), les défaites presque toutes au boss final. Mesuré avant le butin : niveau 30,
  toutes en surface, la moitié en boucle 3, aucune en boucle 8 (`--boucle=3`).
- Butin (`scripts/monde/butins.gd`, images : `tools/art/butin.py`) : 10 % par ennemi, jusqu'à +14 % quand le héros est blessé, +2,5 % par
  ennemi tombé sans rien laisser, plus pour les gros. Petit cœur 12 % de la vie, plaque 15 % ; gardiens et repères des boss : en grand.
  Bouclier : `Jeu.bouclier`, au plus 60 % de la vie max, dépensé avant elle, gardé de salle en salle.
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
  boss, village (`havre`), boss final (`final`), et trois combats (`combat_1` guitares, `combat_2` électronique, `combat_3` tambours), chacun avec sa version calme
  (`calme_N`, même tempo) dès que la salle est vidée. Playlist de base : le morceau change à l'entrée d'une salle s'il a duré
  au moins 40 s, dans le désordre, sans répétition.
- Lames, impacts, morts et esquives : `tools/son/effets.py`, du bruit et des chocs, jamais de note tenue. Contact de l'épée : quatre
  familles (`c1_` tranchant, de base ; `c2_` lourd ; `c3_` arcade ; `c4_` acier), 12 variantes chacune, jamais deux fois la même
  de suite, force et hauteur un peu au hasard.
- Paramètres : volumes général, musique et effets ; « Options avancées » : contact de l'épée et musique de combat, avec essai
  immédiat. `?contact=1` à `4`, `?morceau=0` à `3` et `?sansmusique=1` pour les essais.

- Essais : `--zone=1..4 --salle=6 --dote=1`, `--genre=rencontre --rencontre=lapin`, `--genre=halte`, `--genre=poules`, `--village=1`,
  `--classe=mage --niveau=12 --comp=0_c,1_3`. Photos dans n'importe quel état : `tools/capture.gd`.
