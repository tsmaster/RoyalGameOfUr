class_name UrText
extends RefCounted
## Longer text shown in the game.

const HOW_TO_PLAY := """[b]Goal[/b]
Be first to take all seven of your pieces along your path and off the board.

[b]Your path[/b]
Enter along your own row, right to left over four squares. Then go left to \
right along the middle row, which both players share. Finally turn back into \
your own row for the last two squares, and off.

Light uses the bottom row, Dark the top row.

[b]Turns[/b]
Roll four dice. Each shows a mark or nothing, and you move one piece that many \
squares (0 to 4). If you roll 0, or no piece can move, the turn passes. If any \
piece can move, you must move one.

[b]Rules[/b]
- Only one piece fits on a square.
- Land on an opposing piece in the middle row to send it back to the start.
- [color=yellow]Rosettes[/color] give you another roll.
- A piece on the middle rosette cannot be captured.
- Bearing off needs the exact number.

[b]Controls[/b]
Enter, A or click: roll, or move the highlighted piece.
Arrows or D-pad: choose a piece. The mouse can point at one.
Esc or B: pause menu.

These are the rules reconstructed by Irving Finkel."""
