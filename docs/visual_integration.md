# Visual integration — first corrective pass

Based on screenshots of elevated houses, bright white sprite borders, fragmented crowns and player/stump overlap.

- New initial residences search nearby dry, gentle terrain and avoid existing lots, service locations, paths and trees. New construction orders reject steep plots. Old saves keep their coordinates and use segmented retaining blocks; very steep old lots can still require tall supports. No terrain mesh or hydrology mutation.
- The illustrated shader now uses controlled day/night/weather tint rather than double diffuse lighting. A conditional edge filter suppresses bright matte contamination at the silhouette, preserves opaque interior detail, and uses alpha cutout. Original PNGs remain unchanged; no claim that every fringe is removed.
- Houses use smaller sprite sizing and an adjusted base anchor. Structural shells cast shadows only while the art is visible; collision remains separate. Exhibition buildings use a simple shadow proxy. Fixed-angle images remain imperfect approximations of 3D volume.
- Broadleaf trees now use one main silhouette, a cheap shadow proxy and shorter/darker branches; procedural trees are the fallback. Stumps are smaller and gain a physical collider for the player. Fallen logs and decorative branches have a thinner visual profile.
- Reduced overlapping foliage cards. No measured FPS gain, no global asset re-export, no new texture licenses claimed. The same project and all 190 tracked PNGs remain.
- Godot runtime was not available here. Test a new world and an existing save, day/night/rain, character movement around stumps and houses, shadows, camera, construction phases, and FPS before treating this as final.
