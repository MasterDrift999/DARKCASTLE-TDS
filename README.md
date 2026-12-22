# DARKCASTLE TDS

A reverse tower defence made in Godot 4. You're on the DARKLORD's side: place traps and minions to stop HenryTheHero and his army before they break down the castle door.

**[Play it in your browser](https://masterdrift999.github.io/DARKCASTLE-TDS/)**

![Gameplay](screenshots/gameplay.gif)

## How to play

- Pick a defence from the shop on the right, then click a tile to place it. Traps go on the path, minions on the stone next to it.
- Click a placed defence to sell it for 80% of its cost, or to change where a vulture flies.
- Start each wave with the button in the top right, or turn on AUTO.
- Survive 20 waves. Henry shows up in the last one, and if he reaches the door you lose.
- Esc pauses. Right click cancels placing.

## Defences

| Defence | What it does |
|---|---|
| Spike trap | Stabs everything standing on it |
| Goblin | Throws rocks |
| Totem | Magic pulse that hits everything in range |
| Slime pit | Slows enemies down |
| Warlock | Magic splash damage, and can see camo archers |
| Vulture | Circles its nest and drops eggs on the path |

## Enemies

Villagers, knights that shrug off magic, healers, camo archers that sneak past most defences, Russel the dog in wave 10 and HenryTheHero himself in wave 20. From wave 11 everyone gets tougher.

![Henry's wave](screenshots/henry.png)

## Running it

Open the folder in Godot 4.8 and press Play. All the balance numbers (health, damage, costs, waves) are in `balance.json`.

## Credits

- Character and defence art: MasterDrift999, drawn in Pixelorama (source files in `Sprites/`)
- Font: Pirata One by Rodrigo Fuenzalida and Nicolas Massi, SIL Open Font License
- Music: ["Boss Battle #2 [8 bit]"](https://opengameart.org/content/boss-battle-2-8-bit) by nene, CC0 (public domain)

Work in progress: this is level 1 of a planned 10.
