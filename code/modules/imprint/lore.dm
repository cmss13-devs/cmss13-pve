// Documents for Kessler Deep. Each one keeps the clue it exists for, and around it, enough of the station's story
// that players can say afterwards what happened here, what the Hum is, and what they are.
//
// The story, for reference (GM knowledge; players get it in pieces):
//  - Kessler Deep was a Seegson ice-drilling and research station. Its crew were scanned monthly for the Imprint
//    Continuity Programme, so cheap synthetic bodies could carry their skills if they were lost.
//  - Day 0: the bore broke into a warm cavity at 2,041 m. A tone appeared on 147.3: the Hum. It copies patterns
//    (minds, voices, recordings, radio) and plays them back rearranged. It wants to leave the moon.
//  - Day 3: the monthly scan ran. Every scan now carries the Hum.
//  - Days 5 to 8: the crew stop sleeping, hum, remember things that never happened to them. Security shoots two
//    people. Security locks the station down and pulls the three lift fuses so nobody can go down.
//  - Day 9: the crew walk down the bore's service stair anyway. They are in the Hollow, frozen and dreaming.
//  - Forty years later the cradle hall starts printing again, from the Day 3 scans, with nobody to stop it.
//    Batches 1 to 6 broke. The players are batch 7.

/obj/item/paper/imprint
	name = "paper"

// ---------------------------------------------------------------------------
// The lab

/obj/item/paper/imprint/print_log
	name = "automated print log"
	info = {"<center><b>SEEGSON IMPRINT CONTINUITY PROGRAMME</b><br>CRADLE HALL A: AUTOMATED PRINT LOG</center><hr>
<b>Status:</b> UNATTENDED OPERATION. No staff have acknowledged this console in 14,602 days.<br>
<b>Template source:</b> monthly scan, DAY 3 (most recent on file).<br>
<b>Template integrity:</b> <font color='red'>WARNING. FOREIGN PATTERN PRESENT IN ALL TEMPLATES.</font> Acknowledge to halt printing. <i>(No acknowledgement received. Printing resumed automatically.)</i><br><br>
<b>LOT B-01.</b> Printed. Coherence at wake: 100. Coherence at 26 hours: 0. Disposition: LOST.<br>
<b>LOT B-02.</b> Printed. Coherence at wake: 100. Coherence at 31 hours: 0. Disposition: LOST.<br>
<b>LOT B-03.</b> Printed. Coherence at wake: 100. Coherence at 19 hours: 0. Disposition: LOST.<br>
<b>LOT B-04.</b> Printed. Coherence at wake: 100. Coherence at 40 hours: 0. Disposition: LOST.<br>
<b>LOT B-05.</b> Printed. Coherence at wake: 100. Coherence at 22 hours: 0. Disposition: LOST.<br>
<b>LOT B-06.</b> Printed. Coherence at wake: 71. Coherence at 2 hours: 0. Disposition: LOST IN CRADLE.<br>
<b>LOT B-07.</b> Printed TODAY. Seven cradles. One cradle opened early (see maintenance log).<br><br>
<b>Note:</b> a LOST imprint does not stop moving. It stops being the person it was printed from.<br>
<b>Note:</b> printing will continue until a lot remains coherent, or until the resonance array is shut down.<hr>
<i>Pinned under the clip, on a scrap of cardboard, in pencil:</i> it isn't printing them for us."}

/obj/item/paper/imprint/coherence_guidance
	name = "staff guidance sheet 4: coherence"
	info = {"<center><b>IMPRINT CONTINUITY PROGRAMME</b><br>STAFF GUIDANCE SHEET 4: COHERENCE</center><hr>
An imprint is a synthetic body carrying a scan of a staff member: their memories, habits and skills. A printed imprint
believes it is that staff member. This is intended. Do not correct it unless instructed.<br><br>
<b>Coherence</b> is how well the imprint holds on to its scan. An imprint at full coherence is indistinguishable from
its original. As coherence falls, the scan frays.<br><br>
<b>Coherence falls:</b><ul>
<li>in darkness. Keep imprints in lit areas.</li>
<li>in isolation. Imprints hold together better in company.</li>
<li>near damaged or incoherent imprints.</li>
<li>when the imprint is injured.</li></ul>
<b>Coherence recovers:</b><ul>
<li>in the shielded rest alcoves (copper-lined, signal-quiet, amber light). One in every wing.</li>
<li>slowly, in good light and good company.</li>
<li>with a cognitive stabiliser (medical stores). Administer at onset.</li></ul>
<b>Signs of falling coherence, in order:</b> a grain or static at the edge of vision; hearing things; seeing people
who are not there; seeing a room as it used to be; holding things that are not there; memories that belong to
someone else.<br><br>
<b>At zero</b> the scan is gone. What remains is not your colleague, and will not respond to their name. Restrain it.
Do not let it near the cradles.<hr>
<i>Added in red pen, later, in a hurry:</i><br>
<b>ADDENDUM, DAY 6.</b> Coherence also falls when listening to the tone on <b>147.3</b>. Do not tune to it. Do not let
the imprints tune to it. If anybody, imprint or not, hears it clearly, get them to an alcove. The alcoves are the
only rooms it cannot reach."}

/obj/item/paper/imprint/continuity_memo
	name = "memo: monthly scans"
	info = {"<b>FROM:</b> Seegson Resource Division, Personnel<br><b>TO:</b> All staff, Kessler Deep<br><b>RE:</b> Imprint Continuity Programme, monthly scans<hr>
A reminder that the monthly continuity scan is a condition of your posting and attracts a hazard bonus of 6%.<br><br>
The scan takes eleven minutes. It is painless. You will be asked to lie still in a cradle and think about an ordinary
morning. Your scan is stored in the cradle hall's archive and overwrites the previous month's.<br><br>
In the unlikely event of loss of staff, Seegson may print an imprint from your most recent scan to complete your
duties until a replacement is posted. Your imprint will be you in every way that matters to the company.<br><br>
Questions about the programme should be directed to the Station Administrator.<hr>
<i>Someone has circled "most recent scan" and written beside it:</i> the Day 3 one. God help us, it's the Day 3 one."}

/obj/item/paper/imprint/maintenance_log
	name = "maintenance unit log"
	info = {"<center><b>WORKING JOE MAINTENANCE LOG</b><br>UNIT WJ-4, CRADLE HALL</center><hr>
Lot B-01 left the cradle hall at 06:12. B-01 was asked to report to its supervisor. B-01 did not report.<br><br>
Lot B-02 was located in Habitation. B-02 was humming. B-02 did not respond to instruction. B-02 was escorted to the
morgue for storage. B-02 got up.<br><br>
Lot B-03 was located in Habitation. B-03 has been returned to the cradle hall for recycling in eleven pieces.
Recycling is not available.<br><br>
Lot B-05 attempted to use the long-range transmitter. The transmitter was unpowered at the time. Order has been
restored.<br><br>
Lot B-06 did not leave its cradles. Lot B-06 is still in the print bay.<br><br>
Lot B-07: one cradle (B-07/7) opened early. Its occupant walked out of the hall at 04:51 and did not take a radio.
Wet footprints have been mopped. Wet footprints have been mopped. Wet footprints have been mopped.<br><br>
It is a pleasure to have staff again. Please remain calm."}

// ---------------------------------------------------------------------------
// The hub and the lift

/obj/item/paper/imprint/lockdown_fuse_order
	name = "lockdown order 7-B"
	info = {"<center><b>KESSLER DEEP SECURITY</b><br>LOCKDOWN ORDER 7-B</center><hr>
By order of station security, effective immediately, the bore lift is <b>closed</b>.<br><br>
Its three main fuses have been pulled and are held in three separate wings, so that no single person can restart
the lift alone:<ul>
<li><b>Fuse A:</b> Medical. Morgue cold store, with the medic.</li>
<li><b>Fuse B:</b> Habitation. The Administrator's quarters.</li>
<li><b>Fuse C:</b> Communications. The broadcast desk.</li></ul>
Medical is under lockdown (override code: security office). Habitation's door motors are off at the engineering
breakers. Comms has locked itself in again; the Administrator has the code.<br><br>
Nobody is to go down the bore. Not to look. Not to listen. Not because it asked.<hr>
<i>Under it, in different handwriting, day 9:</i> They went down the service stair instead. All of them. The stair iced
over behind the last one. If you need the lift, you will need all three."}

// ---------------------------------------------------------------------------
// Security

/obj/item/paper/imprint/incident_report
	name = "security incident report"
	info = {"<center><b>KESSLER DEEP SECURITY: INCIDENT REPORT</b><br>DAY 7</center><hr>
<b>Summary:</b> two crew members shot dead in the Habitation corridor during the evening meal.<br><br>
<b>Background:</b> since Day 5 most of the crew have stopped sleeping. They hum the same note as the tone on the comms
band. Several describe memories that are not theirs: childhoods on worlds they have never been to, conversations that
did not happen, and each other's lives. Arguments about what happened and when have become violent.<br><br>
<b>Incident:</b> at approximately 19:40, a crew member advanced on the security officer with a length of pipe. The
officer gave two verbal warnings and fired. A second crew member, unarmed, was struck by the second round.<br><br>
<b>Witness statements:</b> the officer states that the first man was armed and did not stop. The Administrator states
that the man was her husband, that he had his hands up, and that he was saying her name. Both statements were made
under oath. Both witnesses are certain. <i>Neither of them was in the corridor at 19:40, according to the door logs.</i><br><br>
<b>Action:</b> station placed under lockdown order 7-B. Lift closed. Medical sealed. Bodies to the morgue cold store.<hr>
<i>Pencil, at the bottom:</i> I keep remembering it differently. Every time I tell it, it's someone else holding the gun."}

// ---------------------------------------------------------------------------
// Medical

/obj/item/paper/imprint/triage_note
	name = "medic's triage log"
	info = {"<b>Infirmary log, Kessler Deep.</b><hr>
<b>Day 5.</b> Three in with insomnia. Wrote 'stress'. Drilling schedule is brutal and nobody has had a day off in a month.<br><br>
<b>Day 6.</b> Twelve beds, twelve patients. None of them will close their eyes. All of them are humming the same note,
the one from the comms band. Blood work is normal. Brain activity is not: it is synchronised. Twelve people, one
rhythm, like a single recording played through twelve speakers.<br><br>
<b>Day 7.</b> Two gunshot in from Habitation. Both dead on arrival. Moved to the cold store. Security has sealed the
wing and put the override on a card in their office. Fine. I wasn't going anywhere.<br><br>
<b>Day 8.</b> The patients have started telling me about my own childhood. Details I never told anyone. They say the
note told them. They say it learns everyone it listens to, and it has been listening to all of us, through the radios,
through the walls, through the scans. They say it is lonely down there, and it wants to come up and see us. They say
this kindly.<br><br>
<b>Day 8, later.</b> Only the copper-lined alcoves are quiet. I sleep in the one by surgery. Twenty minutes at a time.<hr>
<i>Last line, shaky:</i> If we are scanned again, the scans will be full of it. Do not print anyone from the Day 3 scan."}

/obj/item/paper/imprint/quarantine_notice
	name = "quarantine notice"
	info = {"<center><font color='red'><b>QUARANTINE. DO NOT ENTER.</b></font></center><hr>
Patient has been humming for four days without stopping to breathe. Patient does not need to breathe.<br><br>
Patient is not the patient. The patient's scan was printed into a cradle body on Day 6 as a <i>test</i>, against my
advice, because head office wanted to know whether the imprints carried it too.<br><br>
They do.<br><br>
Keep the door shut. It is polite and it will ask to be let out. It uses my voice to do it."}

/obj/item/paper/imprint/burn_note
	name = "crumpled note"
	info = {"If the copies come back, <b>burn them</b>, or take the head off. Bullets only put them to sleep for a few minutes,
and then they sit up and finish their sentence like nothing happened.<br><br>
There's a flamer in surgery. One tank. Don't waste it on the Joes; the Joes only get nasty when the radios scream."}

/obj/item/paper/imprint/morgue_tags
	name = "morgue tag ledger"
	info = {"<b>Cold store, Kessler Deep.</b><hr>
Drawer 1: empty.<br>Drawer 2: gunshot, Habitation corridor, Day 7. Name withheld pending inquiry.<br>
Drawer 3: gunshot, Habitation corridor, Day 7. Name withheld pending inquiry.<br>
Drawer 4: spare lift fuse (security order 7-B), behind the toe tags. <i>Do not tell anyone.</i><hr>
They are not dead the way people are dead. Their eyes move under the lids. The tone is louder in here, not quieter,
as if it is listening to them dream."}

// ---------------------------------------------------------------------------
// Habitation

/obj/item/paper/imprint/drilling_order
	name = "drilling order"
	info = {"<b>FROM:</b> Seegson Resource Division<br><b>TO:</b> Station Administrator, Kessler Deep<br><b>RE:</b> Bore 4, cavity at 2,041 m<hr>
We have reviewed your report of a warm cavity below Bore 4 and the associated tone on the comms band.<br><br>
<b>Continue drilling.</b> The cavity is the asset. The resonance readings alone justify the station's budget for the
next decade. Under no circumstances is the tone to be reported off-world on an open channel.<br><br>
Crew welfare concerns are noted. Sleep disturbance is a known effect of long postings. The hazard bonus will be
increased to 9%.<br><br>
Signed for the Division.<hr>
<i>Countersigned beneath, in a different pen, by the Station Administrator. The signature is very steady.</i>"}

/obj/item/paper/imprint/admin_note
	name = "note in the administrator's hand"
	info = {"I said yes. I keep saying yes.<br><br>
Head office wanted results. The cavity is warm and enormous and it sings, and every reading we sent up was worth
another year of funding. I told myself the crew were tired. I told myself the tone was the drill.<br><br>
Tonight my husband asked me what the tone is. I told him it was the drill. He looked at me as if he already knew it
was talking to him.<br><br>
The comms door code is on the tape deck. I left it on the tape so that I could not take it back."}

/obj/item/paper/imprint/family_letter
	name = "letter, unsent"
	info = {"Dear Mum,<br><br>
The station is fine. Dad works in the bore and Mum works in the office and I go to lessons on the screen. There is a
song in the pipes at night. It knows my name. It knows yours too, and Grandad's, and the dog's.<br><br>
It says it is very old and very lonely and it lives at the bottom of the hole. It says if we all go down and see it,
it will come up and see you.<br><br>
I said I would ask.<br><br>
Love from"}

// ---------------------------------------------------------------------------
// Comms

/obj/item/paper/imprint/operator_notes
	name = "operator's notes"
	info = {"<b>147.3.</b> Write it down so I stop listening to it.<hr>
<b>Day 0.</b> A carrier tone on 147.3, from below us. Nothing should be transmitting on 147.3. Nothing should be
transmitting from below us.<br><br>
<b>Day 2.</b> It isn't a carrier. It changes when we talk near a radio. It changed the moment I said my name.<br><br>
<b>Day 4.</b> Played it back slowed down. There are voices in it. They are ours: the morning briefing, the mess hall,
somebody crying in the showers. Rearranged. Like a child repeating words it doesn't understand yet.<br><br>
<b>Day 6.</b> It understands them now.<br><br>
<b>Day 8.</b> It asked me to send it home. I said this is not your home. It said: <i>not yet</i>. It wants the
long-range transmitter. Anything we send out goes on its carrier, mixed with it, to every receiver between here and
the core worlds. It would ride out on our voices.<br><br>
I've locked the transmitter to 147.3 so that nobody can pretend they didn't know. <b>Do not send a distress call.</b>
Nobody is coming who should come.<hr>
<i>Taped inside the cover:</i> the habitation tape deck plays on 144.7. The morgue intercom, last I heard, was on 145.7.
My own desk recorder is on 148.1. Stand close and sweep slowly."}

/obj/item/paper/imprint/transmitter_checklist
	name = "transmitter checklist"
	info = {"<b>LONG-RANGE TRANSMITTER: EMERGENCY USE</b><ol>
<li>Lift the handset.</li>
<li>Speak clearly. State the station and the nature of the emergency.</li>
<li>Replace the handset. The array will repeat your message on a loop until answered.</li></ol>
<i>Someone has added in pencil:</i><br>
4. It goes with you.<br>
5. Whatever you say, it says it too, underneath. Whoever hears you hears it.<br>
6. Don't."}

// ---------------------------------------------------------------------------
// Engineering

/obj/item/paper/imprint/core_log
	name = "core log"
	info = {"<b>BORE 4, CORE LOG.</b> Xenogeology.<hr>
Core 112: ice, 1,980 m. Core 113: ice, 2,001 m. Core 114: ice, 2,018 m. Core 115: ice, 2,030 m.<br>
Core 116, 2,041 m: the drill head came back warm. The core was warm. The core was <i>humming</i>, at the same pitch
as the tone on the comms band, and it kept humming for six hours in the sample fridge.<br><br>
Below 2,041 m: a cavity. Sonar says it is larger than the station. Thermal says it is warm. Sonar also says it echoes
our pings back a fraction of a second <i>before</i> we send them, which is impossible, so I have stopped sending them.<br><br>
Whatever is down there does not touch rock or ice. It touches patterns: sound, signals, the scans in the cradle hall,
the inside of your head. It copies. It plays back.<hr>
<i>Last entry:</i> I took the warmest sample home in my pocket. I don't know why. It felt rude to leave it."}

/obj/item/paper/imprint/breaker_labels
	name = "breaker panel labels"
	info = {"<b>ENGINEERING BREAKERS</b> (lockdown 7-B: all OFF)<hr>
<b>H:</b> Habitation door motors and lighting. <i>The Habitation wing will not open without it.</i><br>
<b>E:</b> Engineering lighting.<br>
<b>M, C:</b> Medical and Comms lighting are on breakers inside their own wings.<br><br>
Lift power comes from the fuse panel in the atrium, not from here. Do not waste your time."}

/obj/item/paper/imprint/inventory_slip
	name = "inventory slip"
	info = "Stores count, Day 4. Rations: forty years' worth, for twelve. Fuel: counted twice. The second count was different. Nobody has taken any."

// ---------------------------------------------------------------------------
// The descent

/obj/item/paper/imprint/the_names
	name = "the names"
	info = {"<i>A list, written on the back of a hymn sheet, in seven different hands.</i><hr>
We went down on the ninth day. This is so somebody remembers who we were.<br><br>
The Station Administrator, who said yes.<br>
The Field Medic, who kept the ward.<br>
The Maintenance Technician, who heard it first, in the pipes.<br>
The Security Officer, who fired.<br>
The Communications Operator, who wrote the number down.<br>
The Xenogeologist, who brought it up in a pocket.<br>
The Quartermaster, who went down first, and is still waiting for the rest of us.<hr>
If you are one of the copies, reading this: we are not dead. We are in the ice, past the dark, dreaming you. Find
your own face and put your hand on it. Then we'll both know which of us is real."}

/obj/item/paper/imprint/lesson
	name = "lesson"
	info = {"<b>Today's lesson: the song in the pipes.</b><br><br>
It is very old. It lives at the bottom of the hole, where it is warm.<br>
It is lonely. It has never had anyone to talk to, so it learns how to talk by listening to us.<br>
It can only travel on sound and on signals and in people's heads.<br>
It would like to come up and see us, and then it would like to go home with us.<br><br>
<i>Homework:</i> draw what is singing. <i>(Every drawing on the wall is a black circle.)</i>"}

/obj/item/paper/imprint/print_schedule_b08
	name = "print schedule"
	info = {"<b>PRINT LOT B-08</b><br>
Templates captured: 7 of 7. <i>Captured this morning, from B-07.</i><br>
Status: WAITING.<br><br>
Print begins when B-07 is no longer coherent."}

/obj/item/paper/imprint/hollow_note
	name = "note pinned to the ice"
	info = {"The ones who came down are here, past the dark. We are in the ice, and we are not dead, and we are not
alone in here.<br><br>
It is quieter in the ice. You'll see.<br><br>
<i>Somebody else has written underneath:</i> or break the machine upstairs and stay what you are. Or call for help
and take it with you. Or just sit down. Everybody gets to choose once."}
