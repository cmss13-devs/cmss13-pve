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
2. **Server tab → M: Change Ground Map → Kessler Deep**, then restart the round.
3. **Admin panel → Change Game Mode → Imprint**, before the round starts.
4. Ready up as **???** and start the round.

- [ ] The map loads without "failed to load" errors.
- [ ] `runtime.log` has nothing from `code/modules/imprint/` (stock errors such as `current_map` are not ours).

---

## Round 1: the full route

### 1. Waking up (cradle hall, lab)

- [ ] The cold open plays with **your role's memory** (not "an ordinary morning"), then "Then nothing. Then cold."
- [ ] The reveal ("B-07 / The blood is white") does **not** play.
- [ ] You are in a cradle at y=33 or y=39 in the cradle hall `(68..92, 30..47)`, not on a bare floor marker.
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

- [ ] Examining the badge shows *PRINT LOT B-07* on the back.
- [ ] The hall is dark, but the cradles glow faint blue, and a **red light** marks the lab breaker at `(90, 31)`.
- [ ] Open **Imprint: Coherence Readout**: your row shows 100, the act cap is 100, and the tier is "clear".
- [ ] Stand in the dark for 30 s: the readout's last change shows -1 per 10 s.
- [ ] Pull the lab breaker (3 s): the lab lights come on and the red light goes out.
- [ ] Walk over `(78, 36)`: the "anyone_cradle" memory plays once, and doesn't play again if you cross it a second time.
- [ ] The reserve cradle at `(79, 39)` is already open and empty (no seventh player).
- [ ] The resonance array is at `(87, 44)`. Examine it, but **do not attack it this round**.
- [ ] **Working Joes** wander about and do not attack. Examine one.
- [ ] **Batch corpses** lie around the lab and wear **your** face, in B-01 to B-06 jumpsuits.

### 2. The observation booth and the lab door

- [ ] The booth door `(93, 43)` opens with your badge (this tests the access fix).
- [ ] **Not** the administrator: the **spare master keycard** is on the east table at `(101, 37)`, and an admin message
      says it was placed.
- [ ] **Administrator:** no spare is there.
- [ ] The cradle schedule paper at `(101, 39)` reads correctly.
- [ ] Lab door `(80, 49)`: the first swipe fails ("The reader blinks red"), and the second swipe opens it.
- [ ] Hit yourself once (or have a Joe hit you during a surge later): about 3 s later the **reveal** plays once.
  The chat says "The blood is white", and the readout shows -5 for a hit of 10 or more.

### 3. Safe alcove (lab alcove, `(73..77, 54..58)`)

- [ ] Inside, the warm amber lamp is lit and the safe-room loop plays (placeholder sound).
- [ ] The readout shows +2 per 10 s inside, and drain stops.
- [ ] Shared locker: put an item in, close it, and check that it appears in another alcove's locker later.
- [ ] Recording terminal: click it and leave a log. Chat confirms "LOG SAVED".

### 4. Hub and security (hub `(69..91, 65..87)`)

- [ ] The hub's four doors open. The lift console `(80, 81)` says there is no power.
- [ ] The fuse panel `(84, 80)` says 0 of 3 when examined.
- [ ] **Security office:** the lockdown card at `(88, 61)` shows a 4-digit medical code.
  - [ ] The code is different in round 2.
  - [ ] Shotgun `(89, 61)` and ammo `(92, 54)`.
  - [ ] As the security officer, the memory trigger at `(85, 58)` fires.

### 5. Medical wing (keypad `(57, 76)`)

- [ ] A wrong code is refused. The code from the card opens the door.
- [ ] The medical breaker `(55, 77)` shows red, and turns the wing's lights on when pulled.
- [ ] As the medic, the memory trigger at `(42..43, 81)` fires.
- [ ] Spare stabiliser at `(55, 82)`.
- [ ] **Morgue intercom** `(25, 69)`: tune the radio to **145.7**.
  - [ ] Exact frequency and close by: clear lines.
  - [ ] One step off (145.5 or 145.9): every other word.
  - [ ] Further off, or more than 7 tiles away: static.
- [ ] **Cold store:** a fuse is on the rack at `(27, 63)`. Take it.
- [ ] 50% chance your own corpse is at `(20, 61)` or `(24, 61)`, killed by a gunshot wound. Restart the round to
  see the other outcome.
- [ ] **Print bay** `(20..28, 79..90)`: two B-06 cradles. The Joe spawn is at `(24, 84)`.
- [ ] Unloaded flamer at `(34, 66)`, for the corrupted copy test in phase 9.
- [ ] Medical alcove `(44..48, 67..71)`: the shared locker holds the item from phase 3.

### 6. Engineering, then habitation

- [ ] The engineering link door `(104, 51)` opens with your badge.
- [ ] Generator room: pull the **engineering breaker** `(116, 47)`, then the **habitation breaker** `(117, 47)`.
  The habitation breaker should unbolt the habitation door.
- [ ] Flamer tank at `(106, 64)`.
- [ ] Engineering alcove `(106..110, 54..58)`.
- [ ] The habitation door `(80, 96)` was bolted before the breaker, and opens afterwards.
- [ ] As the quartermaster, the stores memory at `(95, 117)` fires (only if you were dealt that role).
- [ ] **Administrator's quarters:** a fuse is at `(102, 142)`.
- [ ] **Tape deck** `(103, 142)` on **144.7**: it reads out the comms code digit by digit. Note the code.
- [ ] As the administrator, the memory trigger at `(104, 139..140)` fires.
- [ ] Habitation alcove `(103..107, 115..119)`.

### 7. Comms (keypad `(105, 76)`)

- [ ] The code from the tape opens the door. The comms breaker is at `(107, 77)`.
- [ ] **Broadcast room:** a fuse is at `(113, 86)`.
- [ ] Desk broadcaster `(114, 86)` on **148.1**.
- [ ] As the comms officer, the memory trigger at `(110..111, 84)` fires.
- [ ] Comms array `(137, 89)`: examine only. **Do not use it this round.**
- [ ] Comms alcove `(112..116, 69..73)`.
- [ ] Tune to the Hum on **147.3**: the Hum loop plays (placeholder), and the readout shows -3 per 10 s. Tune away and
  it stops.

### 8. Coherence tiers

Use **GM Menu → Coherence: set**, then wait about a minute outside an alcove at each step:

| Set to | Expect |
|---|---|
| 75 | Screen grain overlay |
| 55 | Phantom sounds |
| 35 | Figures and phantom corpses. Speech sometimes swaps letters (say a few lines). |
| 15 | Visions of the past near role spots, phantom items, and other roles' memories as text |

- [ ] Each memory waits for the previous one: no text is drawn on top of other text.
- [ ] Entering an alcove clears active hallucinations.
- [ ] Set coherence back to 100 when done.
- [ ] **Coherence: freeze player** stops your drain. Turn the freeze off again.

### 9. Threats (GM menu)

- [ ] Say a few distinctive lines in character first, so the copy has your speech to repeat.
- [ ] **Spawn corrupted copy** of yourself, unarmed. Check that:
  - [ ] It wears your face and a B-0x jumpsuit.
  - [ ] It repeats lines you said.
  - [ ] The readout shows -2 per 10 s while it's in view.
  - [ ] It **cannot step into an alcove**. Stand inside one while it chases you.
- [ ] Kill it with ordinary damage: it **gets back up** after 3–5 minutes.
- [ ] Kill a second copy and burn it, or destroy its head: it stays down.
- [ ] Spawn an **armed** copy: it shoots, and you lose 5 coherence per hit of 10 or more.
- [ ] **Hum surge:**
  - [ ] Your radio jumps to 147.3, and you lose 15 coherence.
  - [ ] About half the lights flicker.
  - [ ] Joes turn hostile and speak their combat lines.
  - [ ] After 60 s everything returns to normal and your radio goes back to its old frequency.
- [ ] **Hum echo**, **Speak through the Hum**, **PA announcement** (try a preset, then write your own) and
  **Hallucinate**: each one works.
- [ ] **Spawn Working Joe** at your position.
- [ ] Medic only: use the **field medkit** on yourself after taking damage. It heals, and the use count goes down.

### 10. The lift

- [ ] Put the 3 fuses in the panel `(84, 80)`. It counts "N of 3", and the third gives the admin message "The bore lift is
  powered".
- [ ] Pull the lever `(80, 81)` with **nobody in the lift square** `(78..82, 76..80)`. Expect "Nobody is standing in
  the lift": the lift is **not** used up.
- [ ] From inside the square: the "Down." cutscene plays with your role's lift memory. You land near `(187, 26)`.
- [ ] The admin message gives the rider count. Act 3 starts, and your coherence is capped at 70.
- [ ] The lever then says it is locked down.
- [ ] Optional: **Send to descent** with "One player" works (it only matters if you were left upstairs).

### 11. The descent and the wrong station

- [ ] Landing room `(180..194, 20..32)`: the "anyone_bore" memory fires at `(187, 30)`. Lightsticks and ore boxes are there.
- [ ] Ice cave down to the habitation corridor door `(200, 65)`.
- [ ] **Looping corridor `(201..232, 64..66)`:**
  - [ ] Walking east past x=206 sends you back to `(202, 65)` twice.
  - [ ] The first message is "longer than it looked", the second is "walked it 3 times".
  - [ ] The third walk lets you through.
  - [ ] The note at `(204, 64)` reads correctly.
- [ ] **Per-role room text:** walking into each room shows one line once, and not again if you re-enter:

  | Room | Door | Check |
  |---|---|---|
  | Hub copy | `(210, 63)` | Its lever says "Far below you, something pulls a lever back" and does not move you |
  | Cradle copy | `(225, 63)` or `(217, 56)` | 7 open **B-08** cradles; the schedule paper at `(229, 57)` |
  | Kitchen | `(210, 67)` | Floor changes along a diagonal, sink mid-floor, window onto rock |
  | Ward | `(217, 74)` | Carpet strip, chairs facing the wall; the east door `(231, 75)` opens onto rock |
  | Schoolroom | `(210, 80)` | Drawings on every desk, back row facing the wrong way |
  | Quarters | `(226, 81)` or `(217, 86)` | Morgue tray beside the bunk |
  | Chapel | `(226, 90)` | Pews facing the altar on the east wall; "the names" paper at `(233, 99)` |

- [ ] Earlier-batch corpses with your face are in the ward, the hub copy and the chapel.

### 12. The void

- [ ] From the schoolroom, take the north maintenance door `(210, 90)`.
- [ ] The void cutscene plays once at `(209..211, 92)`.
- [ ] The Hum plays while you're in the void and stops when you leave.
- [ ] **GM Menu → Place missing quartermaster in the void:**
  - [ ] A figure in a B-07 jumpsuit sits in a chair at `(212, 116)`.
  - [ ] It mutters lines every 12–25 s while you're within 7 tiles.
- [ ] Walk the void north to the Hollow `(212, 125)`.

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
  - [ ] The epilogue lists your name.
- [ ] The round ends about 45 s later.
- [ ] Finally, check the whole round's `runtime.log`.

---

## Round 2: breaking, then Batch 8

Use **Send to descent** or Jump to Coordinate to skip ahead as needed.

- [ ] **Late join:** as a second client, or after observing, ??? must **not** be offered in the late-join list.
- [ ] **Medic** (reroll or force the role), or carry the spare stabiliser from `(55, 82)`. Hold a stabiliser in hand.
- [ ] **Coherence: set → 0:**
  - [ ] "You can hear it clearly now", a fullscreen effect, you drop your held items and scream.
  - [ ] The admin message says you have 10 s.
- [ ] Pick the stabiliser back up and inject yourself within 10 s:
  - [ ] "The noise recedes".
  - [ ] Coherence goes back to 15 and the overlay clears.
  - [ ] The used injector is renamed "used ...".
- [ ] **Coherence: set → 0** again and let the 10 s run out:
  - [ ] You become a ghost.
  - [ ] Your body turns hostile under AI control (corrupted faction).
  - [ ] The ghost gets **Speak through the Hum** and the suggest verb, and both work.
- [ ] **Break control:** revoke, then re-grant the Hum voice to your ghost.
- [ ] **End op → Batch 8**: the "The cradles hum." and "B-08" cards play, and the round ends.

## Round 3: Silence

- [ ] Get any weapon, such as the revolver, or a shotgun from security `(89, 61)` with ammo `(92, 54)`.
- [ ] Attack the resonance array `(87, 44)` until it breaks (400 health). The admin message gives the Silence notice.
- [ ] **End op → Silence**: the Hum cuts out (test while tuned to 147.3), the cards play, and the round ends.

## Round 4: Broadcast

- [ ] Open comms with the tape code. Click the comms array `(137, 89)`: a confirm prompt, then a handset text box.
  The admin message quotes your call.
- [ ] Clicking it again says the distress call was already sent.
- [ ] **End op → Broadcast**:
  - [ ] The cards play.
  - [ ] The distress sound plays with the Hum underneath (both placeholders).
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
