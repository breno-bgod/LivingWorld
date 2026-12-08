# NPC Vertex Animation Textures (VAT)

This is a native implementation inspired by the VAT concept presented by shadecore_dev, not an installation or copy of the external addon. It bakes the existing procedural actor meshes once at startup into two RGBAF textures (positions and normals), 84 frame columns (7 clips × 12 poses), with one row per vertex. The vertex shader interpolates between neighboring frames. The main player remains on the original articulated rig for responsive action animations.

NPCs retain individual CharacterBody3D nodes, attributes and autonomous routines; only their rendering is batched. Each occupied 24 m region has one MultiMesh, with a custom AABB covering the animated poses. Nearby NPCs are rendered; overview mode hides their VAT representation, but their simulation continues. The existing 80-person live population limit has not been increased. Each region supports up to 80 instances.

The four INSTANCE_CUSTOM values are small numeric clip IDs, phase, and transition weight instead of packed bitfields, so the design targets the Godot 4 Compatibility renderer. The previous clip and current clip share normalized phase during a 0.22-second simulated transition; this is an approximation, especially for axe motion. No CPU skeleton animation is performed for batched NPCs. CPU still updates logical animation state and transforms, and texture baking occurs on the CPU at startup.

To return to the original rig, disable the exported Main node property `use_npc_vat` in the inspector and restart the scene. The code falls back automatically if the bake reports failure, but cannot detect every driver/shader compilation failure. The HUD reports visible VAT people and number of active batches.

Validation checklist in Godot:
- Run with Compatibility; check Output for shader or script errors.
- Observe idle, walking and chopping NPCs; axe should only appear during chopping.
- Verify different shirt colors, child/adult scale and elder hair.
- Move away and back; NPC routines should continue while visuals are culled.
- Toggle map overview and compare player movement and frame rate.
- Compare against use_npc_vat=false; actual CPU/GPU savings depend on hardware.

The shader and scene have not yet been run in Godot during this repository update. No performance figures are claimed.
