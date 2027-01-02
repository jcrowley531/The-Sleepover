# The Sleepover

You're at a sleepover. Stick alien toys to the ceiling, which is also the floor of Mom and Dad's bedroom.
When Dad comes down, the lights go out. Stay out of his flashlight and survive until 6 AM. Don't throw anything and you lose for being a coward.

- `project/` is the game, made in Godot 4.8. Open `project/project.godot`.
  - `scripts/sim.gd`: the rules. Night length, nerve, and the flashlight's reach are at the top; Dad's speed is in `dad_speed()`.
  - `scripts/room.gd`: the living room, the furniture, and the places Dad checks (`POSTS`).
  - `scripts/figure.gd`: the kids, Dad and the alien. `scripts/night_view.gd`: camera, controls and sounds.
- `updates/` is what installed copies download when they open. Don't move or delete `updates/base/`.

To send out a change: `project/tools/publish.sh "What changed"`, sign it with `tools/sign.py`, test it, then push to `main`.

Updates are signed. Games only install an update whose signature matches the public key in `project/scripts/signed_updates.gd`.
The private key is on the owner's computer, in Documents/Game Signing Key. It must never be put in this repository.
