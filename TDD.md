---
uid: 4um2r409vhplswwy95ul8
title: Technical Design Document
modified: Thursday, December 10th 2026, 5:04 pm
created: Thursday, October 8th 2026, 2:31 pm
author:
  - "[Dean](https://deanlemans.github.io/)"
  - Mink
---

# Technical Design Document

> see also: [FDD](<./FDD.md>)

> [!NOTE] foreword
> this is for a 1 person programmer, maybe in the future more, but for now that is the constraint.
> this doc describes one way that works; it is not the only way. When deviating, update this doc

(codebase in a few lines:
easy to read, safe to rewrite, honest about what it does.)
## Content in Doc

- [Technical Stack](<#Technical Stack>)
	- [Addons](<#Addons>)
- [Project Layout](<#Project Layout>)
- [Adding New Stuff](<#Adding New Stuff>)
- [CORE Programming Rules](<#CORE Programming Rules>)
	- [FUNCTION NAMING](<#FUNCTION NAMING>)
	- [ANTIPATTERNS](<#ANTIPATTERNS>)
- [Rules for Documentation and Comments](<#Rules for Documentation and Comments>)
	- [API DOCS](<#API DOCS>)
	- [INLINE COMMENTS](<#INLINE COMMENTS>)
		- [HYGIENE](<#HYGIENE>)
	- [SYMBOLS](<#SYMBOLS>)
- [Game System Architecture](<#Game System Architecture>)
	- [Components (Extend Component, Wired by Body, Not Looked up Themselves)](<#Components (Extend Component, Wired by Body, Not Looked up Themselves)>)
	- [Component Wiring](<#Component Wiring>)
	- [Bodies and Spawner](<#Bodies and Spawner>)
	- [Player API](<#Player API>)
	- [Other](<#Other>)
	- [Game State and Level Management](<#Game State and Level Management>)
	- [Camera](<#Camera>)
	- [Multiplayer](<#Multiplayer>)
	- [Debug](<#Debug>)
	- [Tests and CI](<#Tests and CI>)
	- [Modding](<#Modding>)
- [Technical Specifications](<#Technical Specifications>)

## Technical Stack

Godot 4.8, GDScript. Godot compatibility renderer(openGL), if more advanced features we use that then, not sooner. CI builds w/ 4.8, see [Tests and CI](<#Tests and CI>).
### Addons (using plug.gd)
- [Dialogue Manager LATEST GIT](https://github.com/nathanhoad/godot_dialogue_manager/) - dialogue + choices : `DialogueManager` (autoload)
- [Antzs Debug Menu 1.3.0](https://github.com/antzGames/Antz-Debug-Menu/releases/tag/v1.3.0) - debug : `DebugMenu` (autoload)
- [Maaacks Game Template Addon 1.8.1](https://github.com/Maaack/Godot-Game-Template/releases/tag/v1.8.1) - level loading (`LevelManager`)
	- [Godot-UI-Sound-Controller 1.8.1](https://github.com/Maaack/Godot-UI-Sound-Controller/releases/tag/v1.8.1) : `ProjectUISoundController` (autoload)
	- [Godot-Scene-Loader 1.8.1](https://github.com/Maaack/Godot-Scene-Loader/releases/tag/v1.8.1) : `SceneLoader` (autoload)
	- [Godot-Music-Controller 1.8.1](https://github.com/Maaack/Godot-Music-Controller/releases/tag/v1.8.1) : `ProjectMusicController` (autoload)
- [phantom camera 0.11.0.4](https://github.com/ramokz/phantom-camera/releases/tag/v0.11.0.4) - camera : `PhantomCameraManager` (autoload)
- [sound manager LATEST GIT](https://github.com/nathanhoad/godot_sound_manager/) - sound : `SoundManager` (autoload)
- [LimboConsole 0.8.0](https://github.com/limbonaut/limbo_console/releases/tag/v0.8.0) - debug : `LimboConsole` (autoload), `DebugCommands` (autoload)
- [Log.gd 0.3.1](https://github.com/russmatney/log.gd) - logging : `Log` (static class, no autoload), `GameLog` (autoload)
	- Reload Current Scene 0.1.0 - tool, came w/ Log.gd (no autoload)
- [SpacetimeDB Client SDK LATEST GIT](https://github.com/flametime/Godot-SpacetimeDB-SDK/) - multiplayer : `SpacetimeDB` (autoload)
- [GDScript Formatter LATEST GIT](https://github.com/GDQuest/GDScript-formatter/) - tool (no autoload)
- [Godot State Charts 0.22.5](https://github.com/derkork/godot-statecharts/releases/tag/v0.22.5) - movement states (no autoload)
- [Script-IDE LATEST GIT](https://github.com/Maran23/script-ide/) - tool (no autoload)
- [Plugin Updater 0.5.1](https://github.com/Maaack/Godot-Plugin-Updater/releases/tag/v0.5.1) - tool (no autoload)
- [GUT 9.7.1](https://github.com/bitwes/Gut/releases/tag/v9.7.1) - unit tests (no autoload)
- [MarkdownLabel 1.4.0](https://github.com/daenvil/MarkdownLabel/releases/tag/v1.4.0) - text as markdown, `RichTextLabel` that turns md into bbcode (no autoload)
- [godot-sandbox 0.60](https://github.com/libriscv/godot-sandbox/releases/tag/v0.60) - sandboxed mods (`.sgd`/`.elf`), GDExtension, installed through gd-plug from release zip (no autoload)

only `ModBoot`, `GameLog`, `DebugCommands`, `UIScale` + `Net` autoloads are ours. `ModBoot` stays 1st ∵ mods must load before anything loads content.

> Server: [see Multiplayer.](<#multiplayer>)

- `GameState` is static class, not autoload -> `GameState.save()` can be called from anywhere, order doesnt matter.
- `LimboConsole` should stay above `GameLog` + `DebugCommands`, bc those add their commands in `_ready`.

## Project Layout

```mermaid
mindmap
  root((ROOT))
    mods/
      core/base/ mod.cfg, items/, quests/
    content/
      dialogue/
      journal/ group/id.md
      themes/
      feedback/
    scripts/
      autoload/
      save/
      components/
      data/
      entities/
      mods/
      ui/
      test/ unit, integration
    scenes/
      game/ levels, hud, player
      menus/ + windows/ template UI
    server/
    .githooks/ + .github/ lint + CI
    The Amazing Art and Sound Folder/
```

## Adding New Stuff

start here. most new stuff = file in `content/`, a mod or small scene, not new code.

- item / quest = `.tres` in `mods/core/base/items/` / `quests/`, id = `base:<file name>`, dialogue may leave `base:` out. renaming breaks saves. -> [Modding](<#Modding>)
- thing you can touch (pickup, door, sign) = `interactable_thing_prefab.tscn`, or `Node3D` scene with `InteractableThing` on root. reach = its `Area3D` child, none = sphere built in `_ready` (physics layer 5).
	- `persistent_id` = stays gone after reload, `requires_item` / `requires_flag` + `blocked_cue` = locked.
	- in level = own scene in `scenes/game/entities/`, level only places it. no script straight on level node, no children added under instance in level. -> [Modding](<#Modding>)
	- tells level/rule it finished = `finished_fact` (+ `finished_fact_value`), never a signal wired in level. -> [Other](<#Other>)
- mod changing values of other mod (base game balance, reskin) = `[patch <kind> <id>]` in its `mod.cfg`. own content = just edit own `.tres`. -> [Modding](<#Modding>)
- npc / dialogue = `InteractableThing` + `dialogue` + `dialogue_cue`. 1 `.dialogue` per character, objects in `world.dialogue`. only calls `PlayerApi`. -> [Other](<#Other>), [Player API](<#Player API>)
- remembering choice = no code: `$> set_fact("choice.<what>")` / `set_level_flag("<level>.<what>")`. key starts with who wrote it. -> [Game State and Level Management](<#Game State and Level Management>)
- something dialogue cant do = 1 narrow method on `PlayerApi`, no new global (rule 9).
- place that heals / eats sanity = `SanityArea`. -> [Game State and Level Management](<#Game State and Level Management>)
- explanation / journal text = `ExplanationZone` + `<persistent_id>.md` anywhere under `journal/` of mod. frontmatter `group:` (`pages` = real journal), `# title`, `---` = new page, `[title](id)` / `(mod:id)` = link, `> [!lore]` = true journal only, `{true|memory}` = memories lie at low sanity (`Journal`). renaming file/`persistent_id` breaks saves, moving/regrouping doesnt. -> [Other](<#Other>)
- area player walks into = extend `PlayerZone`, override `_on_player_entered` / `_on_player_exited`.
- world thing that reacts to player (follows, watches, comes to you) = extend `ThingBehavior`, child of thing.
- thing only some sanity stages see (fake enemy/item, false wall) = `Presence` child.
- enemy = joins group `enemies` ∴ threat feedback reacts.
- option = key in `GameSettings` + control in `game_options_menu.tscn`, key = option name in pascal case.
- player ability = component extending `Component` in body scene, wired by body, talks through signals. -> [Components](<#Components (Extend Component, Wired by Body, Not Looked up Themselves)>)
- HUD widget = small scene in `scenes/game/hud/` + script in `scripts/ui/`, finds player itself (`Component.find_local_player_component`), add to `hud.tscn`. -> [Other](<#Other>)
- level = scene in `scenes/game/levels/` + path in `SceneLister` `files` (`game.tscn`), also what console `level` lists.
- saved field -> "new saved field" in [Game State and Level Management](<#Game State and Level Management>).
- console command = `LimboConsole.register_command` in `DebugCommands._ready`, through `PlayerApi`. -> [Debug](<#Debug>)
- log channel -> "new channel" in [Debug](<#Debug>).
- test = script in `scripts/test/unit/` (no scene) / `integration/` (loads level), new from `GutTest` script template. touches save -> extends `SaveIsolatedTest`. -> [Tests and CI](<#Tests and CI>)
- movement regression test = no code: record replay in showcase (R). -> [Tests and CI](<#Tests and CI>)
- script = SPDX header on top, EUPL-1.2 compatable.

## CORE Programming Rules
GAME DEV CORE PROGRAMMING AND CODING PRINCIPLES

1. main design pattern (but not only one present): 
	- *godot flavored component-based architecture*
		- but its not perfect, consider this:
		- components add  complexity over simply making a class, and communication between components becomes more challenging.
		- making everything components is stupid, some things can just be classes or such.
	- over-application can be solved with the golden rule, everything in balance. even the rule itself. (*applies to all rules*)
2. if considering abstraction, also consider deletion or merging scripts into one.
	- First of all trying to keep it simple, but secondly when adding complexity how much benefit is coming from that complexity?
	- is this abstraction earning its keep?
3. Fail loudly.
	- A bad item ID should call `Log.error` (prints file + line, then calls `push_error`). warnings use `Log.warn`.
	- Never continue silently.
	- check early: at load/setup, not when player gets there. code checks own assumptions (`_require_dependencies`, `SanityComponent` thresholds order, state chart events, dialogue ids + cues, item + quest `.tres`, journal `.md`, ETC) ∴ broken scene/content errors on first run.
4. Clear, descriptive names over shortened or abbreviated names.
	- [mostly relevant for functions, but not only.](<#function naming>)
5. Signals up, methods down.
6. Event driven.
	- react to signals, dont poll every frame when signal exists.
7. small, composable scenes, not a framework layered on top.
8. Separate machine-independent and machine-dependent code.
	- Thats what makes the code hackable, not cleverness.
	- `PlatformerMovementBase`, with its abstract 2D and 3D functions, is example.
9. Use narrow interfaces where change is expected.
	- `PlayerApi` (`add_item`, `has_item`, `set_level_flag`, `set_fact`, etc.) hides components, so you can rewrite them without touching dialogue files.
10. Make code easy to grep.
	- Use one class per file, name file after class, and use stable IDs (item ID is the file name).
	- Names shared between code and scenes/addons are `StringName` constants (`Animations`, `StateEvents`), never typed-out strings in code
11. Write the minimum, Less code is a feature.
	- Add a narrow interface only where you already expect change.
12. if not necessary, make sure not to handroll our own logic, use godots inbuilt logic and functions and methods instead.
13. AUDIT, REVIEW, REPEAT:
	- make sure old code is up to date with current codebase/code conventions, design patterns could have changed, things evolve and change.
	- make sure stuff doesnt get left behind
14. Static typing everywhere.
	- every var, parameter + return has a type. types are docs that cant go stale.
	- `project.godot` only warns (`untyped_declaration`, `inferred_declaration`, `unsafe_*`) ∵ Maaack template scripts are untyped. `addons/`, `ARCHIVE SCRIPTS`, `godot_state_charts_examples` + `spacetime_bindings` excluded.
	- our code (SPDX header) = `test_code_conventions` fails on every untyped var, parameter, return, `for` + `:=`. -> [Tests and CI](<#Tests and CI>)
15. Shared resources are read-only.
	- `.tres` + scene sub-resources are 1 object for every instance using them. change at runtime = changes all ∴ `duplicate()` first (see [INLINE COMMENTS](<#INLINE COMMENTS>) example).
16. GENERAL, keep code like:
	1. suckless; Simpel, Clarity, frugality and small enough for one person to read and rewrite. (can't maintain if can't understand)
	2. netbsd; easy to inspect, modify, and extend.
	3. openbsd; simple, clear, and consistent.

### FUNCTION NAMING
- Descriptive names. Longer is good when clearer.
	- `add()` -> `add_inventory_item()`
- Full words.
	- `_read_move()` -> `_get_movement_input()`
- Name the actual behavior.
	- `_find_closest()` -> `_find_nearest_interactable()`
- Add system/target/result when it clarifies.
	- `get_ratio()` -> `get_current_sanity_ratio()`
- Readable at call site.
	- `run(by)` -> `execute_interaction_for_actor(actor)`
- Related names consistent.
	- `pause()` -> `pause_sanity_drain()`, `unpause()` -> `resume_sanity_drain()`
- Context from class alone isnt always enough.
	- `set_value()` -> `set_current_sanity_value()`
- No filler words.
	- `get_frame()` stays `get_frame()` when it returns `InputFrame`.
- Rename declarations, overrides, call sites together.
- Preserve Godot-defined method names.
- `_` prefix = private, only own class calls it.
- signals = what happened, past tense.
	- `jumped`, `depleted`, `add_failed`
- bool state reads as yes/no question.
	- `_is_busy`, `can_jump`, `_has_been_entered`

### ANTIPATTERNS
dont -> do instead. if catch yourself doing left, FUCKING STOP.

- component finds own dependencies (`get_node("../Movement")`) -> body wires it. ([Component Wiring](<#Component Wiring>))
- movement reads `Input` directly -> `input_component.get_frame()`. else replays + tests cant drive it.
- `if not item: return` -> `Log.error` + return. silent = bug you find 3 weeks later. (rule 3)
- typed-out names (`play("jump")`, `send_event("land")`) -> `Animations.JUMP`, `StateEvents.LAND`. (rule 10)
- dialogue touching `api.inventory` / components -> method on `PlayerApi`. (rule 9)
- new autoload for 1 feature -> method on `PlayerApi` or static class. (rule 9)
- checking value every frame when signal exists -> connect to signal. (rule 6)
- changing `.tres` / `profile` at runtime -> `duplicate()` first. (rule 15)
- tuning numbers in code -> `MovementProfile` / `@export`.
- `-1` / magic value meaning "not set" -> bool (`has_sanity`).
- renaming item `.tres`, fact key or `persistent_id` -> dont, else bump `SAVE_VERSION` + migrate. ([Game State and Level Management](<#Game State and Level Management>))
- base class / manager / abstraction "for later" -> write it when 2nd user exists. (rule 2, 11)

## Rules for Documentation and Comments
GAME DEV DOCUMENTATION AND COMMENT PRINCIPLES

- Self-documenting code first: names (rule 4), types (rule 14) + constants (rule 10) say what. comments only say what those cant.
- Comment the surprising, not the obvious with inline comments.
- be direct and concise, skip the word "the" and "a" and apostrophes even if its less pretty (keeps things more direct)
	- use symbols over words, even if less readable, see [SYMBOLS](<#SYMBOLS>)
- Explain why, not what.
- Code shows what it does. Comments show reasoning, decisions, xor constraints.
- Code documents implementation; comments document intent.
	- If intent changes, update comment.
- Dont duplicate code in comments.
	- If a comment just restates code, delete it.
- Use two comment types, two jobs.
	- Double-hash doc comments for public API docs (shown in editor and shown in class reference).
	- Single-hash comments for inline implementation notes

### API DOCS
Use double-hash doc comments for public functions, signals, `@export` variables, `class_name`, and modules. Doc comment must sit above the member it documents.

- `#` = why. `##` = public API contract (shows in editor). Dont mix.
- Document the contract: what it does, parameters, return values, and side effects.
- Link related symbols with `[member health]`, `[method take_damage]`, `[signal died]`. (become clickable in editor.)
- Add short usage example for non-trivial functions.

Example:
```gdscript
## Emitted when facing changes.
signal flipped(new_facing_x: float)

## Replaces save w/ file at [param path]. Returns false + changes ∅ when file ≠ save.
static func import_save(path: String) -> bool:
```

### INLINE COMMENTS
Use single-hash comments inside function bodies.

- Good: engine workarounds, ordering requirements, magic numbers, and warnings like "changing this breaks saves".
- Write for future fixer and extender.
	- Explain invariants, pitfalls, and non-obvious choices.
- Keep them short.
	- Long explanations belong in API docs or this doc.

Example:
```gdscript
# own copy: height changes at runtime + scene shape resource is shared by every instance
_capsule = _capsule.duplicate()
```

#### HYGIENE
- Fix code, not comments.
	- Dont use comments to patch bad names or messy GDScript. Rewrite it.
- Update outdated doc comments.
	- Editor hover and class reference will show stale docs. An incorrect comment is worse than no comment.
- Be consistent.
	- inline `#`: lowercase, no period at end, above code.
	- doc `##`: capital letter, end with period.
	- class names + identifiers keep their case (`DirAccess`, `JSON`, `_ready`).

### SYMBOLS
Used in both `#` and `##`. Not inside `[code]`, `[codeblock]` or quoted strings.

| symbol | word | example |
| --- | --- | --- |
| `+` | and | `refills jumps + dashes` |
| `/` | or, per | `respawn/level change`, `one step /version` |
| `∴` | so, therefore | `leave cleanly ∴ server drops our row at once` |
| `>` | then | `spawn remote if missing > apply` |
| `∵` | because | `read here ∵ addon reparents camera` |
| `≠` | is not (between two things) | `when file ≠ save` |
| `≈` | about | `≈10 for default jump` |
| `⚠` | warning | `## ⚠ Renaming key breaks saves.` |
| `∅` | nothing, empty, none | `Warns + saves ∅ w/o game state.` |
| `w/` `w/o` | with, without | `w/o game state` |
| `>=` `<=` | at least, at most | `length <= 1` |


## Game System Architecture
(architecture inspired by <https://gameprogrammingpatterns.com> and others i need to link)
### Components (Extend Component, Wired by Body, Not Looked up Themselves)

```mermaid
graph TB
    subgraph Body["PlayerBody"]
        IC["InputComponent<br/>PlayerInputComponent"]
        MC["Movement3DComponent"]
        AC["AnimationComponent"]
        IAC["InteractionComponent"]
        INV["InventoryComponent"]
        SC["SanityComponent"]
        SVC["SanityVisualsComponent"]
        NSC["NetSyncComponent"]
    end

    subgraph Bases["Bases + Data"]
        PMB["PlatformerMovementBase<br/>does actual movement"]
        MPROF["MovementProfile<br/>(tweak movement here)"]
        IF["InputFrame<br/>(1 frame of input)"]
    end

    IC -->|"builds each frame"| IF
    IF -->|"read once per physics frame"| MC
    IF -->|interact pressed?| IAC
    MC -.->|extends| PMB
    MPROF -->|speeds, jump height, ETC| MC
    MC -->|"jumped / landed / dashed /<br/>ground_motion_changed / flipped"| AC
    IAC -->|"interact_started / interact_ended<br/>(ignore input)"| MC
    IAC -->|"interact_started / interact_ended<br/>(pause drain)"| SC
    INV -->|"using item restores sanity,<br/>add_sanity()"| SC
    SC -->|zone_changed| SVC
    NSC -.->|"sends position + facing + animation<br/>(see Multiplayer)"| NET["Net"]

    click IC href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/components/input_component.gd" _blank
    click MC href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/components/movement_3d_component.gd" _blank
    click AC href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/components/animation_component.gd" _blank
    click IAC href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/components/interaction_component.gd" _blank
    click INV href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/components/inventory_component.gd" _blank
    click SC href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/components/sanity_component.gd" _blank
    click SVC href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/components/sanity_visuals_component.gd" _blank
    click PMB href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/components/platformer_movement_base.gd" _blank
    click MPROF href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/data/movement_profile.gd" _blank
    click IF href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/data/input_frame.gd" _blank
```

context; (what player actually does, see [FDD](<./FDD.md>))

- Input: read once per physics frame into an `InputFrame`, and `InputComponent.get_frame()` hands everyone that same frame. 
	- `PlayerInputComponent` remembers presses + releases from input events, held buttons are polled.
	- `InputComponent` on its own plays its `frames` array back, 1 /physics frame. `PlayerInputComponent` does same when `frames` is set -> replays + tests drive real player. -> [Tests and CI](<#Tests and CI>)
- Movement: state chart decides which state is active (Grounded: Ground/Crouch, Airborne: Air/WallSlide, Dash). `PlatformerMovementBase` does physics for that state + sends `StateEvents` back to chart.
	- math that only needs parameters (jump, gravity, acceleration, wall jump) = static funcs in `#region Pure math` ∴ tests call it w/o body/scene.
- Facing: `PlatformerMovementBase` keeps `facing` (-1/1) + emits `flipped` when input x turns around. no input x = keeps old facing. start = `default_facing_right`.
- 3D player uses `AnimatedSprite3D` (2D art on 3D plane).
- Animation: names are constants in `Animations`, and its all driven by movement signals.
- Interaction: `InteractionComponent` runs the closest `InteractableThing` player is standing in zone of. 
	- if that thing locks player it emits `interact_started` / `interact_ended`, -> movement ignores input + sanity stops draining while its busy.
- Sanity: `SanityComponent` keeps value + zone. (code `zone` = sanity stage in GDD/FDD, not world zone) 
	- `SanityVisualsComponent` listens to `zone_changed`, so the meter itself knows nothing about visuals.
	- per zone it greys, darkens + warps the screen (shader) and shakes the 3D camera. shake goes through `Camera3D.h_offset` / `v_offset`, bc phantom camera owns the transform. at full sanity it stops processing, zone change wakes it.
		- fov narrows through `PhantomCamera3D.set_fov` of active pcam ∴ addon blends it on camera switch. every pcam needs `Camera3DResource`.
		- screen rects = nodes in `ScreenEffects` (`CanvasLayer` 0) of player scene, exports on component, not built in code.
		- all of it scaled by Sanity Effects option (`GameSettings`).
	- `SanityAudio` (in level): low pass on Master + pitch shift on Music /zone, whispers at random spots. effects sit off in `default_bus_layout.tres`, only toggled.
- Threat: `ThreatFeedbackComponent` plays `ThreatFeedbackProfile` (`.tres` in `content/feedback/`, swap /level like `MovementProfile`): heartbeat + vignette w/ nearness of closest node in group `enemies`, hit sound + flash + sanity meter jolt on `SanityComponent.damaged`. camera goes through `SanityVisualsComponent` extra shake/fov ∴ camera has 1 writer.

### Component Wiring

Two hooks run in order:

1. `_on_ready` runs inside `Node._ready`. Dependencies already set, but sibling `_ready`s may not be.
2. `_on_setup` runs deferred (idle time after all `_ready`s). Check dependencies here with `_require_dependencies({ "label": value })`, which collects every null into 1 error + returns true/false so component can bail out.

```mermaid
sequenceDiagram
    participant Engine
    participant Body as PlayerBody
    participant Comp as Component

    Engine->>Body: _enter_tree
    Body->>Comp: find + wire (set fields)
    Engine->>Comp: _ready -> _on_ready()
    Note over Comp: dependencies set,<br/>siblings maybe not ready
    Engine-->>Comp: all ready -> _on_setup()
    Comp->>Comp: _require_dependencies({ "label": value })
    alt something missing
        Comp->>Comp: 1 error naming all, stop
    else all there
        Comp->>Comp: carry on
    end
```

`PlayerBody` is the only place dependencies are assigned. It runs in `_enter_tree`, `PlayerBody.wire_player_components` finds every component + sprite in 1 tree walk + assigns typed fields before hooks run. 
If component is missing body just skips it. Dependency injection, not a service locator. 
Missing wiring is reported once, in `_on_setup`, by every component that depends on it.

Hooks dont call their parent on their own. if component extends `Component` directly it needs no `super()`, but if it extends another component (like `Movement3DComponent`) it must call it.

Components communicate through signals (`jumped`, `landed`, `dashed`, `flipped`, etc.). 

### Bodies and Spawner

- `PlayerBody` is god and wires all components.
- `PlayerSpawner` (`Marker3D`) spawns player as its own child in `_enter_tree` + tells its `camera` to follow that player.
	- player scene instanced under spawner w/ Load As Placeholder = editor preview + level edits on player root, resolved by `PlaceholderResolver`. ∅ child = spawns `player_scene`. -> [Modding](<#Modding>)

### Player API

```mermaid
graph LR
    D["Dialogue files"]
    I["InteractableThing"]
    DBG["DebugCommands"]
    S["SanityArea"]

    PA["PlayerApi<br/>items / sanity / level flags /<br/>facts / opinions / quests /<br/>favors + debts"]
    PB["PlayerBody"]
    C["InventoryComponent<br/>SanityComponent"]

    D -->|gets as extra game state| PA
    I -->|gets as actor| PA
    DBG -->|"finds it, find_local_player_api()"| PA
    S -->|"takes from body.api"| PA
    PB -.->|makes in _enter_tree<br/>+ keeps as api| PA
    PA -.->|hides| C

    click I href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/entities/interactable_thing.gd" _blank
    click DBG href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/autoload/debug_commands.gd" _blank
    click S href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/entities/sanity_area.gd" _blank
    click PA href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/entities/player_api.gd" _blank
    click PB href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/entities/player_body.gd" _blank
```

Not autoload. Body creates it in `_enter_tree`, keeps as `api` + joins group `player`. thats how `PlayerApi.find_local_player_api(tree)` finds. `api.body` = that body, world things take player position from it.

`InteractionComponent` gives to `InteractableThing` as actor, and that one gives to dialogue as extra game state (never as global). 
Dialogue files and `InteractableThing` should only call its methods, that way components can be rewritten without touching dialogue files. 
other code (`DebugCommands`, `SanityArea`, HUD) is allowed to read `api.inventory` + `api.sanity` directly.

Quest stage, NPC opinion, favors and debts are "just": `quest.<full quest id>` (`quest.base:feed_tree`, `QuestData.get_stage_fact_key`) + `opinion.<npc>` + `favor.<npc>` (they owe you) + `debt.<npc>` (you owe them). prefixes = `SaveKeys` constants (`QUEST_FACT_PREFIX`, ETC), `.dialogue` files still type keys out.

### Other

- Dialogue: talk to NPCs with Dialogue Manager. 1 file per character + 1 `world.dialogue` for objects, all in `content/dialogue/`.
	- mutations use `$>` (`do` + `set` are deprecated in 4.x).
	- design notes = `##` doc comments above line or option they are about. Dialogue Manager keeps them on the compiled line, shown only by `explain`.
	- `scenes/balloon.tscn` (script `scripts/ui/dialogue_balloon.gd`) = example balloon + 2 tags, right after character name. text itself stays same. use them rarely.
		- `[#sanity_glitch]`: text trembles + flickers.
		- `[#jumpscare]`: `jumpscare_texture` (+ optional sound) slams over screen for a moment.
- Items and Quests: `ItemData` + `QuestData` resources, found by id through `ModLoader`. quest progress = fact, see [Player API](<#Player API>).
- HUD: `scenes/game/hud/hud.tscn`, made of small widget scenes (`SanityMeter`, `InventoryList`, `ControlsLabel`, `PickupToast`, `InteractPrompt`, `ExplanationPanel`, `DebugStateLabel`, `ExplainFeed`). each finds the player itself (`Component.find_local_player_component`) + listens to its signals, so a level can use only some of them.
	- `ControlsLabel` reads keys from the input map -> remapped keys show (after level reload).
	- `DebugStateLabel` shows every fact, hidden in `hud.tscn` (Editable Children to show), rewritten on `fact_changed` + sanity/inventory `changed`, only while shown.
- World things: `ThingBehavior` = base for node that drives its parent from player state (`OpinionBehavior`, `WatchPlayer`, `DebtCollector`). not `Component` ∵ not on player body, finds player itself like HUD widgets.
- Things tell level + rules through facts, not wired signals: `InteractableThing.finished_fact` is set when interaction ended, listeners react on `fact_changed`. ∴ thing can be placeholder/swapped by mod. -> [Modding](<#Modding>)
	- `level.gd`: `win_fact` = won, `end_facts` = fact > fact that blocks it, set = end credits.
	- `ShrinkingSanctuary`: shrinks when `task_quest_id` stage goes up, regrows on `regrow_fact`.
	- `SanityZeroRule`: rule = fact `sanity_zero.rule` (`SaveKeys.SANITY_ZERO_RULE_FACT`), stones set it.
	- ⚠ facts need game state ∴ scene run straight from editor: those things dont react.
- Explanations + journal:
	- `ExplanationZone` (`PlayerZone`) = text from `<persistent_id>.md` under `journal/` of `journal_mod` (base by default). walk in > `ExplanationPanel` popup, zone decides if it opens by itself (first `auto_open_limit` walk ins, count saved), panel only shows. first read writes fact `journal.<mod>:<id>` = read, any value counts (old saves hold text). dialogue + `InteractableThing.journal_entry` write entries too (`PlayerApi.add_journal_entry`).
	- zone = `@tool` ∴ its `text` in inspector reads + writes `.md`, never saved in `.tscn`. setter skips empty/same text ∵ editor sets it on script reload too.
	- `game_menu_controller.gd` in `game.tscn` opens both menus: Esc = pause menu (settings), Tab = `PlayerBook`, J = its memories on last zone walked into. ∅ in level run alone (F6).
	- `PlayerBook` = Memories + Journal (`JournalBook`) + Mirror (`MirrorPage`). goes to newest memory on `journal.` fact. closes itself in `_input` ∵ GUI uses Tab to move focus.
	- dialogue opens mirror w/ `PlayerApi.look_in_mirror` (`GameState.events.mirror_requested`), book waits until dialogue ended.
	- `HintZone.waits_for_fact` = key hint shows after dialogue that set fact, not on walk in.
	- Journal tab = real journal, hidden until `real_journal.found` (`real_journal.tscn` under hedge). only `pages` group (torn pages of last human), always true text. Memories = rest.
	- popup + journal text = `MarkdownLabel`, set `markdown_text`. `assume_https_links` off ∴ `[title](id)` comes in as `unhandled_link_clicked`. pages split on `---` before label ∴ md horizontal rule cant be used.
	- `.md` = not a resource ∴ exported through `include_filter` `mods/*/journal/*` in `export_presets.cfg`.
- UI: 1 `mods/core/base/themes/game_theme.tres` w/ variation /area (`Dialogue*`, `Hud*`), `dev_theme.tres` (plain font) for console + debug UI. `UIScale` autoload: UI scale (auto from window size or slider, capped so 1280x720 fits) on `content_scale_factor` + text size /area (same prefixes, rest = menu) multiplies font sizes of project theme (not node overrides). base size 1920x1080, `canvas_items` + expand.

### Game State + Level Management

```mermaid
graph LR
    GS["user://save.json"]
    GSR["GameState<br/>(static class, not autoload)<br/>facts, inventory, sanity,<br/>level paths"]
    LSR["LevelState<br/>flags of 1 level"]
    LM["our LevelManager"]
    USERS["everything else<br/>(PlayerApi, InteractableThing,<br/>SanityArea, components)"]

    GSR -->|"loads + saves"| GS
    GSR -->|"1 per level,<br/>by scene uid"| LSR
    LM -->|"writes current level<br/>+ checkpoint"| GSR
    USERS -->|"only through GameState<br/>static functions"| GSR

    click GSR href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/save/game_state.gd" _blank
    click LSR href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/save/level_state.gd" _blank
    click LM href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/save/level_and_state_manager.gd" _blank
```

- everything reads + writes through static functions in `GameState`, setting something = saved immediately.
	- except sanity; changes every physics frame -> only copied into `GameState` (`mirror_sanity`) + file gets written when `SanityComponent` leaves tree. `has_sanity` false until first copy, then `get_saved_sanity` returns its default.
	- getters dont hand out live data: `get_all_facts` = copy, `get_level_state` only reads + null for level never reached.
	- `get_or_create_level_state` creates + saves, that counts level as reached (`level.gd` calls it). returned `LevelState` is live: change field > `GameState.save()`.
- when running scene straight from editor theres no game state -> default values + nothing saved.
- facts are global and their keys start with what wrote them: `choice.`, `opinion.`, `quest.`, `favor.`, `debt.`, `uses.` (one-off rewards + npc trades in repeatable talk, `can_use`/`try_use` in PlayerApi), `journal.`, `explanation.`. level flags are per level: `thing.<persistent_id>`, `sanctuary.<persistent_id>`. every key code writes is in `SaveKeys`.
	- fact value = bool, int, float or String. anything else errors + isnt saved.
	- every fact write sends `GameState.events.fact_changed` (`GameStateEvents`, ∵ static class cant have signals) ∴ things reread on it, never poll.
	- facts + inventory keep insertion order in save (journal read order, newest item for fail forward).
	- things w/ `persistent_id` use `get_placed_level_flag` / `set_placed_level_flag` (level found from node).
- save = JSON in `user://save.json`, written by `GameState.save()`.  (.tres could run foreign code)
	- written to `save.json.tmp` first, then moved over the real file -> crash mid write keeps old save.
	- file that = not valid JSON get renamed to `save.json.broken` + game starts fresh.
	- JSON has 1 number type -> whole numbers in facts are turned back into int on load.
	- only `to_dictionary`, `from_dictionary`, `save` + `_read_save_file` know format.
- options menu, Game tab: Export copies save to file you pick, Import replaces save with picked file (`GameState.export_save` / `import_save`). import keeps old save as `save.json.backup`, migrates older versions + reloads the scene.
- new saved field: default in `GameState` + line in `to_dictionary` + `from_dictionary`.
- if changing what saved data is (renamed fact key, reordered quest stages), bump `SAVE_VERSION` + add step in `_migrate_save_to_current_version`. steps change plain data from the file, before it becomes `GameState`.
	- + old save as fixture in `scripts/test/fixtures/` (`save_v1.json` ETC) + test that it migrates. -> [Tests and CI](<#Tests and CI>)
- items + quests are saved by full id (`base:bread`) -> renaming `.tres` or mod id breaks every save that has that. v3 added `base:` to older saves.
- `InteractableThing`: optional `persistent_id` keeps `free_after` pickups gone after reload.
- `SanityArea` changes sanity drain while player inside. default = sanctuary: pauses drain + gives entry bonus. with optional `persistent_id` entry; bonus stays used after reload.
	- `pauses_drain` off + `extra_drain_per_second` = thing that eats sanity when you stand close.
	- flag key is still `sanctuary.<persistent_id>`, renaming it breaks saves.

### Camera

```mermaid
graph LR
    PS["PlayerSpawner"]
    PC3["PhantomCamera3D<br/>third-person follow"]
    CML["CameraMouseLean<br/>(child of PhantomCamera3D)"]

    PS -->|"follow this player"| PC3
    CML -->|"leans toward mouse"| PC3

    click PS href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/entities/player_spawner.gd" _blank
    click CML href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/entities/camera_mouse_lean.gd" _blank
```

> how camera should feel for player: see Camera [FDD](<./FDD.md>).

- `CameraMouseLean` must be child of `PhantomCamera3D` in third-person follow mode, if not errors + does nothing.
- damping + spring arm length tweaked per level on `PhantomCamera3D`, not in code.
- lean tweaked in `CameraMouseLean` export.

### Multiplayer

```mermaid
graph LR
    PB["PlayerBody<br/>NetSyncComponent"]
    NET["Net autoload"]
    STDB[("SpacetimeDB<br/>server/ (Rust module)")]
    RP["RemotePlayer"]

    PB -->|position + facing + animation| NET
    NET <-->|sends ours + gets others| STDB
    NET -->|spawns 1 per player| RP

    click PB href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/entities/player_body.gd" _blank
    click NET href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/autoload/net.gd" _blank
    click RP href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/entities/remote_player.gd" _blank
```

- only `Net` touches `SpacetimeDB.Faerie`. `FaerieNetPlayer` rows are also read by `RemotePlayer`.
- `Net` sends loaded mods (`ModLoader.get_mod_list_key`, `id@version` list) to `net_mod_list` on connect, warns (∅ kick) when other player runs other mods.
- Offline still works if connection fails (why tf would it not? idiots bad desin probbly, or in case of corpos; Greed)

### Debug

```mermaid
graph LR
    DC["DebugCommands<br/>(autoload)"]
    LC["LimboConsole<br/>(autoload)"]
    PA["PlayerApi"]
    DLG[".dialogue files"]
    GL["GameLog<br/>(autoload)"]
    LOG["Log<br/>(Log.gd addon)"]
    SYS["movement / sanity / inventory /<br/>InteractableThing / PlayerApi"]

    DC -->|"give / use / sanity / explain<br/>drain / fact / level / timescale / savefile"| LC
    GL -->|"log"| LC
    SYS -->|"GameLog.write"| GL
    GL -->|"formats lines"| LOG
    GL -->|"listens for cues + lines"| DLG
    DC -->|"commands go through"| PA
    DC -->|"checks ids + option conditions"| DLG
    DC -->|"checks type, use cue, quest stages"| TRES["item + quest .tres"]

    click DC href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/autoload/debug_commands.gd" _blank
```

- every time you run from the editor, `DebugCommands` runs `ContentChecks` (static class): all `.dialogue` files give error for item + quest ids that dont exist (rule 3). it only sees ids that are typed. `test_content` runs same checks in CI.
	- journal `.md`: `group` in frontmatter, `# title` after it, file name unique /mod, every `[title](id)` link + `add_journal_entry("id")` in `.dialogue` has file.
	- `InteractableThing` checks on load that its `dialogue_cue` + `blocked_cue` exist in its `.dialogue`.
	- same check gives error for option conditions that dont end in ` /]`: with plain `]` the condition is shown as option text + never checked.
	- facts have no list ∴ only shape is checked: key = `<who>.<what>`, lowercase.
	- tags (`[#sanity_glitch]`) must be in `DialogueBalloon.TAGS`
	- checks every item + quest of loaded mods: right type, item `use_dialogue_cue` exists, quest has title + >= 1 stage.
- other load checks: duplicate/not `a-z0-9_` `persistent_id` in level (`InteractableThing`, `SanityArea`, `ExplanationZone`), `SanityArea` w/o shape/player layer 2, player sprite missing an `Animations` name. `requires_flag` nothing sets is caught by `test_levels_load`.
- `GameLog.write(&"channel", ...)` logs what player does: one line at place where happens. channels: `movement`, `sanity`, `inventory`, `interact`, `dialogue`, `ledger`, `audio`, `mods`. value in `GameLog.channels`. `GameLogSettings` on `game.tscn` root overrides those in inspector when game starts from menu. console `log <channel>` flips one until you quit, `log` lists them.
	- lines go to godot output, the console + godot log file (`user://logs/godot.log`).
	- log changes, not frames: sanity drain + held direction are not logged every tick.
	- new channel = new key in `GameLog.channels`, unknown channel is an error.
	- `dialogue` channel needs no calls: `GameLog` listens to `DialogueManager` signals for cues + lines, `DialogueBalloon` writes picked option.
	- errors + warnings dont go through `GameLog`, they use `Log.error` / `Log.warn` (rule 3).
	- Log.gd log level above INFO (WARN, ERROR) mutes channels too, not only `Log.debug` / `Log.info`.
	- console `log` is ours, LimboConsole own `log` command is unregistered.
	- Log.gd timestamps only in release export (`log_gd` in project settings) ∴ log files from players are dated.
	- `Log.pr(thing)` prints `thing.to_pretty()` when it has one -> `GameState` + `InputFrame` print as dictionary, not object id.
- console `explain` turns on `ExplainFeed` (HUD). it shows every `sanity`, `inventory` + `ledger` line from `GameLog.wrote`, `##` notes of current line, + condition of every locked option. -> `.dialogue` files never say what a line did, game already knows.
	- `GameLog.wrote` fires for channels that are off too, only formats when something listens.
- cheats: `drain` stops sanity drain of current player, `fact <key> <value>` sets a fact, `level <number>` loads level (no number = list), `timescale <value>` for slow motion, `savefile` shows the save in the file manager, `freelook` = mouse turns camera around.
- visible collision shapes colored by purpose: explanation zone, sanctuary ≠ drain area, rest project color.
- state charts:
	- F3 (`DebugMenu`) triggers state chart debugger for local player, active states + event history. 
	- player charts have `track_in_editor` on -> run from editor, Debugger panel > State Charts tab shows live chart.

### Tests + CI

```mermaid
graph LR
    MR["MovementRecorder<br/>(R key)"]
    RP["scripts/test/replays/<br/>InputReplay .json"]
    U["unit/<br/>save, movement math, PlayerApi,<br/>components, content, conventions"]
    I["integration/<br/>replays + every level loads"]
    GUT["GUT"]
    CI["CI runs when push"]
    EXP["exports<br/>win / linux / mac / web"]
    LINT["lint<br/>.githooks/pre-commit"]

    MR -->|"writes"| RP
    RP -->|"plays every one"| I
    U --> GUT
    I --> GUT
    CI -->|"runs first"| GUT
    GUT -->|"all pass"| EXP
    CI -->|"next to it, never blocks"| LINT

    click MR href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/entities/movement_recorder.gd" _blank
    click RP href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/data/input_replay.gd" _blank
    click I href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/test/integration/test_movement_replay.gd" _blank
```

- bug fix starts w/ test/replay that fails on that bug, then fix. new logic (save, `PlayerApi`, components) gets its test first. feel (movement tuning) is tuned first + guarded by replay after.
- GUT, tests live in `scripts/test/`. dirs + settings in `.gutconfig.json`. GUT fails test on any `push_error` ∴ every `Log.error` that fires during test fails it, expected = `assert_push_error`.
	- `unit/` = no scene:
		- save round trip + migration, fixture /old `SAVE_VERSION`.
		- static movement math (`#region Pure math`, uses `MovementProfile` defaults ∴ tuning player profile changes ∅ there).
		- behaviour of `PlayerApi`, inventory, sanity, `InteractableThing`, `SanityArea`, `InputReplay` round trip. nodes made in code.
		- `test_mod_loader` (fixture mods in `scripts/test/fixtures/mods/`), `test_placeholder_resolver` (fixture scenes).
		- `test_fail_loudly` = rule 3 error paths. `test_content` = `DebugCommands` content checks.
		- `test_code_conventions` = rules grep can check on our scripts (SPDX header, Maaack templates have ∅ ∴ skipped): SPDX, 1 class /file named after it, components wired by body + extend `Component`, only `PlayerInputComponent` reads `Input`, no typed-out names, `##` on public members, typing (rule 14), `_private` stays in own class, `GameLog` channels exist, no `@warning_ignore`, no em dashes/apostrophes (code, `README.md` + `.dialogue`, design docs not), same audio file never plays twice at once (Music bus may) + audio players restart by default, game code never names `res://mods/` (`scripts/mods/` + tests may). judgment rules stay review work.
	- `integration/` = loads levels:
		- `test_movement_replay` = showcase + scripted moves (jump height, walk/run speed, facing) + every recorded replay.
		- `test_levels_load` = every level in `SceneLister` (`game.tscn`) runs w/o error + has player, every `requires_flag` is set somewhere.
	- tests that touch save extend `SaveIsolatedTest`: own `user://test_save.json`, ∅ save before each test ∴ real save is never touched.
- movement replays: `MovementRecorder` node in showcase.
	- run showcase from editor, R = level restarts + records, R again = saved as `replay.json`. rename to what it tests.
	- R = off in export (writes `res://`) + in tests.
	- `InputReplay` = 1 `InputFrame` /physics frame + body position after it. other `VERSION` = refused, record again.
	- `test_movement_replay` fails when player drifts more than `POSITION_TOLERANCE` from recorded path. movement changed on purpose -> delete failing replay + record again.
	- only movement is replayed, dialogue/UI  not ∴ interaction is off while recording + replaying. moving spawner/geometry where replay passes breaks it.
- CI = `.github/workflows/godot-ci.yaml`, every push to master. tests first, exports only when they pass (failed test = no broken web deploy).
	- tests run w/ `-- --offline` ∴ `Net` doesnt connect. ([Multiplayer](<#Multiplayer>))
- lint = `gdscript-formatter lint` on every project `.gd`. `.githooks/pre-commit` runs it, CI runs same script.
	- enable once /clone: `git config core.hooksPath .githooks`. skip once: `git commit --no-verify`.
	- excluded: addons, generated bindings, archive, script templates + 3 Maaack template files. list in hook must match format on save skips in `.editorconfig`.

### Modding

```mermaid
graph TB
    subgraph MODS["res://mods/core/ + user://mods/"]
        BASE["core/base/<br/>mod.cfg + items/ + quests/ + profiles/ + entities/ + levels/"]
        GEN["mods of player<br/>(zip, loose folder in debug)"]
    end
    BOOT["ModBoot<br/>(1st autoload)"]
    MM["ModManifest<br/>reads + checks mod.cfg"]
    GM["GeneralMods<br/>on/off, sets, mounts zips"]
    ML["ModLoader<br/>(static class)<br/>content id > path, phases, patches"]
    SB["SandboxMods<br/>.sgd/.elf in godot-sandbox"]
    USE["ItemData / QuestData /<br/>Profiles / console"]
    LV["level.gd + PlayerSpawner"]
    PR["PlaceholderResolver"]
    ENT["entity scenes<br/>(Load As Placeholder)"]

    BOOT -->|"_init"| ML
    ML -->|"1 /mod folder"| MM
    MM -->|reads| BASE
    ML -->|"enabled ones"| GM
    GM -->|reads| GEN
    ML -->|"phases of sandboxed mods"| SB
    USE -->|"base:bread"| ML
    LV -->|"_enter_tree"| PR
    PR -->|"swaps placeholder for scene,<br/>before any _ready"| ENT
    LV -->|"[spawn] additions"| ML

    click MM href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/mods/mod_manifest.gd" _blank
    click GM href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/mods/general_mods.gd" _blank
    click ML href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/mods/mod_loader.gd" _blank
    click SB href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/mods/sandbox_mods.gd" _blank
    click BOOT href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/autoload/mod_boot.gd" _blank
    click PR href "https://github.com/sintutiers/celter-fairy-pixie-gameproject/blob/master/scripts/entities/placeholder_resolver.gd" _blank
```

base game = mods too (dogfooding, like Bevy plugins w/o ECS): core mods use same API as modders ∴ missing/awkward API shows up while making game. game code (`scripts/`) never names `res://mods/`, only content ids through `ModLoader` (`test_engine_core_never_points_at_mods`).

- core mods = ours, `.gd`, `res://mods/core/<id>/`, fully trusted. now only `base`. system mods (`core_sanity`, `core_wisp`, ETC) come when ported, size decided after first few.
- `ModLoader` = static class, `ModBoot` (1st autoload) loads every mod in its `_init` ∴ `[asset]` swaps reach menu music + theme. order = dependencies first, mod id breaks ties. core + enabled general mods = 1 batch ∴ general mod can replace core one.
- phases, every mod finishes 1 before next starts:
	1. register: content folders + `ModMain.register`
	2. `[new]` + `[spawn]` sections
	3. patch: `[patch]` sections, `ModMain.patch`, `[asset]` swaps. after it project theme is refreshed if a swap hit its fonts/images.
	4. profiles resolved: `based_on`, user tuning (`user://tuning.cfg`, wins over every mod), `check_values`
	5. final: `ModMain.final`
	6. started: `ModMain.started`, once every autoload + first scene exist. 1-5 run w/ ∅ scene tree.
- content id = `<mod id>:<file name>` (`base:bread`). bare name = `base:` (like minecraft does w/ `minecraft:`) ∴ `.dialogue` keeps `add_item("bread")`. save, `get_item_id()` + console always use full id.
	- kinds: `item`, `quest`, `profile`, `scene` (`entities/`), `level`. items + quests share names (`iron_nail`, `jar`) ∴ lookup takes kind: `ModLoader.get_content_path(ItemData.CONTENT_KIND, id)`.
	- renaming mod id = renames all its content ids ∴ breaks saves, same as renaming `.tres`.
- `mod.cfg` = only source of truth of mod, 1 file /mod:
	```ini
	[mod]
	namespace="core"
	id="base"
	version="0.1.0"
	description="Base game items + quests."

	[load]
	dependencies=["core/base@0.1.0"]

	[patch item base:bread]
	sanity_restore=40
	```
	- follows strictest target (Thunderstore) ∴ converting never loses data: `a-z0-9_` names, semver, description <= 250.
	- folder must be `<namespace>/<id>/` ∴ 2 mods never write same files.
	- anything wrong = mod skipped w/ error, never half loaded. `ModManifest` checks it.
	- `namespace` = keyword in GDScript ∴ field is `mod_namespace`.
	- `[load]` also has `provides` / `requires` / `replaces` (capabilities, see below). `engine` in `[mod]` = Godot `<major>.<minor>`, code mods need it. `entry` = `.sgd`/`.elf` for sandbox.
- sections in `mod.cfg`, data mods can do all of these w/o code:
	- `[patch <kind> <id>]` sets fields on cached `.tres` ∴ everything using it sees it, timing doesnt matter (rule 15 broken here on purpose).
		- cache drops resource nobody holds = patch gone ∴ `ModLoader` holds every patched one.
		- int in cfg on float field becomes float. unknown field/other type/not saved field = error. saved = stored/inspector field (Node3D `position` ETC count ∵ stored through `transform`), never `script`/`resource_path`.
		- file name on object field (texture, sound, font) = that file in mod folder, never outside it. same for `[new]` + `[spawn]`.
		- scene id may end in `/<node path>`: patched /instance (`apply_scene_patches`), PackedScene has ∅ fields.
		- 2 core mods patching same field = error (core is 1 game ∴ = bug).
	- `[asset <res path>]` `file=` swaps whole asset, only while `ResourceLoader.has_cached` is false, else core = error, general = warn.
	- `[new <item|quest|profile> <name>]` = new content from `based_on` id + own fields, lives only in cache at its path in mod ∴ ids work like files.
	- `[spawn <level id> <node name>]` = `scene` (entity id) put in level under `parent`, rest = its fields. checked on throwaway instance at load ∴ typo fails on start, not in level.
	- `[config]` = settings w/ defaults, player sets them in settings > mods. `[limits]` = lower sandbox limits.
- profiles (`Profile`, + `ItemData`/`QuestData`): `based_on` = variant of other id, takes every field it doesnt set itself. live: parent patched/tuned = variant follows, until variant gets own value. loop/other type = error.
- scenes: `replace_scene` (placeholders spawn other scene), `replace_node_script` (code mods, script must extend old one ∴ callers keep working).
- capabilities: `provides` / `requires` / `replaces` in `[load]`. required ones replaceable, not removable, now only `player`. replacer takes replaced mods ids + its content ids w/ same file name.
- levels + things: every thing in level = own scene, level only places it (transform, `persistent_id`, values that differ /placement) ∴ any thing can be Load As Placeholder + later swapped by mod.
	- `PlaceholderResolver` (`level.gd` + `PlayerSpawner` `_enter_tree`) swaps every placeholder for its scene before any `_ready`: keeps level edits on root, groups, node references to it + connections (rebuilt from `SceneState`). asks `ModLoader` which scene. then `level.gd` adds `[spawn]` things.
	- not `InstancePlaceholder.create_instance` ∵ parent is busy adding children in `_enter_tree` + it drops connections + node references.
	- ⚠ connection FROM placeholder prints engine error on load (placeholder has ∅ signals) ∴ things talk to level through facts. children under placeholder + node path array edits = error.
	- `PreloadingLevelLoader` loads placeholder scenes of level threaded ∴ swap doesnt hitch. placeholders nested in entity scenes not preloaded yet.
- mod script: core + code mods `mod_main.gd` extends `ModMain` (phases), gets 1 `ModApi` /mod ∴ errors + conflicts name who did it. `ModApi` = 1 big unstable api. hooks = signals only, now `on_fact_changed`.
- general mods (3rd party) from `user://mods/`: zip w/ every file under `mods/<namespace>/<id>/`, + loose folders in debug builds (dev mode). zips mounted w/ `load_resource_pack`, replace_files off ∴ can only add, never overwrite game/other mod files.
	- data mods = `mod.cfg` + raw assets (png, ogg, ttf ...) ∴ no code. also web (import button).
	- sandboxed mods = data + `.sgd`/`.elf` w/ `entry`, see below. desktop.
	- code mods = anything else (`.gd`/`.tscn`/`.tres`/`.dialogue`), loaded like core, `engine` must = running Godot ∵ resources of other versions may not parse. desktop, "runs code" in red in settings > mods. web build = playtest ∴ code of strangers stays off there.
	- their `mod.cfg` is scanned before parse: `Object(` / `Resource(` / `ExtResource(` / `SubResource(` = rejected ∵ `ConfigFile` parser builds objects + loads scripts from those.
	- new/updated mods off by default, popup asks on start, choice in `user://mods/mods.cfg` (outside managers may write it). mod sets (`user://mods/sets/`), launch vanilla.
	- conflicts: core vs core = error, general vs general = warn, general over core = intended.
	- `modexport` (console, editor only) writes zip + Thunderstore `manifest.json`.
- sandbox: [godot-sandbox](https://github.com/libriscv/godot-sandbox) `SgdModLoader` (GDExtension), made by `SandboxMods` on 1st sandboxed mod.
	- contract = 2 SDK traits in `scripts/mods/sdk/`: `mod_contract.sgd` = what mod implements (`mod_init(api)` + same phases as `ModMain`), `game_api.sgd` = only thing it may call (`patch`, `replace_scene`, `get_capability_provider`, `get_config`, `write_log`).
	- `SandboxModApi` = game side of `GameApi`, wraps `ModApi`. signatures must match trait exactly, loader refuses mod otherwise ∴ change both together. patch takes plain values only (∅ objects).
	- `.sgd` compiled at load through `addons/godot_sandbox/gdscript.elf` ∴ no custom export template. `.elf` = precompiled.
	- each mod own restricted sandbox w/ instruction + memory limits. fault/timeout = mod stopped (quarantined) + error, game goes on. call outside `GameApi` = refused + error.
	- ∅ gameplay hooks yet ∴ sandboxed mod changes content, not behaviour.
	- id must be identifier (∅ number first) ∵ `SgdModLoader` refuses others.
- dev: `GameLog` channel /mod (`log mod_<id>`), `profile` console cmd (tune live, `dump`, `save` to `user://tuning.cfg`).

decided, not built yet:

- more on `ModApi` + `GameApi`: `set_fact`, `give_item`, `on(...)` hooks, so sandboxed mods can do behaviour too.
- required capabilities save + ui (now only player).
- shared/important values move into profile resources (`MovementProfile` like) /system while porting.
- mod changes to lists = merge, dialogue = whole file/new cues.
- save w/ missing general mod loads + keeps unknown data, missing core mod = error.
- out only converters: Steam upload, mod.io (Thunderstore done).
- not doing: SafeGDScript for game code (no debugger, GDExtension on web), generated script hooks (godot-mod-loader), `override.cfg` (GUMM).

inspired by [godot-mod-loader](https://github.com/GodotModding/godot-mod-loader) (manifest, load order), [VortarisModLoader](https://github.com/Vortaris/VortarisModLoader) (namespaced ids, patch_data, hook health), [GUMM](https://github.com/KoBeWi/Godot-Universal-Mod-Manager) (`take_over_path`), [godot-sandbox](https://github.com/libriscv/godot-sandbox) (traits as allowlist API), [Tesseract](https://github.com/phosxd/Tesseract) (rules /mod type), Bevy plugins, Factorio `base` mod, Stardew content packs vs SMAPI.

## Technical Specifications

Game makes use of Godots API (`CharacterBody3D`, `Resource`, signals) plus addons listed above.

- Movement values tweaked in `MovementProfile` resource, not .gd
- State charts nodes must have unique names `%Ground`, `%Air`, `%WallSlide`, `%Dash`, `%Crouch` + in same scene as movement component. Chart is injected.
- transition events in player scene must be same as `StateEvents` constants. `PlatformerMovementBase` errors on load for transition event that isnt one of them.
- states grouped in `Grounded` + `Airborne`. `fall` on `Grounded` + `land` on `Airborne` sit on group, not on each child: event goes up to parent when active child has no transition for it.
- chart only picks state, code sends event. no delays/guards: delays tick in `_process`, not physics ∴ replays would drift. coyote time, jump buffer, dash duration = timers in code.
```mermaid
stateDiagram-v2
    [*] --> Grounded

    state Grounded {
        state "%Ground" as Ground
        state "%Crouch" as Crouch
        [*] --> Ground
        Ground --> Crouch: crouch
        Crouch --> Ground: crouch_end
    }

    state Airborne {
        state "%Air" as Air
        state "%WallSlide" as WallSlide
        [*] --> Air
        Air --> WallSlide: wall_slide
        WallSlide --> Air: jump/fall
    }

    state "%Dash" as Dash

    Grounded --> Airborne: fall
    Ground --> Airborne: jump
    Airborne --> Grounded: land
    Ground --> Dash: dash
    Air --> Dash: dash
    Dash --> Grounded: land
    Dash --> Airborne: fall
```

**Performance**

- web should be 45 FPS minimum (see Performance [FDD](<./FDD.md>)). if do; other platforms are automatically optimised as well

> see [FDD](<./FDD.md>) for User acceptance tests