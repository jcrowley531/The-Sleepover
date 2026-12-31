# The Sleepover

You're at a sleepover. Stick alien toys to the ceiling, which is also the floor of Mom and Dad's bedroom.
When Dad storms downstairs, hide. Survive until 6 AM. Don't throw anything and you lose for being a coward.

- `project/` is the game, made in Godot 4.8. Open `project/project.godot`.
  - `scripts/sim.gd`: the rules. Night length, Dad's speed, chances and nerve are at the top.
  - `scripts/room.gd`: the living room and the list of hiding spots.
  - `scripts/figure.gd`: the kids, Dad and the alien. `scripts/night_view.gd`: camera, controls and sounds.
- `updates/` is what installed copies download when they open. Don't move or delete `updates/base/`.

To send out a change: `project/tools/publish.sh "What changed"`, test it, then push to `main`.
