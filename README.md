# Voleurs vs Pièges

Jeu Roblox : achète des trésors, protège-les avec des pièges dans le couloir de ta base,
et va voler ceux des autres joueurs.

## Comment on joue
- **Marché (au centre)** : des trésors défilent sur un tapis roulant. Maintiens `E` pour en acheter.
  Ils vont directement dans ta salle forte et te rapportent de l'argent chaque seconde.
- **Ta base** : un couloir avec 6 cases de pièges (case 1 = l'entrée), puis la salle forte avec 6 piédestaux.
- **Voler** : entre dans la base d'un autre, maintiens `E` sur un trésor, puis ramène-le dans ta salle forte.
  Si un piège te touche, si on te gifle ou si tu meurs, tu lâches le trésor.
- **Gifle** : tous les joueurs en ont une. Elle repousse et fait lâcher les trésors volés.
- **Verrou** : bouton à l'écran ou dalle verte dans ta salle forte. Il éjecte les intrus pendant 20 s
  et se recharge en 60 s.

## Les pièges
| Piège | Prix | Effet |
|---|---|---|
| 🍌 Peau de banane | 40 | Fait tomber le voleur, qui lâche son butin |
| 🟢 Flaque de colle | 150 | Ralentit énormément le voleur |
| 🦘 Trampoline | 600 | Éjecte le voleur vers la sortie |
| 🌀 Ventilateur géant | 2 000 | Souffle les voleurs dehors, par intermittence |
| ⚡ Barrière laser | 7 500 | Clignote, et renvoie le voleur au marché |
| 🕳️ Trappe secrète | 25 000 | S'ouvre régulièrement sous les pieds des voleurs |

## Structure du code
```
src/shared/   Config (réglages), Treasures, Traps, Format
src/server/   Main (point d'entrée), MapBuilder (la carte est générée en code),
              DataService (sauvegarde), PlotService (bases, verrou),
              TrapService, StealService, MarketService, SlapService, Monetization
src/client/   HUD (interface), Effects (éjections, prompts, rotation des trésors)
```

Tous les équilibrages (prix, durées, vitesses) se trouvent dans `src/shared/Config.luau`,
`src/shared/Treasures.luau` et `src/shared/Traps.luau`.

## Compiler
```
rojo build default.project.json -o build/VoleursVsPieges.rbxl
```

## Avant la mise en ligne
1. Dans les paramètres du jeu sur create.roblox.com :
   - **Nombre maximal de joueurs = 8** (il y a 8 bases) ;
   - activer **l'accès aux API Studio** si tu testes dans Studio.
2. Crée les Game Passes (VIP, Vitesse) et les Developer Products (packs d'argent),
   puis colle leurs ID dans `src/shared/Config.luau`.
