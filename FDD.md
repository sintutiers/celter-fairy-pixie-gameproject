---
uid: o1pk0ngezrjc2a372yc9w
title: Functional Design Document
modified: Monday, November 30th 2026, 8:22 pm
created: Monday, October 19th 2026, 7:34 pm
author:
  - "[Dean](https://deanlemans.github.io/)"
  - "[Erin](https://erwall002.wixsite.com/erin-wall-1)"
  - Mink
---

# Functional Design Document

> see also: [GDD](<./GDD.md>) for vision/story/world, [TDD](<./TDD.md>) for technical

> sources: [Gameplay moodboard thingie](<./Gameplay moodboard thingie.canvas>), [inventory ideas](<./inventory ideas.canvas>)

> [!error] to dean, from dean
> becarefull of scope creep, and perfectionism. i love adding ideas (see whole doc)

## Content in Doc

- [General Info](<#General Info>)
- [How to Write Requirement](<#How to Write Requirement>)
- [Functional Requirements](<#Functional Requirements>)
	- [Sanity](<#Sanity>)
	- [Dialogue + Choices](<#Dialogue + Choices>)
	- [NPCs](<#NPCs>)
	- [Quests + Favors](<#Quests + Favors>)
	- [Combat](<#Combat>)
	- [Movement + Controls](<#Movement + Controls>)
	- [Camera](<#Camera>)
	- [Interaction](<#Interaction>)
	- [Inventory + Items](<#Inventory + Items>)
	- [Tutorial + Onboarding](<#Tutorial + Onboarding>)
	- [Map + Journal](<#Map + Journal>)
	- [Save + Menus](<#Save + Menus>)
- [Non-functional Requirements](<#Non-functional Requirements>)
	- [Platform & Performance](<#Platform & Performance>)
	- [Accessibility](<#Accessibility>)
	- [Multiplayer](<#Multiplayer>)
- [User Acceptance Test](<#User Acceptance Test>)

## General Info
- GDD = what game is + vibe. 
- [FDD](<./FDD.md>) = rules + numbers. 
- [TDD](<./TDD.md>) = code
- open stuff in [Open Questions](<#Open Questions>)
- status: done = works in game / designed = decided, not built / open = needs decision
- priority: must / should / could

## How to Write Requirement
1. what player does
2. numbers
3. done when: how to check it
4. short + simple, prefered for now

---
## Functional Requirements
### Sanity
core pillar, so concrete, not just "you lose sanity" with no consequenses.

- 0 to 100, 4 stages at 25/50/75 
- drain:
	- flat per second in world
	- wrong dialogue choices, witnessing certain story events
	- proximity to certain objects
- pauses: during locking interactions + inside sanctuaries
- restore:
	- items (books, food etc), amount = per item. bread +15
	- first time entering sanctuary, +10 (see below)
	- completing quest steps/objectives, +10 /step
	- NPC favors, favor spent on sanity = +15
	- fairy food +25, but THE WAY OUT never opens again (see world rules [GDD](<./GDD.md>))
- encounters, random + set: gain or lose sanity depending on choices
- enemies: wisp touch = -8. hitting things that dont fight back (stag) costs sanity
- lower stage = more world change:
	- stage 0 (75-100): baseline
	- stage 1 (50-75): minor unease. visuals
	- stage 2 (25-50): stronger distortion, some NPC lines change, fake enemies may show up
	- stage 3 (0-25): heavy distortion, more fake enemies, some real threats
	- fake enemies: you dont know which are fake
- sanity 0: ending (default). rule = per level, other ones built + switchable:
	- fail forward: wake in last sanctuary you entered at 30 sanity, newest item gone, world counts how often
	- reload: level restarts w/ 25 sanity
	- below zero: game goes on at 0, options read same but do opposite until sanity goes up again

drain: flat 1 /second
drain: wrong dialogue choices/story events, variable per event/choice
drain: near certain objects, +5 /second (idol: feed 3 hate + push over = gone)

must not be minor annoyance, must not make game unplayable

sanctuaries (from [Gameplay moodboard thingie](<./Gameplay moodboard thingie.canvas>), Darkwood):

> status: done
> priority: must

- first entry: +10 sanity, once per sanctuary
- some objects inside restore extra sanity, +10 once each (spring, candle)
- each sanctuary = 1 NPC or interesting interaction
- fixed locations, handcrafted
- never randomly become unsafe. only scripted (dying tree in tutorial)
- done when: enter sanctuary first time, sanity +10, second time nothing

sanity loop:

```mermaid
flowchart TD
	A[Explore / talk to NPCs] --> B[Sanity drains]
	B --> C[Low sanity changes the world]
	C --> D[Restore via items / NPCs / favors]
	D --> A
```

#### Sanity Questions
- [x] drain: interacting with enemies? (running, fighting back etc)
- [x] restore: quest steps/objectives, how much
- [x] restore: NPC favors, which, how much
- [x] sanctuary objects, how much extra sanity
- [ ] numbers: how many fake enemies in stage 2+3, how many real threats in stage 3
- [x] sanity 0: this = big open one. pick: fail forward / reload / ending (owner: Dean, due: before first playable). things:
	- fail forward: teleport to last sanctuary, lose progress (how much, not save), world remembers. no game over screen. fits hopeless vibe
	- checkpoint reload at reduced sanity (how much). standard, boring
	- sanity 0 = one of endings. aggressive, needs fake-ending system first
	- unlocking whole different world when your a dick? 
- [ ] (or maybe must make it inplayable if player ignores everything?)
- [x] sanity affects combat? yes, see [Combat](<#Combat>)

---
### Dialogue + Choices
- nonlinear story/dialogue
- multiple choice
- [x] choices change NPC opinion + story

sanity in dialogue (from [Gameplay moodboard thingie](<./Gameplay moodboard thingie.canvas>), Disco Elysium):
- dialogue options can need minimum sanity
- low sanity replaces some options with other ones
- example, NPC asks where you came from:
	- high sanity: "I dont remember."
	- low sanity: "You know where. You sent me here."
- hallucinations = just dialogue conditions, no AI (2nd Wren only at low sanity, only you see her)
- fun value: hidden roll 1-100 /save, rare lines for some ranges (≈1 in 16 saves). player never sees it. ≠ opinion

#### Dialogue + Choices Questions
- [x] (hidden fairy meter? like FUN value) opinion. keep as fairy meter or rename, same thing
- [x] sanity goes in minus? if thats to be added then extra / reverse options?? see sanity 0 below zero in [Sanity](<#Sanity>)
- [ ] everything = consequence, nothing = fake choice
	- minimum consequence per choice: every player-facing choice writes at least 1 of fact, opinion delta, quest stage, item grant/removal, level flag, sanity delta. if it writes nothing, its fake choice, cut it or make it write something
		- decicded not to, there must be some flavor text, most choices will have consequenses
- [x] endings + true ending gating: see ending structure + true ending gating in [GDD](<./GDD.md>)
- [x] hallucination AI + just dialogue conditions ?

---
### NPC

> status: done (basic)
> priority: must

- talk, pick dialogue choices
- NPCs remember player actions ("world remembers"): every action they care about = fact, kept forever, also from other places
- opinion shows by what NPC does, never number:
	- likes you: follows
	- dislikes you: keeps away + turns back on you
	- between: stands + watches
	- stays near own spot (≈8 m)
- low sanity (stage 2+): some lines change, not all. some NPCs ask higher risk question: right = favor or calm, wrong = -15

#### NPC Questions
- [x] NPCs move, or stand still?
- [x] NPCs remember player actions: which ones, how long?
- [x] how NPCs show opinion
- [x] low sanity changes some lines (stage 2+). alt lines for every NPC or some?

---
### Quests + Favors

> status: done
> priority: must

- favors = economy/currency.
- 4-5 important NPCs.
- player can own and be owned by same NPC.
- each important NPC has 1 relationship value (fairy meter/opinion).
- each gives 1-2 favors, depending on the NPC.
- NPC dialogue changes with relationship.
- player can hold multiple debts and favors.
- favor is spent when used.
- some quests give favors, some dont.
- relationship/opinion changes by dialogue; dialogue is also how player and fairies trick each other.
- low sanity: some NPCs give higher-risk question for extra favor or extra sanity.
- quests have stages; game remembers current stage.
- rewards: item/info/sanity/new location access
- tracking: quest log board lists every started quest + what to do next, from save. journal book also says next step, see [Map + Journal](<#Map + Journal>)
- favors only show in ledger book. at low sanity it lies
- paying back: fairies pay so rules are met, not task (magpie)
- unpaid debt gets called in: creditor (hedge) shows up next to you at stage 2+ + talks
- lying that you paid: works while sane, at low sanity you get caught
- one NPC can pay your debt to other one: then you owe that one instead
- fairy: eats hate, 1 favor each or 1 debt gone. credit max 3 debts, collects at gate. -25 sanity /debt
- bankruptcy: owe 3+ in total = nobody deals w/ you, THE OTHER WAY opens (see endings [GDD](<./GDD.md>))
- done when: 
	- favor can be granted, tracked, spent, and changes NPC dialogue/relationship; quest stage persists after reload.

#### Quest + Favor Questions
- [x] NPCs give favors/quests
	- define structure + tracking (quests have stages, game remembers current stage. journal UI ?)
- [x] rewards: item/info/sanity/new location access
- [x] how to show the favors? should we even

---
### Combat

> status: done (C real time, A encounters stay)
> priority: must

- enemies (wisps) chase you, touch = -8 sanity + knockback
- interact near one = swing branch, 3 swings kill it
- low sanity = more wisps + faster. fakes look same, gone on first swing/touch, no damage. you only know by hitting
- equipment = carried items, not stats:
	- iron nail: 1 swing kills. fairy wants it too ∴ keep or give = choice
	- cracked mirror: fakes lose their eyes, real ones notice you from further (9 > 16 m)
- not everything = fight: stag can be passed w/o fighting, hitting it costs sanity (option A)
- threat feedback: heartbeat + red screen edges get stronger near enemies, sanity bar jolts on hit. every effect toggles + tunes per level

#### Combat Questions
- [x] pick: no combat / turn-based / real-time (owner: Dean, due: before zone 1 design)

options (picked C, A for encounters):
- A) no combat. 
- threats = dialogue/choice encounters. 
- fighting back = dialogue option, costs sanity. 
- fake vs real enemies resolved by interacting, not hitting. 
- fits input surface + horror tone. buildable on what exists
	- encounters (from [Gameplay moodboard thingie](<./Gameplay moodboard thingie.canvas>), Little Nightmares):
		- 5-8 handcrafted encounters
		- 2-3 choices each: decide, escape, or interact with dangerous thing
		- choices hit sanity, NPC relationship, or inventory
		- some only at certain sanity levels
		- scripted, no enemy AI
- B) small + tactical. whole new system, not built
	- [ ] turn-based Undertale/Omori like. input = choices + maybe timed minigame
	- [ ] fire emblem or cadence of hyrule like (sanity can be way more challenging there)
- C) real time
	- [x] real time combat, you have button to swing weapon to deal damage
	- [x] enemy touch/hit = lose sanity
	- [x] enemy dies after few hits
- combat/interaction:
	- you have like a branch, almost always moving

---
### Movement + Controls
walk, run, jump (double, variable height on release), wall slide, wall jump, dash (cooldown, limited airtime), crouch. all in.

> status: done (keyboard movement + controls)
> priority: must

keyboard for now, gamepad + touchscreen later

abilities per zone: zones give/take abilities (quicksand = slow legs, short jumps), not upgrades ∴ level design decides.

actions: move, run, jump, crouch, dash, interact (E/left click), hide text, book (Tab), memories (J), controls (F1), pause (Esc). WASD also moves focus in menus.

#### Movement + Control Questions
- [x] which abilities stay per zone 
	- [x] tie to level design?
- [ ] web: keyboard only ok?
- [x] list all actions (move, run, jump, crouch, interact, pause, journal?)

---
### Camera

> status: done
> priority: could

- third person, 2.5D, perspective
- third-person perspective follow camera with damping
- a level can leave camera unassigned for fixed camera
- no free look, no player orbit
- slight mouse lean, see [GDD](<./GDD.md>)
- camera zones: inside, own angle + distance (dark floor = high, looks down), level camera back on exit
- low sanity: view narrows (fov), shakes + tilts w/ sanity stage

#### Camera Questions
- [x] camera changes per zone or low sanity (tilt, zoom)?

---

### Interaction

> status: done
> priority: must

- press interact near something, closest one reacts
- things can be gated by item/flag, blocked until present
- picked up things stay gone after reload
- interact prompt: key over thing interact would run. stage 3: lies now + then (shows over empty air, hides over real thing)
- done when: gate opens with right item, stays open after reload

#### Interaction Questions
- [x] interact prompt: look, shown at low sanity or lies?
- [x] two things equally close?
- [x] interact while dashing/in air?

---
### Inventory + Items

> status: done (no visual yet)
> priority: must

- carry, use, give items
- pickup flow (from [inventory ideas](<./inventory ideas.canvas>)):
	- pick up by interact or walking over it
	- text: "you picked up *item*"
	- cant pick up yet (missing other item first): popup says so
	- NPC can give item (quest reward)
	- item shows in inventory
	- use: "you used *item*"
	- one time use: "*item* has been destroyed"
- 8 slots, stackable items take 1 slot. full = "no room for *item*"
- pickup: interact or walking over, set per item
- fake items: stage 2+ some items show up that arent real (bread by tree, key at gate)
- equipment = items that do something while carried (iron nail, cracked mirror), see [Combat](<#Combat>)
- done when: pick up book, see it, use it, sanity up

#### Inventory + Items Questions
- [x] inventory size limit?
- [ ] inventory UI. see [inventory ideas](<./inventory ideas.canvas>). like minecraft hotbar or point n click HUD
- [x] pick up by interact or walking over it, which one, or both per item
- [ ] drop items?
- [x] fake items at low sanity?
- [x] "shit equipment": what = equipment, does it do anything

---
### Tutorial + Onboarding

> status: half designed
> priority: must

- story: see Tutorial in [GDD](<./GDD.md>)
- teach by doing: movement, interact, talk, choice, sanity drain, sanctuary, sanity restore
- no text popups if tree can say it
- book: tree tells you to write down what it wants > Tab hint after that talk, first memory = what tree wants
- mirror: first water from spring opens book on mirror, once
- done when: new player leaves forest w/o asking us

#### Tutorial + Onboarding Questions
- [ ] list what = taught where

---
### Map + Journal

> status: done (memories functionality still changes)
> priority: could (map) / should (journal)

- map = board in world, not menu. red dot = you. stage 2+: lies, dot mirrored + shows exit that isnt there
- journal book = in world, your handwriting. can be trusted, gets shakier + says more at low sanity. only place next step is written
- book = what you carry, own window (Tab), pauses game. tabs: memories, journal, mirror. opens on last tab or newest memory
- mirror = tab in book: you as you are now. part you traded away = hole, 1 arm gets darker /open debt
- memories = tab in book (J goes straight there). every explanation you read, grouped, index + links between entries. not to be trusted
- explanations: walk into zone > popup w/ pages. opens by itself first 2 times (first one pauses game), after that key. option to turn auto open off. first read > entry in memories + "memories updated" toast

#### Map + Journal Questions
- [x] map? no map = more lost, but people get stuck
- [x] if yes, lies at low sanity?
- [x] journal UI, exists at all? helps, but fits badly with lost/hopeless vibe. maybe diary unreliable at low sanity
- [x] next objective shown or nothing
- [x] memories: how unreliable? lies/fades at low sanity?

---

### Save + Menus

> status: done
> priority: must (save) / should (menus)

**Save + Load:**
- checkpoints, level progress, quest progress saved
- picked up items, per level flags saved
- checkpoints only, no manual save
- done when: continue puts you at checkpoint with same items, sanity

**Menus + Settings:**
- main menu, pause, options
- pause menu (Esc) = settings, restart, main menu, exit. things you carry are in book, see [Map + Journal](<#Map + Journal>)
- settings:
	- game: sanity effects (0 = off), sanity drain (0 = only events drain, easy mode), subtitles, auto explanations, sanity bar (always / when low / never), export + import save
	- video: UI scale (auto or slider), text size, camera shake
	- audio, controls (key rebind)

#### Save + Menus Questions
- [x] old saves after updates add/change items/quests
- [x] web saves: browser storage, can get wiped. warn player? print warning that player should clear cache? perhaps player can export json file with save?
- [x] settings: volume, fullscreen + accessibility toggles (list in [GDD](<./GDD.md>))
- [ ] art style, wait for Erin

---

## Non-functional Requirements

### Platform & Performance
- dev/test on small formfactor laptop for now
- ship to desktop + web. web = perf target
- Compatibility renderer, heavier only if needed
- 45 fps min on web, always
- languages + save compat: see [Open Questions](<#Open Questions>)

#### Platform & Performance Questions
- [ ] load time target, web (max first download size?)
- [ ] sanity visuals must hold 45 fps
- [ ] languages: english
- [x] save compatibility between versions

### Accessibility
see accessibility list in [GDD](<./GDD.md>). every thing gets line
- key rebind
- export / import save
- vsync
- console
- performance meter
- UI scale + text size
- sanity effects, sanity drain + camera shake sliders
- subtitles for important sounds
- screen reader names for controls w/o readable text

### Multiplayer
- other players show in same level, works offline (done)

## User Acceptance Test
Check if game meets all functional, design + game requirements in perspective of player.

- [ ] Player can walk + run
- [ ] Player can jump, with variable height + double jump
- [ ] Player can wall slide + wall jump
- [ ] Player can dash, with cooldown
- [ ] Player can crouch
- [ ] Character faces direction it moves in
- [ ] Movement values can be changed through movement profile
- [ ] Player can talk to NPCs with dialogue + choices
- [ ] Player can interact with things, + gated ones stay blocked until item/flag is there
- [ ] Player can carry, use + give items
- [ ] Picked up items stay gone after reload
- [ ] Quest progress = saved + restored
- [ ] Sanity drains + screen changes per sanity stage
- [ ] Checkpoints + level progress = saved + restored on continue
- [ ] Other players show up in same level, + game still works offline
- [ ] Game does not lag or drop below 45 FPS on web.