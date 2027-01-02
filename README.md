# DARKCASTLE TDS

A reverse tower defence made in Godot 4. You're on the DARKLORD's side: place traps and minions to stop HenryTheHero and his army before they break down the castle door.

**[Play the demo on itch.io](https://masterdrift.itch.io/darkcastletds)** or [here in your browser](https://masterdrift999.github.io/DARKCASTLE-TDS/)

![Gameplay](screenshots/gameplay.gif)

## How to play

- Press Play, pick a difficulty and choose a level. Levels 1 and 2 have a short tutorial.
- Pick a defence from the shop on the right, then click a tile to place it. Traps go on the path, minions next to it.
- Click a placed defence to upgrade it (from level 3), sell it for 80% of what you spent on it, or change where a vulture flies.
- Start each wave with the button in the bottom right, or turn on automatic waves in Settings. During a wave the same button switches to 2x speed.
- The die under your gold is a gamble: 4, 5 and 6 win gold, 1, 2 and 3 lose some. You get 3 rolls per wave, 5 in the first.
- Survive every wave. Henry shows up in the last one, and if he reaches the door you lose.
- Esc pauses. Right click cancels placing.

## Levels

| Level | Waves | |
|---|---|---|
| 1: Snow forest | 10 | Tutorial, four defences that unlock one by one |
| 2: Castle front | 20 | Two paths to one door, all six defences |
| 3: Great Hall | 30 | Two doors, upgrades |
| 4: Kitchen | 30 | Two entrances, enemies come in rushes |

Easy, Medium and Hard only change how much gold you get.

![Snow forest](screenshots/snow_forest.png)

![Great Hall](screenshots/great_hall.png)

## Defences

| Defence | What it does |
|---|---|
| Spike trap | Stabs everything standing on it |
| Goblin | Shoots rocks |
| Totem | Magic pulse that hits everything in range |
| Slime pit | Slows enemies down |
| Warlock | Magic splash damage, and can see cloaked archers |
| Vulture | Circles its nest and drops eggs on the path |

From level 3 every defence has two upgrade paths with three upgrades each. Buying the first one on a path locks the other.

## Enemies

Villagers, knights that shrug off magic, barrels with somebody inside, healers, cloaked archers that sneak past most defences, Russel the dog halfway through levels 2, 3 and 4, and HenryTheHero himself in the last wave. Later waves get faster and tougher.

![Henry's wave](screenshots/henry.png)

## Running it

Open the folder in Godot 4.8 and press Play. All the balance numbers (health, damage, costs, upgrades, waves) are in `balance.json`.

## Credits

- Characters, defences and props: MasterDrift999, drawn in Pixelorama (source files in `Sprites/`)
- Music by [nene](https://opengameart.org/users/nene)
- Sound effects by [Juhani Junkala](https://opengameart.org/content/512-sound-effects-8-bit-style), [Chequered Ink](https://ci.itch.io/400-sounds-pack), [başto](https://opengameart.org/content/nes-sounds), [Helton Yan and Beto Bezerra](https://heltonyan.itch.io/pixelcombat) ([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)), [Universfield](https://pixabay.com/sound-effects/nature-wolf-howl-140235/), [DRAGON-STUDIO](https://pixabay.com/sound-effects/horror-wolf-howl-2-359870/), [Make_More_Sound](https://pixabay.com/sound-effects/musical-8-bit-video-game-win-level-sound-version-1-145827/) and [freesound_community](https://pixabay.com/sound-effects/nature-011085-dog39s-yelping-2-59278/)
- [BoldPixels](https://yukipixels.itch.io/boldpixels) Font by Yūki (@YukiPixels), [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/)
- Floors, walls and the snowman: [Tiny Ski](https://kenney.nl/assets/tiny-ski) by Kenney, [Stone floor tiles](https://opengameart.org/node/123234) by homyakokryak, [Top Down Tiles - Dungeon Pack](https://screamingbrainstudios.itch.io/top-down-dungeon-pack) by Screaming Brain Studios, [16x16 DungeonTileset II](https://0x72.itch.io/dungeontileset-ii) by 0x72, [CC0](https://creativecommons.org/publicdomain/zero/1.0/)
- [Free Sky Backgrounds](https://free-game-assets.itch.io/free-sky-with-clouds-background-pixel-art-set) by Craftpix.net
- [Dice Roll](https://kicked-in-teeth.itch.io/dice-roll) by Kicked-in-Teeth, edited by MasterDrift, [CC BY-SA](https://creativecommons.org/licenses/by-sa/4.0/)
- Made with [Godot Engine](https://godotengine.org), [MIT](https://godotengine.org/license/). [Godot Logo Pixel Art](https://sudo-whoami.itch.io/godot-logo-pixel-art) by sudo-whoami, based on the Godot logo by Andrea Calabró, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)

All songs, sounds and licences are in [CREDITS.txt](CREDITS.txt).

Work in progress: levels 1 to 4 of a planned 10.

© 2026-2027 MasterDrift. All rights reserved, except the assets in [CREDITS.txt](CREDITS.txt), which keep their own licences.
