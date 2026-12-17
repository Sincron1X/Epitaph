local ADDON, ns = ...

-- Epitaph is English only. All strings live here, so translations can be
-- added later with a per-locale block (if GetLocale() == "xxXX" then ... end).
-- Missing keys fall back to the key itself, so a forgotten string never breaks the UI.
local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L

-- English (default) ---------------------------------------------------------
-- Chat messages
L.RUN_STARTED   = "Hardcore run started. One life - make it count."
L.RUN_LATE      = "Note: run started at level %d, it will be marked as a late start."
L.RUN_ALREADY   = "A Hardcore run is already active on this character."
L.RUN_NONE      = "No active Hardcore run. Type /ep start to begin."
L.RUN_DEAD      = "This character's Hardcore run ended on %s."
L.RUN_STATUS    = "Hardcore run active for %s (started at level %d)."
L.RUN_ABANDONED = "Hardcore run abandoned."
L.RUN_RESET     = "Run data for this character has been reset."
L.LOG_CLEARED   = "Death log cleared. Characters' run status is unchanged (use /ep reset confirm on a character to restart its run)."

-- Banner
L.YOU_DIED      = "Your Hardcore run is over"
L.HAS_FALLEN    = "%s has fallen"
L.KILLED_BY     = "Killed by %s"
L.DIED          = "Died"
L.LEVEL_CLASS   = "Level %d %s"
L.LAST_WORDS    = "\"%s\""
L.UNKNOWN       = "Unknown"
L.BANNER_DRAG     = "Drag to move - type /ep lock when done"
L.BANNER_UNLOCKED = "Banner and badge unlocked: drag them where you like, then lock them in Settings or with /ep lock."
L.BANNER_LOCKED   = "Banner and badge positions saved."
L.BANNER_RESET    = "Banner and badge moved back to their default positions."

-- Window: tabs
L.TAB_RUN       = "Run"
L.TAB_LOG       = "Log"
L.TAB_STATS     = "Stats"
L.TAB_SETTINGS  = "Settings"

-- Run page
L.STATUS_NONE      = "NO RUN"
L.STATUS_ALIVE     = "ALIVE"
L.STATUS_DEAD      = "FALLEN"
L.STATUS_ABANDONED = "ABANDONED"
L.RUN_HINT      = "Start a run to play this character with one life only."
L.ALIVE_FOR     = "Alive for %s"
L.STARTED_AT    = "Started at level %d on %s"
L.LATE_START    = "Late start: the run did not begin at level 1."
L.LASTED        = "The run lasted %s"
L.DIED_ON       = "Ended at level %d on %s"
L.BTN_START     = "Start Hardcore run"
L.BTN_ABANDON   = "Abandon run"
L.CONFIRM_ABANDON = "Abandon this character's Hardcore run?\nThis cannot be undone."
L.RUN_FOOTER    = "Self-imposed Hardcore: the game will not stop you after a death, Epitaph keeps the record."

-- Log page
L.FILTER_ALL    = "All"
L.FILTER_MINE   = "My characters"
L.COL_DATE      = "Date"
L.COL_CHAR      = "Character"
L.COL_LVL       = "Lvl"
L.COL_KILLER    = "Killer"
L.COL_ZONE      = "Zone"
L.COL_STATUS    = "Status"
L.STATUS_OWN         = "yours"
L.STATUS_CONFIRMED   = "confirmed"
L.STATUS_UNCONFIRMED = "unconfirmed"
L.LOG_EMPTY     = "No deaths recorded yet."
L.LOG_COUNT     = "%d deaths"
L.CONFIRM_DELETE = "Delete this death from the log?"
L.TT_SPELL      = "Ability: %s"
L.TT_ALIVE      = "Run lasted: %s"
L.TT_WITNESSES  = "Witnesses: %d"

-- Stats page
L.STATS_HEADER  = "%d deaths recorded."
L.STATS_KILLERS = "Deadliest killers"
L.STATS_ZONES   = "Deadliest zones"
L.STATS_NONE    = "Not enough data yet."

-- Settings page
L.SECTION_ALERTS = "Death alerts"
L.SECTION_BANNER = "Banner"
L.SECTION_DATA   = "Data"
L.OPT_BANNER    = "Show death banners"
L.OPT_SOUND     = "Play a sound"
L.OPT_SCOPE     = "Show death banners for:"
L.SCOPE_NEARBY  = "Guild & zone"
L.SCOPE_GUILD   = "Guild only"
L.SCOPE_ALL     = "Everyone"
L.OPT_MINLEVEL  = "Minimum level for alerts (Shift: +/-10)"
L.BTN_MOVE      = "Move banner & badge"
L.BTN_LOCK      = "Lock positions"
L.BTN_RESETPOS  = "Reset positions"
L.BTN_TEST      = "Test banner"
L.BTN_CLEAR     = "Clear log"
L.CONFIRM_CLEAR = "Delete every death from the log?\nRun status and hot zones are not affected."
L.STYLE_EUI     = "Style: EllesmereUI (follows your theme and accent color)"
L.STYLE_FLAT    = "Style: Epitaph (install EllesmereUI to match its theme)"

-- Guild
L.TAB_GUILD      = "Guild"
L.SECTION_GUILD  = "Guild"
L.TOAST_START    = "%s started a Hardcore run"
L.TOAST_HOURS    = "%s has survived %d hours"
L.TOAST_UNDYING  = "%s reached level %d. |cffffd100Undying.|r"
L.YOU_UNDYING    = "Level 60, one life. |cffffd100You are Undying.|r"
L.UNDYING_AFTER  = "after %s of play"
L.UNDYING_WORDS  = "|cffffd100One life, never lost.|r"
L.HOURS_TOAST    = "%d hours of play and still alive. Keep going."
L.GC_UNDYING     = "%s reached level %d in Hardcore without dying! Undying after %s of play."
L.GC_HOURS       = "%s has survived %d hours of Hardcore play (level %d)."
L.STATUS_UNDYING = "UNDYING"
L.OFFICIAL_RUN_STARTED = "Official Hardcore character: your Epitaph run started on its own."
L.OFFICIAL_RUN   = "Official Hardcore realm: one life, enforced by the game."
L.UNDYING_SINCE  = "Reached level 60 alive on %s, after %s of play."
L.BADGE_UNDYING  = "UNDYING"
L.HALL_FALLEN    = "Fallen"
L.HALL_UNDYING   = "Undying"
L.HALL_EMPTY     = "No one has reached level 60 alive yet.\nWill you be the first?"
L.HALL_ROW       = "Lvl %d  -  %s"
L.HALL_TITLE     = "Undying"
L.HALL_REACHED   = "Reached level %d with one life"
L.HALL_PLAYED    = "%s of play"
L.HALL_DAYS      = "%s after the run started"
L.HALL_RULES_CLEAN  = "Run rules kept"
L.HALL_RULES_BROKEN = "Run rules broken"
L.HALL_LATE      = "Run started after level 1"
L.HALL_GUILD     = "<%s>"
L.HALL_YOU       = "That's you."
L.TOAST_LEVEL    = "%s reached level %d"
L.TOAST_GUILD    = "Guild Hardcore"
L.GC_START       = "%s started a Hardcore run at level %d. One life!"
L.GC_LEVEL       = "%s reached level %d in Hardcore (alive for %s)."
L.GC_DEATH       = "%s has fallen at level %d"
L.GC_KILLED      = ", killed by %s"
L.GC_IN          = " in %s"
L.GC_WORDS       = " Last words: \"%s\""
L.OPT_GUILDTOASTS = "Show guildmates' announcements"
L.OPT_MILESTONES  = "Announce my level milestones (10, 20 ... 60)"
L.OPT_GUILDCHAT   = "Also write announcements in guild chat"
L.OPT_GUILDCHAT_NOTE = "Run start, milestones and your death, written as you: everyone in the guild reads them, even without Epitaph."
L.COL_TIME       = "Time in run"
L.COL_SEEN       = "Last update"
L.YOU            = "you"
L.GUILD_COUNT    = "%d alive of %d"
L.GUILD_EMPTY    = "No guildmates running Epitaph yet.\nTheir runs appear here as soon as they log in with the addon."
L.GUILD_NOGUILD  = "You are not in a guild."
L.GUILD_FOOTER   = "Only guildmates who use Epitaph are listed."

-- Hot zones (world map)
L.SECTION_MAP    = "World map"
L.OPT_HEATMAP    = "Show hot zones on the world map"
L.HEAT_LEGEND    = "Epitaph - hot zones"
L.HEAT_FEW       = "few"
L.HEAT_MANY      = "many deaths"
L.HEAT_TT_TITLE  = "Hot zone"
L.HEAT_TT_COUNT  = "%d deaths in this area"
L.HEAT_TT_KILLERS = "Most frequent killers:"
L.BTN_CLEAR_HEAT = "Reset hot zones"
L.CONFIRM_CLEAR_HEAT = "Remove every hot zone from the world map?\nThe death log is not affected."
L.HEAT_OFF_TT    = "Hide the hot zones. You can turn them back on in Epitaph > Settings or with /ep heatmap on."
L.HEAT_OFF_MSG   = "Hot zones hidden. Turn them back on in Settings or with /ep heatmap on."

-- History sync
L.OPT_SYNC       = "Recover missed deaths when logging in"
L.BTN_SYNC       = "Sync history now"
L.SYNC_DONE      = "History synced: %d new deaths."
L.AWAY_SUMMARY   = "While you were away, %d players fell."
L.AWAY_SUMMARY_KILLER = "While you were away, %d players fell. Deadliest: %s (%d)."
L.SYNC_STARTED   = "Asking other Epitaph users for missed deaths..."
L.SYNC_WAIT      = "Please wait a minute before syncing again."
L.TT_RELAYED     = "Recovered from history (via %s)"

-- Epitaph
L.EPITAPH_LABEL       = "EPITAPH"
L.EPITAPH_HINT        = "One line for your gravestone. You can change it while you live."
L.EPITAPH_HINT_DEAD   = "You fell without an epitaph: you can write it once."
L.EPITAPH_PLACEHOLDER = "Here lies a hero who pulled one mob too many..."
L.EPITAPH_QUOTE       = "\"%s\""
L.EPITAPH_NONE        = "No epitaph."
L.EPITAPH_SAVED       = "Epitaph saved."
L.EPITAPH_CLEARED     = "Epitaph removed."
L.EPITAPH_LOCKED      = "The epitaph is carved in stone: it can no longer be changed."
L.EPITAPH_POPUP       = "You have fallen.\nWrite your epitaph:"
L.EPITAPH_POPUP_ALIVE = "Write your epitaph:"
L.CONFIRM_EPITAPH_FINAL = "After death the epitaph is final.\nCarve it in stone?"
L.BTN_SAVE            = "Save"
L.BTN_CARVE           = "Carve it"
L.BTN_CANCEL          = "Cancel"
L.BTN_LATER           = "Later"
L.CONFIRM_RESET       = "Reset this character's run data?\nUse it only for testing."
L.OPT_ASKEPITAPH      = "Ask for an epitaph if I die without one"
L.OPT_SCREENSHOT      = "Take a screenshot when I die"
L.TT_EPITAPH          = "Epitaph:"
L.TT_LASTWORDS        = "Last words:"
L.GC_EPITAPH          = " Epitaph: \"%s\""
L.GC_EPITAPH_LATE     = "Epitaph of %s: \"%s\""

-- Graveyard and gravestone
L.TAB_GRAVEYARD       = "Graveyard"
L.GRAVE_TITLE         = "Fallen heroes"
L.GRAVE_HERE_LIES     = "HERE LIES"
L.GRAVE_LEVEL         = "Level %d"
L.GRAVE_SURVIVED      = "Survived %s"
L.GRAVE_SURVIVED_SHORT = "Survived less than a minute"
L.GRAVE_ABANDONED     = "Abandoned the run"
L.GRAVE_SLAIN_BY      = "Slain by %s"
L.GRAVE_DIED_OF       = "Died of %s"
L.GRAVE_FELL          = "Fell in battle"
L.GRAVE_IN            = "in %s"
L.GRAVE_RESPECTS_ONE  = "1 player paid their respects"
L.GRAVE_RESPECTS      = "%d players paid their respects"
L.GRAVE_SHARE_HINT    = "Click or press Esc to close  -  Print Screen takes a screenshot"
L.GRAVE_EMPTY         = "No fallen characters yet.\nMay it stay that way."
L.GRAVE_ROW_FELL      = "Fell at level %d  -  %s"
L.GRAVE_ROW_ABANDONED = "Abandoned at level %d  -  %s"
L.BTN_FULLSCREEN      = "Show full screen"
L.CONFIRM_REMOVE_GRAVE = "Remove the gravestone of %s?\nThe death log and hot zones are not affected."
L.BTN_CLEAR_GRAVE     = "Clear graveyard"
L.CONFIRM_CLEAR_GRAVE = "Remove every gravestone from the graveyard?\nThe death log, hot zones and current runs are not affected."
L.GRAVE_REMOVED       = "Gravestone removed."
L.GRAVE_CLEARED       = "Graveyard cleared."

-- Run rules
L.RULES_LABEL   = "RULES"
L.RULES_HINT    = "Choose before your first level-up, then they are locked."
L.RULES_LOCKED  = "Locked for this run."
L.RULES_CLEAN   = "Clean run"
L.RULES_BROKEN  = "Rules broken: %d"
L.RULES_NONE    = "No rules"
L.RULE_NOAH     = "No auction house"
L.RULE_NOMAIL   = "No mailbox"
L.RULE_NOTRADE  = "No trading"
L.RULE_NOGBANK  = "No guild bank"
L.RULE_BLOCKED  = "Blocked by your run rules: %s."
L.RULE_BROKEN   = "Rule broken: %s. This run is no longer clean."
L.SECTION_RULES = "Rules"
L.OPT_ENFORCE   = "Block windows that break my run rules"
L.COL_RULES     = "Rules"
L.GUILD_RULES_CLEAN  = "%s clean"
L.GUILD_RULES_BROKEN = "%s broken"

-- Run timeline
L.TIMELINE_LABEL = "PROGRESS"
L.TIMELINE_EMPTY = "Start a run to follow your progress here."
L.TIMELINE_INFO  = "Level %d in %s"
L.TIMELINE_BEST  = "best previous run: level %d (%s)"

-- Badge
L.SECTION_DISPLAY = "Display"
L.OPT_BADGE      = "Show the Hardcore badge"
L.BADGE_MAIN     = "Lvl %d  -  %s"
L.BADGE_CLEAN    = "Clean run"
L.BADGE_BROKEN   = "Rules broken"
L.BADGE_GUILD    = "%d guildmates alive"
L.BADGE_ONE_LIFE = "One life"
L.BADGE_TT       = "Click to open Epitaph.\nTo move it: Settings > Move banner & badge (or Shift-drag)."
L.BADGE_DRAG     = "Drag to move - then lock it"

-- Pay respects
L.OPT_RESPECTS       = "Show \"Pay respects\" on death banners"
L.OPT_RADAR          = "Danger radar: warn me about deadly spots and creatures"
L.BTN_RESPECTS       = "Pay respects (F)"
L.BTN_RESPECTS_DONE  = "Respects paid"
L.RESPECTS_PAID      = "You paid your respects to %s."
L.RESPECTS_FROM_ONE  = "%s paid their respects to you."
L.RESPECTS_FROM_MANY = "%d players paid their respects to you."
L.TT_RESPECTS        = "Respects paid: %d"

-- Mob tooltips
L.OPT_MOBTOOLTIP    = "Show deaths in mob tooltips"
L.TT_MOB_KILLED     = "Killed %d Hardcore players"
L.TT_MOB_KILLED_ONE = "Killed 1 Hardcore player"
L.TT_MOB_LEVEL      = "(level %d)"
L.TT_MOB_LEVELS     = "(levels %d-%d)"
L.RADAR_AREA        = "Deadly ground: %d players around your level died here."
L.RADAR_AREA_KILLER = "Deadly ground: %d players around your level died here, most to %s."
L.RADAR_FALLS       = "falls"
L.RADAR_MOB         = "Careful: %s killed %d players around your level %s."
L.RADAR_NEAR_YARDS  = "Close call: %s just fell %d yards from you%s."
L.RADAR_NEAR        = "Close call: %s just fell near you%s."
L.RADAR_BY          = ", killed by %s"

-- Game options and addon drawer
L.OPTIONS_DESC  = "All settings are in the Epitaph window."
L.OPEN_WINDOW   = "Open Epitaph"
L.COMPARTMENT_TT = "Click to open the Epitaph window."

L.SETTING_SET   = "%s: %s"
L.ON            = "on"
L.OFF           = "off"

L.PING_SENT     = "Ping sent. Players who hear you will show up here."
L.PING_HEARD    = "%s pinged you (via %s)"
L.PONG_HEARD    = "%s hears you (via %s)"
L.ROUTE_NAMES   = { CHANNEL = "hidden channel", YELL = "nearby", GUILD = "guild",
    PARTY = "party", RAID = "raid", WHISPER = "friends list" }

L.HELP = {
    "/ep - open or close the Epitaph window",
    "/ep start - start a Hardcore run on this character",
    "/ep epitaph <text> - write your epitaph",
    "/ep status | log | graveyard | guild | stats | settings - open a tab",
    "/ep banner on|off, /ep sound on|off - death alerts",
    "/ep alerts nearby|guild|all - banners for guild & zone, guild only, or everyone",
    "/ep minlevel <n> - only alert for deaths at level n or higher",
    "/ep heatmap on|off - hot zones on the world map",
    "/ep radar on|off - danger radar (deadly spots, deadly creatures, close calls)",
    "/ep move, /ep lock, /ep resetpos - move the death banner and the badge",
    "/ep test - show a test banner",
    "/ep ping - check which Epitaph users can hear you, /ep diag - connection details",
    "/ep abandon, /ep clear, /ep reset - end the run, empty the log, reset the run (asks first)",
}
