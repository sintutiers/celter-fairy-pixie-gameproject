---
uid: 134b9c00zq0trvkm851xf
title: Game Design Document
modified: Monday, November 30th 2026, 9:26 pm
description: vision/function design document
created: Monday, October 19th 2026, 7:34 pm
author:
  - "[Dean](https://deanlemans.github.io/)"
  - "[Erin](https://erwall002.wixsite.com/erin-wall-1)"
  - Mink
---

# Game Design Document

> see also: [FDD](<./FDD.md>) for functional, [TDD](<./TDD.md>) for technical

> sources: [Gameplay moodboard thingie](<./Gameplay moodboard thingie.canvas>), [cool canvas](<./cool canvas.canvas>), [deans moodboard](<./deans moodboard for huge breakthough project.canvas>), [Erin's visual ideas](<./Erin's visual ideas.canvas>)

> [!error] to dean, from dean
> becarefull of scope creep, and perfectionism. i love adding ideas (see whole doc)

## Content in Doc

- [General Info](<#General Info>)
	- [Doc Rules](<#Doc Rules>)
	- [Game Description](<#Game Description>)
- [Pitch Thing (Most Other GDD Stuff Have)](<#Pitch Thing (Most Other GDD Stuff Have)>)
	- [What Player Should Feel](<#What Player Should Feel>)
	- [What Game = NOT](<#What Game = NOT>)
	- [Comparable Games](<#Comparable Games>)
- [Story & World](<#Story & World>)
	- [Story](<#Story>)
	- [World](<#World>)
		- [Zone Table](<#Zone Table>)
		- [Tutorial](<#Tutorial>)
- [Core Loop + Progression](<#Core Loop + Progression>)
	- [Favors + Debt Ledger](<#Favors + Debt Ledger>)
- [Presentation](<#Presentation>)
	- [Visuals](<#Visuals>)
	- [Audio & UI](<#Audio & UI>)
- [Scope](<#Scope>)
	- [MRP (Minimal Game to Deliver)](<#MRP (Minimal Game to Deliver)>)
	- [Milestones](<#Milestones>)
	- [Cut List (First Things to Skip)](<#Cut List (First Things to Skip)>)
	- [Risks](<#Risks>)
	- [Accessibility](<#Accessibility>)
	- [Workflow + Production Thingies](<#Workflow + Production Thingies>)

> [!NOTE]- who does what?
> Erin:
> - artstyle (sometimes asks dean for feedback)
> - artist
>
> Dean:
> - programmer
> - level design
>
> Mink:
> - miscellaneous worker ant
> - game development advice
> - idk maybe he can like play shitty guitar

---

## General Info

### Doc Rules
- GDD = what game is + vibe. 
- [FDD](<./FDD.md>) = rules + numbers. 
- [TDD](<./TDD.md>) = code
- decision made? update its section
- status: done = works in game / designed = decided, not built / open = needs decision
- priority: must / should / could

### Game Description
Psychological horror adventure driven by story + narrative, set in a closed world with multiple choice. 
Plays in a fantasy Celtic mythological faeric world. Main character slowly goes mentally insane.

Core pillars:
- 2.5D
- Nonlinear story/dialogue
- Fantasy Celtic mythologic faeric
- Psychological horror
- Strong story/narrative
- Sanity meter changes how game behaves
- Choices + consequences: what you say + do changes course of game
- Favors: talk to NPCs, trade favors, get things back
- Exploration: closed world, but you can go back + find hidden things

Mood: surreal/dreamlike, "whimsical horror", heavy atmosphere. 
see inspirations in: [deans moodboard for huge breakthough project](<./deans moodboard for huge breakthough project.canvas>), (mood/vibe only, not gameplay, narrative, 3d/2d, UI or artstyle).

### Game Description Questions
- [ ] RPG? (core pillar or not)
- [ ] what will exact genre name be? idk tf to call it, name later if we are further in development? kinda important as then we can reference + compare our game to others + such.
- [ ] game name + genre: TBD (owner: all, due: before devlog / discord)
- [ ] target player: story game people who tolerate discomfort (omori, undertale, lisa). not grinders
- [ ] no upgrade system?(godamnit) (perhaps later add small upgrades?)
- [ ] not "kill X monsters" quest game?
- [ ] comparable games: fill in what we take from Omori, Undertale, Illusion Carnival, Yume 2kki, Octopath Traveler
- [ ] more comparable games, find horror game with good sanity

---
## Pitch Thing (Most Other GDD Stuff Have)
1 sentence, so anyone (in 6 months) knows tf is:

- human stuck in faerie world that slowly eats your mind. only way out: trade favors with things that lie for a living.

### What Player Should Feel
- early: curious, bit lost, tree feels safe
- middle: paranoid. cant tell whats real, cant tell who lies
- late: traded away something unrecoverable
- never: 
 
 - bored from grinding, cheated by fake choice. 
	- schoice have consequence, but that should not be explained, it should be felt

### What Game = NOT
deciding what its not collapses future choices + makes thing in the future be less work + more efficient:

- not combat focused game. combat = small, real time, branch vs wisps, see [FDD](<./FDD.md>)
- not RPG with stats. no player levels
- not economy game. no shops, no currency, favors = money
- not open world. closed world, zones.
- not jump scare game. horror from atmosphere + sanity, not loud noises

### Comparable Games
references:

> [Gameplay moodboard thingie](<./Gameplay moodboard thingie.canvas>)
> [cool canvas](<./cool canvas.canvas>)

- Illusion Carnival 
	- visuals + mood
- Yume 2kki 
	- world structure
- Octopath Traveler 
	- 2.5D + art
- Disco Elysium: 
	- sanity changes dialogue + perception
- Hollow Knight: 
	- small interconnected world, shortcuts + locked paths
- Darkwood: 
	- temporary safe spaces
- Majoras Mask: 
	- favors, NPC relationships
- Little Nightmares: 
	- environmental encounters
- Fire Emblem: 
	- everything has consequence
- Collective Unconscious 
	- mood
- Alice Madness Returns 
	- mood
- The Path 
	- mood
- Fran Bow 
	- mood
- The Excavation of Hobs Barrow 
	- mood
- Folklore 
	- mood
- Blacktail 
	- mood
- Bramble The Mountain King 
	- mood
- The Night of the Rabbit 
	- mood
- The Dark Eye Chains of Satinav 
	- mood
- Child of Light 
	- art
- Dragon Quest I&II HD-2D
	- art
- Cinderia 
	- art
- Omori
- Undertale
- rayman 3
	- mood/vibe
- celeste
- ENA dream bbq
- citizen sleeper
- deltarune
- pseudoregalia
- neva
- links awakening
- swordigo
- earthbound

## Story & World
### Story

![file-20261021094624951|313](<../static_files/file-20261021094624951.png>)

really minimal, but lore should not be focus now bc im mainly 1 guy

world rules:
- fae cant lie
- 2 courts:
	- bright (seelie): says it straight
	- dim (unseelie): says true things that lead you wrong
- grey one = not fae. changeling, lies, but to keep you safe
- fairy food: +25 sanity, but THE WAY OUT never opens for you again
- iron hurts fae (iron nail kills wisp in 1 swing)

endings:
- THE WAY OUT = fake ending. good side if more is owed to you than you owe, else bad side
- true ending needs your name back. the Keeper has it, behind wall that is only there while you are sane ∴ drain to see the gap. favors you collected count here
- THE OTHER WAY = only there when you owe 3+ in total or everyone hates you (bankruptcy, when your a dick)
- sanity 0 = ending by default, see sanity 0 in [FDD](<./FDD.md>) smingle the binglebigle

#### Story Questions
- [ ] Fairies stole your name, trade favors to get it back (maybe steal theirs). core loop "whole game" line depends on this
- [ ] isekai vs celtic: set it in the Celtic world directly instead of isekai-ing the main character (current draft: Celtic world does exist, but main character is not from it) (owner: Dean + Erin, due: before story bible)
- [ ] **protagonist**: who, why here, wants what. what "slowly goes insane" looks like across game
	- Erin ideas ([Erin's visual ideas](<./Erin's visual ideas.canvas>)):
		- name parallel to celtic myth: Setante (cu chulainn, iron weapon vs fairies), Nechtan (sword of light), or modern name with celtic origin
		- or normal teen/young guy, struggling in school, mental health
		- introverted, nerdy, into celtic myth fiction
		- depression, maybe psychotic
		- escapes into books/games, maybe thats how he ends up in the realm
- [ ] **name**: what it does in this world, why fairies want it, what if never recovered
- [x] **fairies**: one court or several? who is nice, who lies, who lies but nice
- [ ] **dying tree**: why dying, killed by what, returns later?
- [x] **world rules** (fae cant lie? iron? food? usual celtic stuff, which to keep, which to drop)
	- weakness fairies?: iron? big in story, way to "defeat" fairies (Setante idea)
- [ ] **themes**: what it is about under the horror/psychological
- [x] **ending structure**:
	- fake ending (good/bad side)
	- true ending (hidden)
		- true ending gating: hidden NPC / other (owner: Dean + Erin, due: before dialogue writing)
	- sanity 0 ending? (see sanity 0 in the [FDD](<./FDD.md>))
- [ ] **tone rules**: what whimsical horror allows. gore? body horror? child characters? write down so Erin + Dean dont guess differently
- [ ] content warnings for store page / game start

### World
- Closed world, split into zones (idk, like some interconnected weave like yume 2kki ? <https://explorer.yume.wiki/>)
- handcrafted only, no procedural generation
- shortcuts unlock while exploring
- hub structure: C, shrinking hub. tree circle = hub, each tree task done shrinks it, last one kills tree + circle. offering bowl at tree: aspect of hate grows it back 1 task (= hub upgrade), not after tree died. small safe points never shrink.

#### Zone Table

| zone                           | mood      | teaches                   | NPCs / threats | unlocks          | status |
| ------------------------------ | --------- | ------------------------- | -------------- | ---------------- | ------ |
| 0 dying tree forest (tutorial) | safe, sad | talking, sanity, interact | the tree       | leave the forest |        |
| 1                              |           |                           |                |                  |        |

#### Tutorial
- You spawn in a forest with a large dying tree in the middle.(yggdrasil? deku tree? last of the great trees)
- You must interact with tree to progress, he will tell you he is dying + he will explain a little bit about the world youre in + how to survive.
- Area around tree = temporary safe hub
- You help the tree complete tasks + then he dies, the place he is in is no longer safe + you have to move on + survive with what youve learned

#### Questions world/hub
- [ ] Eventually find someone for map design + level structuring
- [x] hub structure, pick one (owner: Dean, due: before zone 1 design):
	- A) Central hub where you dive deeper into fairy realm, each zone with own requirements (one where you dodge, one where you fight, etc)
		- from [Gameplay moodboard thingie](<./Gameplay moodboard thingie.canvas>) (Hollow Knight): 1 central forest, 3 areas branch off, each area has 1 access requirement
	- B) instead of hub world, multiple small safe points.
	- C) when progressing, hub/safeword will become smaller + you have to do more yourself
		- (like BOTW/TOTK great deku tree forst mist, + you can unlock more of mist, but your safe zone also shrinks + such. also like a favor system? idk tho)
		- both?
	- upgrade your hub world????
- [x] tutorial: how many tasks for tree. bread, then water its 3 dry roots, last root opens gate

A sketch:

```mermaid
flowchart TD
	H[Central hub] --> Z1[Zone 1: dodge]
	H --> Z2[Zone 2: fight]
	H --> Z3[Zone 3: other requirement?]
	Z1 --> H
	Z2 --> H
	Z3 --> H
```

---
## Core Loop + Progression
FDD has sanity loop. this "tf player does" loop:

- every minute: walk, find something/someone, interact, choose
- every zone: arrive, learn rules, do favors for locals, find way forward, leave more damaged
- whole game: trade favors, sanity drops throughout, end somewhere

```mermaid
flowchart TD
	A[Enter zone] --> B[Talk to NPCs, learn what they want]
	B --> C[Do favors / make choices]
	C --> D[Sanity moves, world changes]
	D --> E{Enough favors done?}
	E -- no --> B
	E -- yes --> F[Way forward opens]
	F --> G[Sanctuary, sanity back first time, see FDD]
	G --> A
```

Vibe of progressing = hopeless, you get shit equipment.
player gains only:

- story (what you know)
- favors (who owes you, who you owe)
- items (mostly consumables, shit equipment)

difficulty rises by world getting stranger, not NGU.

### Favors + Debt (Ledger)
what is favor?
- its a point you get from a quest
- a social depts for mythical entities
- a transaction point.
	- they are a confusing and contradicting mess. ass that is how those creatures operate.

fairies for example, are cheaters and lyers. if they own you a favor, they will do everything in their power to pay it back minimally. if you by example saved their life, and you own them a favor, then them just giving you a coockie or some shit is considered a favor paid, but the other example is that a favor can also be used to get them to join you in a quest in destroying the world.

Debt Ledger
- Debts have size and direction. Small debt is not a big debt.
- A dialogue choice can use debt.
- Unpaid debt gets called in at a bad time.
- This makes the world remember you.

Favor Terms
- A favor's rules are stored as facts.
- "Done" means the rules are met, not just the task.
- A fairy can twist it: task done, rules not met, debt stays.
- The player can twist it too: bluff, argue, or lie.

failure states? :
- forfeit, betrayal, bankruptcy. 
- Debt bankruptcy = NPCs refuse to deal = soft fail-forward into a different zone path, not a game over.

**FACTS THAT ARE DECIDED
- economy: is the favors and deps. favors = economy. favor = currency
- 4-5 important NPCs
- player can own and be owned by same NPC
- each has 1 relationship value (= fairy meter)
- each gives 1-2 favors, depending on the NPC
- NPC dialogue changes with relationship
- player can hold multiple deps and favors
- a favor is spent when used
- some quests give favors, some dont.
- fairy meter/opinion changes by way of dialogue, dialogue is also how you can trick fairies and how fairies trick you
- when low on sanity, some NPC will give you higher risk question for extra favor or just extra sanity

### loop/progresion Questions
- [x] "skill" part? movement = all in code (dash, wall jump), where is it used. dodge zones? platforming between NPCs? decide with zone table
	- zones give/take abilities (quicksand), not upgrades, see movement in [FDD](<./FDD.md>)
- [ ] zone length
- [x] easy mode / lower sanity drain? probb, see accessibility
	- sanity drain option, 0 = only events drain
- [ ] pacing: first real scare, first "oh no" moment

---
## Presentation / Visuals

> Visuals + Audio & UI

- 2.5D, like Octopath Traveler or Illusion Carnival(and others, need to create link specific moodboards)
- Player = 2D
- Sprites always face camera (also player), so sides never need to be drawn
- Slight mouse lean adds depth w/o breaking the 2.5D look.
- camera rules: see Camera in [FDD](<./FDD.md>)
- Celtic-style elements are liked
- environment, player style + art style: not decided, see [Open Questions](<#Open Questions>). Owner: Erin.

- immersive music + sounds, part of atmosphere
- sanity changes sound: lower = everything muffled + music detuned. 1 warped theme, not 1 /zone. stage 2+: whispers from random spots around you, subtitles say where
- HUD sanity bar: option, always (default) / when low / never
- font, IM Fell DW Pica + Uncial Antiqua (both SIL OFL ∴ free to ship):
	- whole game: IM Fell DW Pica, old book print = cursed storybook, sturdier than IM Fell English at small size <https://fonts.google.com/specimen/IM+Fell+DW+Pica>
	- character names: Uncial Antiqua, celtic letters ∴ fits celtic elements <https://fonts.google.com/specimen/Uncial+Antiqua>
	- titles + zone names: same as dialogue, ∅ extra font
	- dev UI (console, debug): plain font ∴ readable
- menus, journal, controls: see [FDD](<./FDD.md>)

### Presentation Questions
- [ ] Environment built in Blender (3D props/environments) or as 2D layers rendered on top of each other like Illusion Carnival?
	- Owner: Erin. Due: before level art.
- [ ] Player style:
	- [ ] low-res/pixel player against high-res surroundings
	- [ ] unique non-pixel style
	- Owner: Erin.
- [ ] Art style: see for exact drawing + inspirations [Erin's visual ideas](<./Erin's visual ideas.canvas>) 
	- Erin vote: 2D painterly watercolor, maybe 3D if time allows
	- Dean vote: painterly blitch/arcyllic + painterly watercolor style
	- Owner: Erin. Due: before level art. Options: watercolor / acrylic / pixel player
- [ ] Separate moodboards/example canvases for gameplay + artstyle
	- Owner: Dean.
- [x] sanity changes audio too (muffled, wrong sounds, detuned music).
- [x] music theme per zone or 1 warped theme that gets more garbled as progression + choices?
- [ ] sound source (own recordings, free libraries) + licence
- [x] HUD: sanity meter always visible, only when low, or never (world only)?
- [ ] dialogue box style, must match art style, wait for Erin
- [ ] font: ask Erin bc must match art style too

---
## Scope

> rough timeline: pre-release after 1 year, full game (maybe) after 1.5-2 years

### MRP(Minimal Game to Deliver)

smallest version of game. if this is not fun, more zones wont fix it. + then we need to rethink stuff

- 3 levels including tutorial
- sanity working, 4 stages
- favors with real consequences
- multiple endings (neutral ending, bad ending, true ending)
- final art style for player + 1 areas

### Milestones
- [ ] 1: MRP playable start to finish
- [ ] 2: 3 zones, true ending reachable
- [ ] 3: polish, audio, web build tested
- [ ] 4: release

### Cut List (First Things to Skip)
1. hub upgrading
2. second fake ending
3. fun value

### Risks
- open decisions block stuff, see Decisions
- only Dean codes,
- Erin only artist, art takes longest + different timezone
- scope creep, i love adding ideas (see this whole doc)
- dean (de deanste dean/th3 seeker) = main driving force bc everyone else is busy

---
### Accessibility
horror + screen distortion can make people sick. color blind people + such.
this stuff comes later tho, should absolutly not be focus now
can use: <https://github.com/Nokorpo/gato-godot-accessibility-toolkit>

- [x] remappable keys

#### Accessibility Questions
- [ ] photosensitivity: carefull with fast flashing. test sanity distortion
- [x] toggle for screen distortion / camera shake strength
- [x] subtitles for important sounds
- [ ] colorblind check, esp if real vs fake enemies differ by color only

---
### Workflow + Production Thingies
- Minimum 1 small progress step per week per person (draw 1 line, 1 bugfix, check in)
- ARCHIVE folder for old reusable assets (sorted with TagStudio)
- Funding
	- Simple donation [donations](<../donation.md>)
- [x] switch code licence GPLv2+ to EUPLv1.2+

#### Workflow + Production Thingies Questions
- [ ] MRP: favors with real consequences, how many
- [ ] milestone 1 date
- [ ] Friends can join temporarily or permanently as extra teammates, does need discussion
- [ ] Devlog/blogpost: weekly or other?
- [ ] Discord community server (when?)
- [ ] Shared gmail address?
- [ ] update github organisation page
- [ ] image for game dev group
- [ ] exclusive updates for donators or not?