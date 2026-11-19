# FALLEN TITANS

A 2.5D **anime / inked hybrid** fighting game (in the spirit of Guilty Gear Strive, Dragon Ball FighterZ and BlazBlue) built in **Godot 4 (GDScript)**. It has 15 fighters, 2 flagship arenas, cinematic ultimates, local 2-player and a CPU opponent.

Everything is procedural, so it runs straight away with no imported assets:
- **Characters** are sculpted in code by `scripts/character_builder.gd` + `scripts/character_designs.gd`: lofted muscle tubes, a deformed skull with jaw, swept hair spikes, layered capes and cloaks, armor plates and props, all vertex-colored and shaded with the anime cel shader.
- **Stages** are built in code too.
- You can drop your own `.glb` models in whenever you like (see below).

---

## Opening and running

1. Install **Godot 4.3 or newer**, standard (GDScript) build. Tested on 4.7.2.
2. In the Project Manager, click **Import** and select `FallenTitans/project.godot`.
   - If you open it with a newer Godot, accept the one-time project upgrade prompt.
3. Press **F5** (Run Project). The game boots into the main menu.

Notes:
- The project uses the **Forward+** renderer, which gives SSAO, SSR, volumetric fog and glow.
- On first import Godot compiles shaders for a few seconds. That's normal.

---

## Controls

| | Player 1 (keyboard) | Player 2 (keyboard) | Controller |
|---|---|---|---|
| Move / crouch | `A` `D` / `S` | `←` `→` / `↓` | D-pad / left stick |
| Jump | `W` | `↑` | `A` / ✕ or up |
| Light | `J` | `Num1` or `B` | `X` / □ |
| Heavy | `K` | `Num2` or `N` | `Y` / △ |
| Special | `L` | `Num3` or `M` | `B` / ○ |
| Block (hold) | `I` or `Left Shift` | `Num0` or `V` | `RB` / `RT` |
| Ultimate | `U` | `Num5` or `C` | `LB` |
| Pause | `Esc` / `P` | | `Start` |

Controller assignment:
- Controller 1 goes to P1 and controller 2 goes to P2.
- In **VS PLAYER** with only one controller plugged in, that controller goes to P2 so P1 can use the keyboard.

### Fighting system
- **Specials:**
  - `S` = special 1
  - `→ + S` = special 2
  - `↓ + S` = special 3
  - `← + S` = special 4 (Doctor Doom only)
  - Specials marked "air ok" also work while jumping.
- **Dial-A-Combo** with an 8-frame input buffer:
  - `L, L, H` and the shorter `L, H` and `H, H` strings end in a launcher.
  - Any normal can cancel into a special on hit or block.
  - Specials can cancel into the Ultimate.
- **Blocking:**
  - Hold Block. Crouch-block (`↓ + Block`) stops lows; stand-block stops overheads (jump attacks and dives).
  - Specials, projectiles and Ultimates do chip damage through block.
- **Throw:** press `L + H` up close. To tech a throw, press `L + H` as you're being grabbed.
- **Super Meter:** 3 bars, filled by hitting, getting hit and blocking. The **Ultimate** costs 3 bars.
- **FATAL Ultimate:**
  - Once per match, when you're **below 30% HP**, you can fire your Ultimate for free.
  - It deals +25% damage.
  - The HUD flashes **FATAL ULTIMATE READY!** when it's available.
- **Ultimates** play a cinematic: super-flash banner, comic-panel split-screen with live camera close-ups, and beats like lifts, rushes, beams, meteors, summons and post-FX.
- **Frame data:** every move has startup, active and recovery frames.
- **Hits and hitboxes:**
  - Hitboxes and hurtboxes are `Area3D` on dedicated collision layers.
  - Hits spawn anime impact effects (sharp starburst flash, slash arcs on blade/claw/kick moves, energy shockwave rings, streak sparks). Heavy hits add 3–8 frames of hit-stop, speed lines with radial blur, chromatic aberration, a brief camera push-in with dutch tilt, and an inverted "impact frame" on the biggest hits, ultimates and K.O.s.
  - There is no floating text: COUNTER, THROW TECH, REFLECT, ARMOR and FATAL appear as clean side callouts in the HUD.
  - Combos scale damage, juggles add gravity, and every hit adds to the combo counter.
- **Modes:** VS CPU (5 difficulty levels), VS PLAYER, TRAINING (health and meter refill, the dummy stands still), and CPU VS CPU.

---

## Roster

| Fighter | Archetype | Specials | Ultimate |
|---|---|---|---|
| Invincible | All-Rounder Rushdown | Sonic Boom Dash Punch, Viltrumite Uppercut, Aerial Dive Slam | Think, Mark! |
| Thragg | Juggernaut | Armor-Piercing Claw, Supersonic Blitz Tackle, Shockwave Stomp | Viltrumite Supremacy |
| The Maxx | Grappler | Outback Leaping Claw, Jungle Vine Grab, Berserker Lariat | The Outback Unleashed |
| Homelander | Zoner / Aerial | Sweeping Heat Vision, Sonic Clap, Eye-Beam Dive | I Can Do Whatever I Want |
| Billy Butcher | Dirty Brawler | Crowbar Swing, Sawed-Off Shotgun, Temp-V Heat Vision | Scorched Earth |
| Kira (+ Ryuk) | Puppet / Trap | Ryuk Shadow Claw, Apple Toss Trap, Shinigami Eyes Counter | Delete! Delete! Delete! |
| Doctor Doom | Armored Zoner | Plasma Beam, Molecular Shield, Crimson Bands, Foot Dive | Doom's Decree |
| Metro Man | Hyper-Speed | Afterimage Combo, Laser Vision Sweep, Sonic Boom Clap | Midlife Crisis Epiphany |
| Megamind | Gadget Zoner | Dehydration Gun (turns the foe into a cube!), Brainbot Swarm, De-Gun | PRESENTATION! |
| Spawn | Mix-up Demon | Hell-Chain Snare, Necroplasm Blast, Cape Teleport | Welcome to Hell |
| Naruto | Clone Rushdown | Shadow Clone Barrage, Rasengan Dash, Rasenshuriken | Kurama Link: Tailed Beast Bomb |
| Sasuke | Sword Speedster | Chidori Dash, Fireball Jutsu, Amenotejikara (swap) | Indra's Arrow |
| Itachi | Counter / Illusionist | Crow Clone Counter, Amaterasu (lingering flames), Magatama | Tsukuyomi |
| Madara | Boss-Tier Zoner | Majestic Destroyer Flame, Susanoo Ribcage Counter, Limbo Clone | Tengai Shinsei (two meteors) |
| Kakashi | Copy Ninja | Raikiri, Mud Wall + Water Dragon, Kamui Vortex | Kamui Shuriken |

Arenas:
- **The Valley of the End**: the Hashirama and Madara statues, a roaring waterfall with mist, and a rushing river under a storm sky.
- **Latveria Castle Throne Room**: gothic brickwork, volumetric stained-glass light shafts, torches and lightning through shattered colonnades.
- The Metro City Rooftop and Noir Alley stages are retired from rotation but still in `res://stages/`. Move their entries from `RETIRED_STAGES` back into `STAGES` in `scripts/autoload/game.gd` to re-enable them.

---

## Project layout

```
project.godot            Engine config (Forward+, 60 Hz physics, collision layer names)
scenes/                  main_menu, character_select, stage_select, battle (.tscn)
scripts/autoload/game.gd Global state: input map, roster loading, stages, settings, fonts
scripts/data/            CharacterData + MoveData resources (frame data, hitboxes, behaviors)
scripts/combat/          Fighter FSM, InputBuffer, AIController, Projectile/beam/summon
                         entities, HitInfo, UltimateDirector (cinematic beat player)
scripts/fighter/         CharacterRig (procedural rig + .glb loader), Poses library
scripts/fx/              ComicMat (material factory), FX (sparks, beams, meteors, giants…)
scripts/battle/          Battle (match loop), FightCamera, PostFX
scripts/character_builder.gd   Procedural hero mesh generator (tubes, skulls, hair, capes)
scripts/character_designs.gd   Per-character costume designs for all 15 fighters
shaders/                 anime_cel, anime_outline, impact_fx (fighters + hit FX),
                         comic_cel, comic_outline, comic_fx, comic_smoke,
                         comic_backdrop, water_flow, stone_brick, screen_post, ui_halftone
characters/<id>/         <id>.gd (stats + moves + ultimate beats) and <id>.tres
stages/                  StageBase + the four stage builders
ui/                      HUD, pause/move list/results, menus, portraits, previews
tools/                   check.sh / check_all.gd (compile every script),
                         smoke_test.gd (headless CPU-vs-CPU soak), render_battle.gd
```

### Shader architecture
- **`anime_cel.gdshader`** (fighters): each fighter is lit by its own art-directed key light, so it reads the same on every stage. It gives:
  - a crisp 2-tone light/shadow split with a saturated shadow tint and a darker core shadow;
  - a soft top-down costume gradient, a sharp specular highlight and an anime hair "angel ring";
  - bright two-color rim lights in the character's energy color (cyan/magenta, gold…);
  - a small tinted contribution from real stage lights, including cast shadows.
- **`anime_outline.gdshader`:** thin, sharp keyframe-style inverted-hull ink line for fighters.
- **`impact_fx.gdshader`:** procedural starburst, shockwave ring, slash arc and glow quads for hit effects.
- **`comic_cel.gdshader`** (stage props): a custom `light()` function that gives:
  - a hard 3-band toon ramp: lit, mid-tone and deep ink shadow;
  - screen-space **Ben-Day halftone dots** in the shadow transition;
  - a Fresnel inner ink line;
  - a toon specular blob and metallic sheen band;
  - hard rim highlights.
  - It also has procedural checker floors, Voronoi cracks and flickering lit windows, plus `light_gain`, `flash_amount` and emission.
- **`comic_outline.gdshader`:** an inverted-hull ink outline, set as `next_pass`. It's pushed out along view-space normals, and `outline_width` / `ink_color` scale with camera distance so line weight stays bold.
- **`screen_post.gdshader`:** chromatic aberration flashes, radial speed lines, monochrome ink "time stop", red/black Tsukuyomi inversion, tints, grain and vignette.
- **Lighting:** every stage sets up a `WorldEnvironment` with ACES Filmic, glow and SSAO, plus a warm-key / cool-fill / sharp-rim three-point light rig.

---

## Dropping in custom `.glb` character models

Each fighter looks for a model automatically:

1. Export your character as **`model.glb`** (or `model.gltf` / `model.tscn`) and put it in that fighter's folder, e.g. `res://characters/naruto/model.glb`. You can also point `model_path` at any file, from the Inspector on `characters/naruto/naruto.tres`.
2. Author it about **2 m tall**, feet at the origin, facing **+Z** (the default for Blender's glTF exporter). The loader rotates it 90° so it faces the fight direction. Tweak `model_scale` and `model_offset` in the `.tres` if needed.
3. Include an `AnimationPlayer`. The game plays clips through `anim_map` on the CharacterData. The defaults are `Idle`, `Walk`, `WalkBack`, `Jump`, `Crouch`, `Block`, `Hit`, `Knockdown`, `Light`, `Heavy`, `Special`, `Ultimate`, `Throw`, `Victory` and `KO`. Rename the keys' values to match your clip names. Missing clips are simply skipped.
4. Materials are converted to the comic cel shader automatically (albedo color and texture are kept, and ink outlines are added). Hit flashes keep working.

Gameplay is independent of the visuals. Hurtboxes, hitboxes and frame data come from the CharacterData, so a custom model never changes balance.

---

## Tuning and extending

- **Change a fighter's look:** edit their function in `scripts/character_designs.gd`. Builder helpers include `hair_spike`, `cape`, `headband`, `high_collar`, `robe_skirt`, `shoulder_pads_sharp`, `claws`, `chain_harness` and `eyes`.
- **Tune a fighter:**
  - Open `characters/<id>/<id>.tres` in the Inspector. Any value saved there overrides the script defaults: stats, colors, frame data, ultimate beats.
  - Or edit `<id>.gd` directly.
- **Add a fighter:**
  1. Copy a character folder and rename the id.
  2. Add the id to `ROSTER_IDS` in `scripts/autoload/game.gd`.
  - **Move behaviors** (`MoveData.Behavior`): STRIKE, DASH_STRIKE, LAUNCHER, DIVE, PROJECTILE, BEAM, SHOCKWAVE, COMMAND_GRAB, PULL, COUNTER, TELEPORT, SWAP, SUMMON, TRAP, HAZARD, WALL_PROJECTILE.
  - **Ultimate beat types** are documented at the top of `ultimate_director.gd`.
- **Add a stage:**
  1. Extend `StageBase`, build your stage in `build()`, and animate it in `update_stage()`.
  2. Register it in `Game.STAGES`.
  - Keep the fight floor's top at `y = 0`. Fighters move on X at `Z = 0`.
- **Verify after changes:**
  - Run `./tools/check.sh` to compile every script.
  - Run `godot --headless --path . --script res://tools/smoke_test.gd -- 900` to soak-test all 15 matchups with forced ultimates.

## Known limitations
- There is no audio yet. Hooks are easy to add in `Battle.apply_hit` and `UltimateDirector`.
- Characters are procedural stand-ins until you add models.
- The menus still use the earlier comic-book styling; the in-battle look and HUD use the anime style.
- Character names are used for a personal fan project. Bring your own models and assets.
