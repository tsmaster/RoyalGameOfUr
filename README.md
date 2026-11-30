# The Royal Game of Ur

A playable version of the ancient race game, made with Godot 4.7, using the
Finkel rules. Play against the computer, against another person at the same
screen, or watch the computer play itself.

## Running

```
./run_game.sh              # play
./run_game.sh --editor     # open the editor
```

Set `GODOT` if the binary is not called `godot`.

## Controls

| Action | Keyboard | Gamepad | Mouse |
|---|---|---|---|
| Roll, or move the highlighted piece | Enter | A | Click |
| Choose a piece | Arrows | D-pad | Hover |
| Pause menu, back | Esc | B | Right-click |

## Layout

| Folder | Contents |
|---|---|
| `game/rules/` | Position, moves and dice. No scene tree. |
| `game/ai/` | Computer players. Easy is random; Normal scores one move ahead; Hard searches three decisions ahead with expectiminimax. |
| `tools/` | Strength measurement for the computer players. |
| `game/match/` | Turn sequence, match screen and board drawing. |
| `game/screens/` | Main menu, settings and results. |
| `game/ur_root.gd` | Root context that switches between screens. |
| `addons/` | `bdg_context`, `bdg_retro_menu` (from [BDG-Godot-Addons](https://github.com/tsmaster/BDG-Godot-Addons)), `bdg_board_game_ai` (from [BDGBoardGameAI](https://github.com/tsmaster/BDGBoardGameAI)) and gdUnit4. |

## Tests and lint

```
godot --headless --path . --import                      # once on a fresh checkout
GODOT_BIN="$(which godot)" bash addons/gdUnit4/runtest.sh -a res://test
gdformat --line-length 80 game test tools
gdlint game test tools
```

## Computer strength

To play Hard (here at depth 3) against Normal over 125 games with seed 1:

```
godot --headless --path . -s tools/ur_tournament.gd -- 3 125 1
```

## Credits

- Rules as reconstructed by Irving Finkel.
- Retro menu design inspired by OneLoneCoder (javidx9).
- Scoped contexts pattern by Hovering Skull.
- Font: Press Start 2P, SIL Open Font License (`fonts/OFL-PressStart2P.txt`).
