// Defines for the Imprint operation (code/modules/imprint).

#define FACTION_IMPRINT "Kessler Deep Crew"
#define FACTION_IMPRINT_CORRUPTED "Corrupted Imprint"
#define FACTION_IMPRINT_JOES "Kessler Deep Maintenance"

#define JOB_IMPRINT "???"

#define SPECIES_IMPRINT "Imprint"

// Roles dealt by the ??? job. These are internal keys; players see the display names.
#define IMPRINT_ROLE_ADMIN "administrator"
#define IMPRINT_ROLE_MEDIC "medic"
#define IMPRINT_ROLE_TECH "tech"
#define IMPRINT_ROLE_SECURITY "security"
#define IMPRINT_ROLE_COMMS "comms"
#define IMPRINT_ROLE_GEOLOGIST "geologist"
#define IMPRINT_ROLE_QUARTERMASTER "quartermaster"

/// How often coherence is checked.
#define IMPRINT_TICK (10 SECONDS)

#define COHERENCE_MAX 100
#define COHERENCE_TIER_GRAIN 80
#define COHERENCE_TIER_SOUNDS 60
#define COHERENCE_TIER_FIGURES 40
#define COHERENCE_TIER_PAST 20

/// Seconds a breaking player has to be stabilised.
#define IMPRINT_BREAK_WINDOW (10 SECONDS)
/// Coherence a stabilised player is restored to.
#define IMPRINT_STABILISE_RESTORE 15

/// Minimum and maximum time before a killed corrupted imprint gets back up.
#define IMPRINT_RISE_MIN (3 MINUTES)
#define IMPRINT_RISE_MAX (5 MINUTES)

/// Distance (tiles) past which station band messages start to break up.
#define IMPRINT_RADIO_CLEAR_RANGE 30
/// Range (tiles) of a memory broadcaster.
#define IMPRINT_BROADCAST_RANGE 7
/// Length of a Hum surge.
#define IMPRINT_SURGE_LENGTH (60 SECONDS)

#define IMPRINT_SOUND_CHANNEL_HUM 1010
#define IMPRINT_SOUND_CHANNEL_SAFE 1011
#define IMPRINT_SOUND_CHANNEL_CUTSCENE 1012

// Audio. The distress call is still a stock placeholder.
#define IMPRINT_SOUND_HUM 'sound/ambience/the_hum_2.ogg'
#define IMPRINT_SOUND_DISTRESS 'sound/ambience/signal.ogg'
#define IMPRINT_SOUND_SAFE_ROOM 'sound/imprint/safe_room_cicada_sirens.ogg'
/// Plays once under every ending cutscene.
#define IMPRINT_SOUND_ENDING 'sound/imprint/double_back_cicada_sirens.ogg'
#define IMPRINT_SOUND_CHANNEL_ENDING 1014
#define IMPRINT_ENDING_SONG_VOLUME 70
/// Broadcast ending: how long the ending song takes to give way to the low note.
#define IMPRINT_ENDING_CROSSFADE (6 SECONDS)
#define IMPRINT_ENDING_HUM_VOLUME 50
// Entry themes: played once per player, the first time they step into certain areas.
#define IMPRINT_SOUND_CHANNEL_THEME 1015
#define IMPRINT_SOUND_THEME_HUB 'sound/imprint/liminality_1000_eyes.ogg'
#define IMPRINT_SOUND_THEME_HABITATION 'sound/imprint/eternity_in_a_box_1000_eyes.ogg'
#define IMPRINT_THEME_VOLUME 60

// Random station sounds (see soundscape.dm for the lists): each player hears one every MIN to MAX.
#define IMPRINT_RANDOM_SOUND_MIN (40 SECONDS)
#define IMPRINT_RANDOM_SOUND_MAX (110 SECONDS)

// Threat theme: fades in while a player can see something hostile.
#define IMPRINT_SOUND_CHANNEL_THREAT 1013
// One of these is picked each time the theme starts.
#define IMPRINT_SOUND_THREATS list('sound/imprint/incinerator_1000_eyes.ogg', 'sound/imprint/prison_1000_eyes.ogg', 'sound/imprint/riot_control_1000_eyes.ogg', 'sound/imprint/blockwart_1000_eyes.ogg')
#define IMPRINT_THREAT_VOLUME 60
#define IMPRINT_THREAT_FADE_IN (1.5 SECONDS)
#define IMPRINT_THREAT_FADE_OUT (4 SECONDS)
/// How long the theme keeps playing after the last hostile thing leaves view or dies.
#define IMPRINT_THREAT_LINGER (8 SECONDS)

/// Imprints cannot run. This species speed bonus makes their walk a brisk walk instead of a crawl.
#define IMPRINT_WALK_SLOWDOWN -2.5

/// Trait given to mobs that AI should not target (players inside a safe room).
#define TRAIT_IMPRINT_SAFE "imprint_safe"

/// From /mob/living/carbon/human/say(): (list/speech_data) - speech_data["message"] may be rewritten.
#define COMSIG_HUMAN_IMPRINT_PRE_SAY "human_imprint_pre_say"
/// Global: a Hum surge started or ended: (started)
#define COMSIG_GLOB_IMPRINT_SURGE "!imprint_surge"
/// Global: the reserve role was dealt to a seventh player: (datum/imprint_role/role)
#define COMSIG_GLOB_IMPRINT_RESERVE_DEALT "!imprint_reserve_dealt"

#define IMPRINT_ENDING_SILENCE "Silence"
#define IMPRINT_ENDING_RETURN "Return"
#define IMPRINT_ENDING_BROADCAST "Broadcast"
#define IMPRINT_ENDING_BATCH8 "Batch 8"

/// Same value as EQUIPMENT_PRESET_EXTRA, which is defined in gear_presets/_select_equipment.dm and so is not
/// visible to the imprint module (it comes first in the include order).
#define IMPRINT_PRESET_EXTRA (1<<1)
/// Area trait source for safe rooms.
#define TRAIT_SOURCE_IMPRINT_AREA "t_s_imprint_area"
