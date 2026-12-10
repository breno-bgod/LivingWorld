# Living World — Pixel Fantasy 2.5D
The existing 45-degree camera, simulation, saves, project.godot and all 190 original PNGs remain.
- Shared pixel density: default 360 logical vertical lines (integer display blocks); fine and classic options. HUD remains at native resolution. This is a screen-space style pass, not a claim of reduced GPU rendering resolution.
- Derived sprites: bounded per-category texture sizes, alpha cutout, nearest mip sampling, hue-preserving palette treatment and persistent cache. The originals are unchanged.
- Terrain: world-anchored stepped grass/clay clusters; common olive, warm soil and stone palette; matte lighting. Foundations, stairs and district platforms use patterned masonry; modular planks receive a matching surface.
- Characters (both player and batched residents), grass, trunks, water and building geometry share matte/toon lighting and color ramps. Weather, tides, movement, collisions and construction states remain.
- Shadows are sharper and the default range is reduced. Detailed wet normals and ground ripples are off by default, available in the menu.
- This is a unified rendering/material pass, not a manual redraw of all assets or an exact reconstruction of hidden faces. The existing perspective mismatch of source art can still require hand-crafted asset variants. Verify visuals and FPS on the target PC.
