# Animation and collision pass (review branch)
- Existing project.godot, assets and save schema preserved.
- Default pixel renderer now draws jointed two-link limbs for humans and animals. It is a procedural pixel rig, not a native Godot Skeleton2D/3D with weighted skins. Existing walk/run/work/fishing/swim/carry poses are articulated; seated rest is wired into resident behavior. Jump/fall/trip/dive/fight pose definitions are groundwork only, not gameplay actions.
- Nearby village NPCs sweep their existing CharacterBody3D against layer 1 as well as occupancy checks; virtual NPCs retain the cheap logical checks. Remote resident/caravan and animal sprites sweep a small proxy, retaining their last safe visual position. This is not pathfinding, and does not update remote logical simulation locations.
- Add collision to selected missing solid architectural pieces and foundation proxies; preserve entrances and the existing build-phase mechanism. Floors/stairs still use the existing height solver; no automatic collider for every decoration.
- Godot runtime validation pending. Test pixel silhouettes at 45 degrees, running, resting, swimming, fishing and hauling. Test player, local NPC, animals, remote residents against walls, foundations, roofs and modular props; check doors, steps, terrain transitions, streaming, construction, and FPS. Do not merge until Godot parses and the integration/visual smoke tests pass.

## Follow-up: playable body actions
- Space: vertical velocity and gravity, apex transitions to fall, landing recovery and ceiling sweep. An abrupt support-height drop starts falling.
- A frontal blocked sprint triggers a stumble and recovery (not a ragdoll).
- Q: brief directional dive near deep water, then swimming. No underwater exploration or oxygen system.
- R: timed punch with range, direction and obstruction checks; adult local NPCs lose energy and react. No full combat AI, health or weapons system. Animals and remote NPCs do not use this motor yet.
- Pixel and optional mesh poses are separate; tests/body_actions.gd covers the pure action state machine. Run godot --headless --path . -s tests/body_actions.gd and gameplay/visual smoke tests before merging. Runtime not verified here.
