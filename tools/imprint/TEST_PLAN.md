# Imprint solo test plan

A route from spawn to the end of the op that touches every system at least once. It is written for one person
playing alone, using the GM menu where a second player or a GM would normally be needed.

Coordinates are map tiles `(x, y)` on the ground z-level. Use admin **Jump to Coordinate** to skip walking.
Radio frequencies are written the way the dial shows them (`144.7` = 1447).

**After every phase, check `data/logs/<date>/round-N/runtime.log`** and note any line that mentions
`imprint`, `kessler`, or a proc from `code/modules/imprint/`.

Endings end the round, so a full test is **four rounds**:

| Round | What it covers | Ends with |
|---|---|---|
| 1 | Everything below, played in order | Return |
| 2 | Breaking, the stabiliser, the Hum voice | Batch 8 |
| 3 | The resonance array | Silence |
| 4 | The distress call | Broadcast |

---

## Setup

1. Build with BUILD.bat and start the server.
2. **Server tab → M: Change Ground Map → Kessler Deep**, then restart the round. The ship map is switched off by the
   map's own config (`disable_ship_map`), so there is nothing to change there.
3. **Admin panel → Change Game Mode → Imprint**, before the round starts.
4. Ready up as **???** and start the round.

- [ ] The map loads without "failed to load" errors.
- [ ] `runtime.log` has nothing from `code/modules/imprint/`, and no nightmare or `current_map` runtimes (those came
  from the ship map, which should now be off).
- [ ] Six named crew corpses are spawned at round start (see phase 4 onwards). None of them carries a bag, belt,
  pouch, radio, light, weapon or tool.

---

## Round 1: the full route

### 1. Waking up (cradle hall, lab)

- [ ] The cold open plays with **your role's memory**, then "Then nothing. Then cold."
- [ ] The reveal ("B-07 / The blood is white") does **not** play.
- [ ] You wake in one of the six cradles in a horseshoe in the cradle hall `(72..88, 36..46)`. There is no array in the
  hall.
- [ ] Within about 12 s your cradle sprite changes to open.
- [ ] Gear: cradle-issue jumpsuit, white shoes, a station radio on the belt, a badge in the ID slot.
- [ ] Your role item is in your pockets:

  | Role | Item |
  |---|---|
  | Administrator | Damaged master keycard |
  | Medic | Field medkit and stabiliser case (2 injectors) |
  | Technician | Welder and wrench |
  | Security | Small revolver |
  | Comms | A different radio (receiver) |
  | Geologist | Core sample |

- [ ] **Walk only:** the run toggle (HUD button and keybind) does nothing. Walking is noticeably quicker than a normal
  walk (between walking and running), not a crawl.
- [ ] About 50 s in, the **station PA** plays a chime and the "Good morning, Kessler Deep!" welcome, which mentions the
  amber rest alcoves, then "The recording clicks off".
- [ ] The hall is dark, but the cradles glow faint blue, and the lab breaker on the west wall `(72, 43)` shows a red
  lamp. Its sprite is a breaker box with the handle **down**.
- [ ] Open **Imprint: Coherence Readout**: your row shows 100, the act cap is 100, and the tier is "clear".
- [ ] Stand in the dark for 30 s: the readout's last change shows -1 per 10 s.
- [ ] Pull the lab breaker (3 s): the handle goes **up**, the lamp turns green, and the lab lights come on.
- [ ] **Lights:** the whole hall is lit, including the middle, not only the edges. Check the same in the observation
  booth and every other room you enter today.
- [ ] Memory: the "anyone_cradle" memory plays once when you come within 5 tiles of `(80, 43)` with line of sight,
  which happens just by walking round the array. It doesn't play again.
- [ ] The reserve cradle at `(80, 44)` (top middle) is already open and empty (no seventh player).
- [ ] **Cables:** a thick cable runs from every cradle into a spine down the middle of the hall, and the spine runs
  south under the **array chamber door** `(80, 35)`. The cables pulse slowly and sit under cradles, doors and mobs.
- [ ] **Array chamber door** `(80, 35)` (restricted-area sign beside it):
  - [ ] Examine: the motor is gone, the bolts are down, and only a maintenance jack would force it.
  - [ ] An empty hand, a crowbar, a welder and gunfire all do nothing to it.
- [ ] **Working Joes** wander around the room they spawned in, stop now and then, and sometimes do an emote. They
  don't attack. The Joe in the hub `(77, 70)` should visibly move about within a minute.
  - [ ] Strip a Joe (or kill one and check it): no toolbelt, no satchel, no maintenance jack, nothing to loot.
- [ ] **Batch corpses** in the lab wear **your** face and B-01 to B-06 jumpsuits, and are clothed (not naked).
- [ ] **Doors:** every door you pass through on a north–south route is drawn facing the right way.

### 2. The observation booth and the lab door

- [ ] The booth door `(89, 41)` opens with your badge. Windows look out over the cradles.
- [ ] The camera console stands **on a table** on the east wall `(95, 41)`.
- [ ] **Not** the administrator: the **spare master keycard** is on the table at `(95, 40)`, and an admin message says
  it was placed.
- [ ] **Administrator:** no spare is there.
- [ ] The print log at `(95, 42)` is a full page and shows no raw HTML.
- [ ] Records office `(64..70, 38..45)`, door `(71, 41)`: Clerk Tomas Varga's body, the coherence guidance on the
  desk. Examining the body shows their badge name and a line about how they died.
- [ ] The scanning room `(69..75, 29..34)`, door `(75, 35)`, and the print store `(85..91, 29..34)`, door `(85, 35)`,
  flank the sealed chamber on the south side of the hall. The maintenance log is in scanning.
- [ ] Lab door `(80, 52)`: the first swipe fails ("The reader blinks red"), and the second swipe opens it.
- [ ] Hit yourself once (or have a Joe hit you during a surge later): about 3 s later the **reveal** plays once.

### 3. Safe alcove (lab alcove, `(73..77, 57..61)`, door `(78, 59)`)

- [ ] An amber **alcove sign** is on the wall beside the door.
- [ ] Walking in prints "The door seals behind you, and the noise in your head drops away...". Walking out prints the
  exit line.
- [ ] Inside, the warm amber lamp is lit and the safe-room loop (`safe_room_cicada_sirens.ogg`) plays. It should be audible (it used to be muted by
  the deep ceiling).
- [ ] Positional sounds are audible in the starting room: knock on a cradle window, drop something, open a door.
- [ ] Sound is dry and clear everywhere in the op, in every room, the caves and the void: it never goes quiet and
  muffled like outer space. Get knocked out (or have a GM sleep you): sound stays the same instead of going muffled.
- [ ] Outside the alcoves there is **no looping area music**. Every 40–110 s you hear one station sound (a creak, a
  pipe, a rumble) from a few tiles off to one side. Caves use wind and falling rock instead. The void, the Hollow and
  the alcoves have none.
- [ ] The readout shows +2 per 10 s inside, and drain stops.
- [ ] Shared locker: put an item in, close it, and check that it appears in another alcove's locker later.
- [ ] **Recording terminal:** choose **Record a log** and leave one, then **Play back the logs**: it prints your log
  with your name, where you were and the time. Examining the terminal shows the log count.
- [ ] **Maintenance hatch** `(72, 59)` (west wall): it opens onto a shaft that runs west and then north to the medical
  alcove.
  - [ ] Crawler Ben Ashe's body lies in the shaft at about `(55, 59)`.
  - [ ] The hatch at the far end `(48, 68)` will **not** open from the shaft side: "bolted from the other side".

### 4. Hub and security (hub `(72..88, 68..84)`)

- [ ] The hub's four doors open. The lift console `(80, 79)` says there is no power.
- [ ] Stepping into the hub for the first time plays **liminality** once (about 45 s, no loop). Leave and come back: it doesn't play again. If a hostile is in view as you enter, it waits for a later entry.
- [ ] No vent or scrubber stands on the lift square `(78..82, 74..78)`.
- [ ] The fuse panel `(82, 79)` says 0 of 3 when examined, and shows the laminated "LOCKDOWN 7-B" list of where
  security put the fuses.
- [ ] The lockdown fuse order is on the table at `(83, 80)`.
- [ ] **Security office** `(83..90, 57..63)`, door `(82, 60)`:
  - [ ] The lockdown card at `(86, 63)` shows a 4-digit medical code, says where the keypad is, and reads well with
    no raw tags.
  - [ ] The code is different in round 2.
  - [ ] The camera console is on a table. The incident report is on the desk.
  - [ ] Shotgun and 4 buckshot on the rack `(90, 57)`; revolver ammo in the locker `(90, 63)`.
  - [ ] Deputy Ilse Marsh's body, with a death note on examine.
  - [ ] As the security officer, the security memory fires within 5 tiles of `(86, 60)`.
- [ ] **No storage loot:** check the containers in security and anywhere else today. Closets and lockers are empty
  or hold one or two things. No toolbelts or toolboxes. No flare crates holding hundreds of flares (an alcove has 1
  flare, a flare crate 2–4).

### 5. Medical wing (keypad `(61, 76)`)

- [ ] A wrong code is refused. The code from the card opens the door.
- [ ] The wing is compact: a corridor `(40..60, 75..77)` with rooms on both sides.
- [ ] The medical breaker `(59, 77)` hangs on the corridor's north wall and lights the wing.
- [ ] **Triage** `(52..59, 79..84)`: triage note and a spare stabiliser at `(54, 82)`. The stabiliser sprite is a
  white autoinjector with an orange band and blue fluid.
- [ ] **Infirmary** `(40..50, 79..86)`: Nurse Ada Okafor's body. As the medic, the medic memory fires within 5 tiles
  of `(45, 84)`.
- [ ] **Surgery** `(52..58, 67..73)`: unloaded flamer and a flamer tank at `(52, 72)`, the repair kit and the burn
  note at `(52, 70)`.
- [ ] **Pharmacy** `(40..44, 67..73)`: a second stabiliser in the medical closet at `(40, 72)`.
- [ ] **Morgue** `(31..38, 72..80)`, door `(39, 76)`: four trays along the west wall, an autopsy table, the
  examiner's desk with the morgue tags. It's laid out like a morgue, not scattered.
- [ ] The morgue tags say nothing about the fuse; only the intercom does. The tags are about the two patients.
- [ ] **Morgue intercom** `(38, 79)` on **145.7**, mounted on the east wall (not standing on the floor):
  - [ ] Exact frequency: clear lines.
  - [ ] One step off (145.5/145.9): about 80% of words. Two steps: about half. Three steps: a few words.
  - [ ] Four to six steps off: static, with a voice under it.
  - [ ] Turning the dial prints **warmer/colder** feedback for the nearest broadcaster.
  - [ ] With your radio on a far frequency near the intercom, you get a **nudge** at most once a minute: something on
    the air nearby.
- [ ] **Cold store** `(31..38, 64..70)`, door `(34, 71)`: a fuse on the rack at `(38, 65)`. Take it.
  - [ ] 50% chance your own corpse is on one of the gurneys `(33, 67)` / `(36, 67)`, killed by a gunshot wound.
  - [ ] The cave hatch `(34, 63)` opens from **inside** the cold store, onto the west cave.
- [ ] **Print bay** `(40..48, 88..93)`: two B-06 cradles; a Joe wanders there.
- [ ] **Quarantine** `(52..58, 86..92)`: the quarantine notice by the door.
- [ ] **Medical alcove** `(46..50, 69..73)`, door `(48, 74)`:
  - [ ] The shared locker holds the item from phase 3.
  - [ ] The hatch `(48, 68)` **unbolts from this side** (2 s), joining the shaft to the lab alcove. This is the
    medical wing's shortcut back toward the lab.

### 6. Engineering, then habitation

- [ ] The engineering link door `(105, 54)` opens with your badge.
- [ ] **Generator room** `(106..116, 57..64)`: the breaker labels at `(112, 64)`. Pull the **habitation breaker**
  `(108, 64)` and the **engineering breaker** `(110, 64)`. Both hang on the north wall. The habitation breaker should
  unbolt the habitation door.
- [ ] **Workshop** `(122..130, 45..51)`: Rigger Mateo Ruiz's body; hand tools on the bench, no toolboxes.
  - [ ] The **maintenance jack** is on the rack at `(130, 46)`. The lockdown order in the hub says it's here.
  - [ ] It fits on your back, and shows there, like the stock jack.
  - [ ] It does not open any other door: try it on a keypad door and a bolted hatch.
  - [ ] Take it back to the lab and use it on the array chamber door: 6 s of pumping, then the bolts shear and the door
    opens. An admin message says so.
  - [ ] **Resonance array** `(80, 31)`: a tall copper-ringed column with a glowing blue core, no cage, lighting the
    chamber blue. Examine it: the text says what destroying it would do. **Don't hit it.**
- [ ] **Core lab** `(122..130, 35..42)`: core sample and core log. As the geologist, the bore memory fires within 5
  tiles of `(126, 39)`.
- [ ] **Bore head** `(106..130, 18..28)`: the drill over the marked shaft. The east door `(131, 22)` opens onto the
  east cave.
- [ ] **Engineering alcove** `(122..126, 57..61)`, door `(124, 56)`: the hatch `(124, 62)` opens onto a shaft. As the
  technician, the shaft memory fires near `(121, 63)`. The far hatch `(117, 71)` into the comms alcove is **bolted
  from the other side**.
- [ ] The habitation door `(80, 93)` was bolted before the breaker, and opens afterwards.
- [ ] Stepping into habitation for the first time plays **eternity in a box** once (about 57 s). Walking into the administrator's quarters doesn't restart it. If a threat theme starts, it cuts the entry theme off.
- [ ] **Habitation:** a spine north from the hub, a cross corridor at y=110..112, and rooms off both.
  - [ ] Bathroom, mess, kitchen, family suite (the family letter and drawings), rec room, stores, four quarters.
  - [ ] As the quartermaster, the stores memory fires within 5 tiles of `(100, 105)` (only if dealt that role).
- [ ] **Administrator's quarters** `(83..91, 121..129)`: a fuse at `(86, 129)`, the admin note at `(88, 129)`.
- [ ] **Tape deck** `(87, 129)` on **144.7**: it reads out the comms code digit by digit. Note the code.
- [ ] As the administrator, the memory fires within 5 tiles of `(87, 125)`.
- [ ] The administrator's office `(72..77, 122..128)` has the drilling order on the desk; the windows show the storm.
- [ ] **Habitation alcove** `(100..104, 114..118)`, door `(102, 113)`: the east hatch `(105, 116)` opens onto a shaft
  to the broadcast room. The far hatch `(108, 87)` is **bolted from the other side**.

### 7. Comms (keypad `(99, 76)`)

- [ ] The code from the tape opens the door. The comms breaker hangs on the corridor's south wall at `(103, 75)`.
- [ ] **Broadcast room** `(100..110, 79..86)`: a fuse at `(104, 85)`, the desk broadcaster at `(105, 85)` on **148.1**.
  - [ ] As the comms officer, the memory fires within 5 tiles of `(105, 82)`.
  - [ ] The hatch `(108, 87)` unbolts from inside the broadcast room.
- [ ] **Operator's quarters** `(112..117, 79..84)`: the operator's notes give 144.7, 145.7 and 148.1.
- [ ] **Transmitter room** `(119..127, 79..87)`: the comms array at `(123, 86)`.
  - [ ] Examine: the carrier is locked to 147.3, and the warning "IT GOES WITH YOU. DO NOT SEND." is visible.
  - [ ] Click it: the warning dialog appears. **Cancel it this round.** A blank message also cancels.
- [ ] **Comms alcove** `(112..116, 69..73)`, door `(114, 74)`: the hatch `(117, 71)` unbolts from inside.
- [ ] The antenna hatch `(131, 76)` at the east end of the corridor unbolts from inside, onto the east cave.
- [ ] Tune to the Hum on **147.3**: Hum messages, `the_hum.ogg` loops, and the readout shows -3 per 10 s. Within 3
  steps of 147.3 you get Hum messages too. Tune away and it stops.

### 8. Coherence tiers

Use **GM Menu → Coherence: set**, then wait about a minute outside an alcove at each step:

| Set to | Expect |
|---|---|
| 75 | Screen grain overlay; a chat line telling you something is wrong and that light, company and alcoves help |
| 55 | Phantom sounds; a worse warning |
| 35 | Figures and phantom corpses. Speech sometimes swaps letters (say a few lines). |
| 15 | Visions of the past near role spots, **phantom items** (about 1 in 5 effect ticks), and other roles' memories as text |

- [ ] Each step down prints its tier message once.
- [ ] Set coherence back to 100: "Your head clears" prints.
- [ ] Each memory waits for the previous one: no text is drawn on top of other text.
- [ ] Entering an alcove clears active hallucinations.
- [ ] **Coherence: freeze player** stops your drain. Turn the freeze off again.

### 9. Threats (GM menu)

- [ ] Say a few distinctive lines in character first, so the copy has your speech to repeat.
- [ ] **Spawn corrupted copy** of yourself, unarmed. Check that:
  - [ ] It wears your face and is **clothed** in a B-0x jumpsuit.
  - [ ] It walks (it cannot run), wanders when it has no target, and repeats lines you said.
  - [ ] When it comes into view, one of the four threat themes, picked at random, fades in over about 1.5 s. A later encounter can pick a different one. Kill it, step into an alcove, or get
    out of sight: about 8 s later the theme fades out over about 4 s. During a surge, hostile Joes start it too.
  - [ ] The readout shows -2 per 10 s while it's in view.
  - [ ] Stand inside an alcove while it chases you: it **cannot step onto the door tile**, so the door can close. It
    gives up and wanders off instead of standing in the doorway.
- [ ] Kill it with ordinary damage: it **gets back up** after 3–5 minutes.
- [ ] Kill a second copy and burn it, or destroy its head: it stays down.
- [ ] Spawn an **armed** copy: it draws and **shoots** the revolver at you from range (this was broken: it never fired), and you lose 5 coherence per hit of 10 or more. After 6 shots it has no reload and falls back to melee.
- [ ] **Hum surge:**
  - [ ] Your radio jumps to 147.3, and you lose 15 coherence. The dial gives no warmer/colder feedback while locked.
  - [ ] About half the lights flicker.
  - [ ] Joes turn hostile and speak their combat lines.
  - [ ] After 60 s everything returns to normal and your radio goes back to its old frequency.
- [ ] **Hum echo**, **Speak through the Hum**, **PA announcement** (try a preset, then write your own) and
  **Hallucinate**: each one works.
- [ ] **Spawn Working Joe** at your position: it walks and wanders.
- [ ] Medic only: use the **field medkit** on yourself after taking damage. It heals, and the use count goes down.

### 10. The lift

- [ ] Put the 3 fuses in the panel `(82, 79)`. It counts "N of 3", and the third gives the admin message "The bore lift is
  powered".
- [ ] Pull the lever `(80, 79)` with **nobody in the lift square** `(78..82, 74..78)`. Expect "Nobody is standing in
  the lift": the lift is **not** used up.
- [ ] From inside the square:
  - [ ] The screen goes black **before** you move: you never see yourself back on the top floor.
  - [ ] Lift sounds play, then your role's lift memory (or the bore memory), then the cage door opens.
  - [ ] You stand **inside the lift car** at the landing: grid floor, warning stripes, and the car's locked lever
    `(187, 30)`, which says the cable drum was cut.
  - [ ] You can move again as soon as the scene ends. No long stun.
- [ ] The admin message gives the rider count. Act 3 starts, and your coherence is capped at 70.
- [ ] The upstairs lever then says it is locked down.
- [ ] Optional: **Send to descent** with "One player" works.

### 11. The descent and the wrong station

- [ ] Landing room `(180..194, 20..32)`: Driller Pia Lund's body beside the lift car `(182, 29)`.
  - [ ] If your lift ride showed the bore memory, it does **not** play again here. If it showed a role memory, the bore
    memory plays once near `(187, 31)`.
- [ ] Ice cave down to the habitation corridor door `(200, 65)`.
- [ ] The corridor `(201..232, 64..66)` is a plain corridor now: **no loop**.
- [ ] **Per-role room text:** walking into each room shows one line once, and not again if you re-enter:

  | Room | Door | Check |
  |---|---|---|
  | Hub copy | `(210, 63)` | Its lever says "Far below you, something pulls a lever back" and does not move you |
  | Cradle copy | `(225, 63)` or `(217, 56)` | 7 open **B-08** cradles; the schedule paper at `(229, 57)` |
  | Kitchen | `(210, 67)` | Floor changes along a diagonal, sink mid-floor, window onto rock |
  | Ward | `(217, 74)` | Carpet strip, chairs facing the wall; **no** east door |
  | Schoolroom | `(210, 80)` | Drawings on every desk, back row facing the wrong way; a pen on the teacher's desk `(212, 88)` |
  | Quarters | `(226, 81)` or `(217, 86)` | Morgue tray beside the bunk |
  | Chapel | `(226, 90)` | Pews facing the altar on the east wall; "the names" at `(233, 99)` with **no** `<br>` tags |

- [ ] Earlier-batch corpses with your face are in the ward, the hub copy and the chapel.

### 12. The void (point of no return)

- [ ] From the schoolroom, take the north maintenance door `(210, 90)`.
- [ ] Walk north. On the third step `(y = 93)` you are moved without notice into an identical stretch with **no door
  behind it**. An admin message says you crossed and cannot go back.
  - [ ] Turn round: there is no way back to the schoolroom.
  - [ ] If you were pulling something, it came with you.
- [ ] The void cutscene plays once, two steps further on `(y = 95)`.
- [ ] The Hum plays while you're in the void.
- [ ] **Void echoes:** every 6–11 s you hear, distorted, either the log you recorded in phase 3 or a line you said
  aloud earlier.
- [ ] **GM Menu → Place missing quartermaster in the void:**
  - [ ] Before you press it, the void has **no chair** in it.
  - [ ] A figure in a B-07 jumpsuit appears at about `(210, 113)`, in a chair that appears with them.
  - [ ] It mutters lines every 12–25 s while you're within 7 tiles.
- [ ] Walk the void north to the Hollow. There's no note at the mouth any more, just the lightstick trail.

### 13. The Hollow

- [ ] The Hum plays inside the Hollow.
- [ ] Red lightsticks lead from the entrance to the cavity, a black pit at about `(204, 135)`.
- [ ] Examining the cavity gives its description. Six batch corpses kneel around it, all with your face.
- [ ] Ice crystals are spread around, and every part of the cave can still be reached.
- [ ] **Your original** is on the north wall under translucent ice named "ice (Your Name)". Only your role's spot is
  filled.
  - [ ] Examine it: your name is scratched into the ice, and "they are breathing".
  - [ ] The body under the ice is tinted blue and asleep.
- [ ] Click the ice: the merge memory plays.
  - [ ] Admin messages say "1 of 1 living imprints", then "the Return ending is ready".
  - [ ] Clicking again does nothing new.
- [ ] Admin-spawn `/obj/structure/imprint_ice_shell` with `original_name` set to another name and click it:
  "It does not open its eyes for you."

### 14. Return ending

- [ ] **GM Menu → End op → Return**:
  - [ ] It asks for confirmation.
  - [ ] Black screen and stun, then three text cards.
  - [ ] `double_back_cicada_sirens.ogg` starts with the black screen, and no threat theme or random station sound plays
    over it. It keeps playing past the round end. Every ending does this; check it in rounds 2–4 too.
  - [ ] The epilogue lists your name.
- [ ] The round ends about 45 s later.
- [ ] Finally, check the whole round's `runtime.log`.

---

## Round 2: breaking, then Batch 8

Use **Send to descent** or Jump to Coordinate to skip ahead as needed.

- [ ] **Late join:** as a second client, or after observing, ??? must **not** be offered in the late-join list.
- [ ] **Medic** (reroll or force the role), or carry the spare stabiliser from `(54, 82)`. Hold a stabiliser in hand.
- [ ] **Coherence: set → 0:**
  - [ ] "You can hear it clearly now", a fullscreen effect, you drop your held items and scream.
  - [ ] The admin message says you have 10 s.
- [ ] Pick the stabiliser back up and inject yourself within 10 s:
  - [ ] "The noise recedes".
  - [ ] Coherence goes back to 15 and the overlay clears.
  - [ ] The used injector is renamed "used ...", and its sprite shows an empty window and a bare needle.
- [ ] **Coherence: set → 0** again and let the 10 s run out:
  - [ ] You become a ghost.
  - [ ] Your body turns hostile under AI control (corrupted faction), walks, and wanders when it has no target.
  - [ ] The ghost gets **Speak through the noise** and the suggest verb, and both work.
- [ ] **Break control:** revoke, then re-grant the Hum voice to your ghost.
- [ ] **End op → Batch 8**: the "The cradles hum." and "B-08" cards play, and the round ends.

## Round 3: Silence

- [ ] Get any weapon, such as the revolver, or the shotgun from security `(90, 57)`.
- [ ] Fetch the maintenance jack from the workshop `(130, 46)` and force the array chamber door `(80, 35)`.
- [ ] Attack the array until it breaks (400 health). Its sprite goes dark and cracked, its blue light goes out, the
  admin message gives the Silence notice, and the cradle glow goes out.
- [ ] **End op → Silence**: the Hum cuts out (test while tuned to 147.3), the cards play, and the round ends.

## Round 4: Broadcast

- [ ] Open comms with the tape code. Click the comms array `(123, 86)`: the warning dialog, then a handset text box.
  The admin message quotes your call.
- [ ] Clicking it again says the distress call was already sent.
- [ ] **End op → Broadcast**:
  - [ ] The cards play.
  - [ ] With the distress sound (placeholder), the ending song fades out over about 6 s while `the_hum.ogg` fades
    in. They cross; the two never play at full volume together.
  - [ ] When the round ends, the Hum keeps playing (it isn't cut off), and the ending song is gone.
  - [ ] The round ends.

---

## Things a solo test cannot cover

- **Ally recovery:** the +0.5 per tick for standing near another conscious player below 60 coherence.
- **Witnesses:** the -20 for seeing another player break.
- **Seven players:** the reserve quartermaster cradle opening for a seventh player. This needs 7 clients.
- **Role variety in one round:** batch corpses and copies wearing *different* players' faces, and the other originals
  in the Hollow.
- **Return for broken players:** broken players coming back as frail originals in the Return ending. This needs a
  second client who breaks first.
- **Two people at the void crossing:** check with a second client that someone pulled across arrives beside the
  puller, and that the one left behind cannot follow without crossing too.
