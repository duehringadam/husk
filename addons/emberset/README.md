# Emberset VFX (free sample)

5 of the 388 effects in the full pack, free to use. Same files, same licence.

Everything is procedural: a handful of shaders, five small noise textures and four tiny meshes.
No sprite sheets, no plugins to enable, no autoloads. The whole add-on is a few megabytes.

## Install

1. Copy the `addons/emberset` folder into your project (keep the path, the scenes point at it).
2. Drag any scene from `addons/emberset/effects/` into your level. It plays.

Each category folder holds the original effects, and its `colors` folder holds the same effects in other colours
(`effects/portal/arcane_portal.tscn`, `effects/portal/colors/arcane_portal_teal.tscn`). A colour scene is a full,
independent scene: delete the ones you do not need.

To browse every effect first, open this folder as a Godot project and press Play: `demo/gallery.tscn`
lists them all with an orbit camera. The `demo` folder is not needed in your game.

## Use from code

```gdscript
const Explosion := preload("res://addons/emberset/effects/impact/explosion.tscn")

func explode_at(point: Vector3) -> void:
    var fx := Explosion.instantiate()
    fx.auto_free = true          # frees itself when it is done
    add_child(fx)
    fx.global_position = point
```

Every effect scene has the same root script, `EmbersetEffect`:

| Member | What it does |
|---|---|
| `autoplay` | Play when the node enters the tree. On by default. |
| `one_shot` | True for bursts (impacts, explosions), false for loops (fire, portals). |
| `duration` | One-shot: seconds until `finished`. Loop: seconds it takes to die out after `stop()`. |
| `auto_free` | Free the node when it finishes. |
| `speed_scale` | Playback speed, 0.1 to 4. Set before `play()`. |
| `hue_shift` | Rotates every colour of the effect (0.5 turns fire blue). Set before adding the node to the tree. |
| `tint` | Multiplies every colour of the effect, for grey effects that a hue shift cannot change (sandy dust, toxic smoke). Set before adding the node to the tree. |
| `play()` | Start, or restart from the beginning. |
| `stop()` | Stop emitting and let what is on screen die out. |
| `finished` | Signal. One-shots emit it after `duration`; loops emit it after `stop()` has died out. |

Each instance gets its own copy of its materials, so fading or recolouring one does not touch the others.
For anything else (size, colours, speed of a single layer) open the scene: every layer is a plain
`GPUParticles3D` or `MeshInstance3D` with a `ShaderMaterial`, and every shader parameter has a comment.

## Which way effects point

- **Muzzle flashes, projectiles and beams** fire along the node's **-Z** axis, like a Godot camera or `look_at()`.
- **Projectiles** do not move on their own. Move the node each frame; the trail stays behind in world space. Call `stop()` on impact.
- **Beams** are 5 m long, from the origin to -Z. Scale the root on Z to change the length.
- **Impacts and bursts** are centred on the node's origin: put the node at the hit point. `bullet_hit` sprays along -Z, so point it away from the surface: `fx.look_at(hit_position + surface_normal)`.
- **Ground effects** (circles, pools, auras) lie on the XZ plane with the origin at floor height.

## Renderers

| Renderer | Status |
|---|---|
| Forward+ | Every effect rendered and checked. |
| Mobile | Every effect rendered and checked. |
| Compatibility (also web) | Every effect rendered and checked; the browser demo is a Compatibility build. |

Needs Godot 4.3 or newer. Tested in Godot 4.3 and 4.7.2. The effects are drawn additively and are made for a scene with **glow enabled** in the
`WorldEnvironment`; `demo/stage.gd` shows the settings used in the screenshots. Without glow they still work, just flatter.

Differences on Compatibility: large glow sprites are not faded where they meet the floor (Forward+ and Mobile
fade them using the depth texture, from Godot 4.4 on), bright colours come out a little warmer, and one-shots
start one frame later.

On Godot 4.3 the engine's glow is stronger on Forward+ than in later versions, so bright effects bloom more
with the same environment settings. Lower `glow_intensity` if they look blown out.

## Known limits

- No sound.
- The effects use `GPUParticles3D`. There are no `CPUParticles3D` fallbacks.
- No collision or damage logic; these are visuals only.
- Uniform scaling of the root node has not been tested on every effect. Check it in your scene, or change the layer sizes inside the scene.

## Effects (5)

`loop` runs until `stop()`. A number is a one-shot and its length in seconds. The colours are the extra
scenes in the category's `colors` folder, named `<scene>_<colour>.tscn`.

**Fire** (`effects/fire/`)

| Scene | Type | Colours |
|---|---|---|
| `campfire.tscn` | loop | - |

**Impact** (`effects/impact/`)

| Scene | Type | Colours |
|---|---|---|
| `hit_spark.tscn` | 0.9 s | - |

**Lightning** (`effects/lightning/`)

| Scene | Type | Colours |
|---|---|---|
| `lightning_strike.tscn` | 1.6 s | - |

**Loot** (`effects/loot/`)

| Scene | Type | Colours |
|---|---|---|
| `loot_beam_rare.tscn` | loop | - |

**Portal** (`effects/portal/`)

| Scene | Type | Colours |
|---|---|---|
| `arcane_portal.tscn` | loop | - |

## Licence

See `LICENSE.txt`. Short version: use the effects in any number of free or commercial games and apps, change them
as you like, no credit needed. Do not resell or redistribute the pack itself, changed or not, as an asset pack.
