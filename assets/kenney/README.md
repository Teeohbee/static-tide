# Kenney CC0 kits

Models by Kenney (www.kenney.nl), released under Creative Commons Zero (CC0 1.0):
free for commercial use, no attribution required. Each kit's `License.txt` is kept
beside its models. Only the GLB models and their textures are included.

| Folder | Kit | Version |
|---|---|---|
| `city-commercial/` | City Kit Commercial | 2.1 |
| `city-industrial/` | City Kit Industrial | 2.0 |
| `retro-urban/` | Retro Urban Kit | 2.0 |
| `watercraft/` | Watercraft Kit | 2.1 |

At night, use `KenneyKit.spawn()` (`world/look/props/kenney_kit.gd`): it swaps the models'
materials for `world/look/props/kenney_night.gdshader`, which darkens and wets the colour map
and lights the window glass with random room lights. City kit buildings read as ~3 m
storeys at scale 7.5; boats are close to 1:1.
