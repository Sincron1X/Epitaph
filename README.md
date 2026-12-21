<p align="center"><img src="assets/epitaph-logo-400.png" width="200" alt="Epitaph logo"></p>

# Epitaph (v1.3.0-beta3)

**Download:** [CurseForge](https://www.curseforge.com/wow/addons/epitaph) · [GitHub releases](https://github.com/Sincron1X/Epitaph/releases)

A death log for players running a self-imposed Hardcore challenge on **WoW: Forever** (Normal, PvP or RP ruleset) while the official Hardcore ruleset is not out yet.

Epitaph is in English. All strings are in `Locale.lua`, ready for translations.

## Installation
Install it from [CurseForge](https://www.curseforge.com/wow/addons/epitaph), or download the latest release from GitHub. Copy the `Epitaph` folder to:
```
World of Warcraft\_forever_\Interface\AddOns\Epitaph
```
After logging in, "Epitaph" should appear in the AddOns list.

## Opening the window
- Type `/ep` (or `/epitaph`).
- Click Epitaph in the addon drawer next to the minimap.
- Esc > Options > AddOns > Epitaph > "Open Epitaph".

The window has six tabs:

| Tab | Contents |
|---|---|
| Run | Character portrait, status, time alive, start and abandon buttons, run rules, epitaph, progress timeline |
| Log | Every recorded death: filter "All" / "My characters", tooltip with details, last words and respects, delete button per row |
| Graveyard | Your fallen and abandoned characters, each with an engraved gravestone and a full-screen view for screenshots |
| Guild | Guildmates using Epitaph: status, level, rules, time in run, last update |
| Stats | Deadliest killers and zones as bars |
| Settings | Banners, sound, guild only, minimum level, guild announcements, move / reset / test banner, clear log |

## Hot zones on the world map
Soft halos on the world map show where players died: green where deaths are rare, yellow and then red where they are frequent. Each cell also counts half of its neighbours' deaths, so a dangerous area reads as one hot blob. Hovering a halo shows how many deaths happened in that area and the most frequent killers; clicks still go through to the map.

It is designed to stay out of the way: halos are semi-transparent, the legend only appears on maps that have deaths, and the small "x" on the legend turns the feature off. It can be turned on and off any time in Settings > World map or with `/ep heatmap on|off`.

Only zone maps are covered for now (deaths are stored with the zone map they happened on).

Hot zones have their own storage: clearing the death log or deleting a row does not remove them. To reset them, use Settings > World map > "Reset hot zones".

## History sync
On login, Epitaph asks other users (hidden channel and guild) for the deaths that happened while you were offline: everything newer than the latest death you know, up to one week back.

- **One responder per request**: users who can answer wait a random 2-8 seconds; the first one answers and the others stand down when they see the reply.
- **Paced**: replies are sent at one death per second (addon message limits), newest first, at most 40 per request.
- **Recovered deaths** keep their original date and time, show no banner, and are marked "Recovered from history (via ...)" in the log tooltip. They feed the log, the stats and the hot zones. The witness count reported by the relayer is kept.
- Once the sync is done, a notice sums up what happened while you were offline ("While you were away, 12 players fell. Deadliest: Hogger (3).").

It can be turned off in Settings > Data, and "Sync history now" runs it on demand (once a minute at most).

## Guild features
Made for guilds that play Hardcore together.

- **Status sharing**: every Epitaph user in the guild shares their run status (alive, fallen, abandoned, level, start time) over the guild addon channel. On login Epitaph asks guildmates for theirs, so the Guild tab fills up quickly.
- **Announcements to addon users**: when a guildmate starts a run or reaches level 10, 20, 30, 40, 50 or 60, a gold-bordered banner with their class icon appears. Can be turned off ("Show guildmates' announcements").
- **Guild chat (opt-in, off by default)**: run start, level milestones and your death are also written in guild chat as plain text, so guildmates without the addon see them too. Messages are sent as you, so this is never on unless you enable it.

## The epitaph
Every run can have an epitaph: one line (up to 60 characters) for the character's gravestone.

- **While alive** it is written in the Run tab (or with `/ep epitaph <text>`) and can be changed at any time.
- **At death** it travels with the death announcement and appears in the banner (gold, in place of the last words), in the log tooltip and in the guild chat line.
- **Died without one?** Epitaph asks for it right after the death banner (Settings > "Ask for an epitaph if I die without one"). After death it can be written once, with a confirmation, and is then final: it is sent to everyone as an update of that death.

## Graveyard and gravestones
Every finished run of every character on the account is kept (including characters that were deleted). The Graveyard tab shows each one as a headstone engraved with the name, level, race and class, dates, time survived, who or what killed them and where, the epitaph, and how many players paid their respects. "Show full screen" displays the gravestone large on a dark background, made for screenshots.

Gravestones can be removed one by one (the "x" on each row) or all at once (Settings > Data > "Clear graveyard"), always after a confirmation. Removing a gravestone does not touch the death log, the hot zones or any current run.

## Danger radar
Epitaph warns you before you die, using every death it has recorded:

- **Deadly ground**: when you walk into a spot where three or more players within 3 levels of yours died, a notice tells you how many and which creature killed most of them.
- **Deadly creature**: when you target a creature that killed three or more players within 3 levels of yours, a "Careful" notice gives the count and their levels.
- **Close call**: when someone dies near you, a notice says who, how far away (in yards when the map allows it) and to what.

Each place warns once every 10 minutes and each creature once every 5, so the radar stays quiet when you farm an area. It does nothing inside instances, where the game hides your position. Turn it off in Settings > Display, or with `/ep radar off`.

## Here lies...
Every recorded death keeps its exact spot. Walk within about 12 yards of it and an inscription fades in under the middle of the screen, engraved like a stone:

> HERE LIES
> Sonnino Pira, level 23
> "Should have stayed in Deathknell."

Without an epitaph it says what killed them. Each grave speaks once every half hour, and your own fresh grave stays quiet while you stand on it. Turn it off in Settings > Display or with `/ep graves off`.

## Official Hardcore realms
WoW: Forever's Hardcore ruleset goes live on 4 February 2027. On those realms Epitaph adapts to what the game already does:

- the run starts on its own and cannot be abandoned;
- the Run tab shows the ruleset (Hardcore or Self-Found) instead of Epitaph's run rules, which Self-Found replaces;
- every death counts as confirmed: the server is the witness;
- level 10-50 guild toasts are off, since the game has Hardcore achievements for them;
- reaching 60 is announced with the official title, **the Undying**, or **the Lone Survivor** for Self-Found;
- **Duels to the Death** are recognized (a player killing blow while you were not flagged for PvP), announced, and ranked in the Graveyard's **Duels** view by the ears each duellist has collected.

`/ep diag` lists the Hardcore functions the client offers, to help support the ruleset as it evolves.

## Undying
Reach level 60 without dying and every Epitaph user sees a gold banner: "Name reached level 60. Undying." Your Run tab and your badge turn gold. The run stays alive, so a death after 60 still ends it.

The **Hall of the Undying** (Graveyard tab > Undying) lists everyone who reached 60 alive, newest first. Select a name to see its honour plaque: level, class, guild, play time, how long after the run started, whether the run rules were kept, and the date.

Along the way, Epitaph marks **10, 24 and 48 hours of play** without dying with a notice; guildmates get a toast when "Announce my level milestones" is on.

## Death screenshot
When you die, Epitaph takes a screenshot about a second after your death banner appears, so the last moment of the run is saved in the game's Screenshots folder. Turn it off in Settings > Death alerts > "Take a screenshot when I die".

## Pay respects
When another player's death banner appears, a "Pay respects (F)" button lets you salute them. The fallen player gets a notification ("Bob paid their respects to you", or a count when many arrive together) and the number is engraved on their gravestone. One salute per player per death. Can be hidden in Settings > Display.

## Run rules
Optional self-found rules for a run: no auction house, no mailbox, no trading, no guild bank. They are chosen in the Run tab before the first level-up and then locked.

- **Block windows** (default): opening a forbidden window closes it immediately; nothing is broken.
- Otherwise the break is recorded and the run is no longer "clean".

The rules and their state are shared with the guild (Guild tab) and shown on the badge.

## Mob tooltips
Hovering a creature adds a line like "Killed 12 Hardcore players (levels 20-25)", built from every recorded death. This data is kept with the hot zones, so clearing the log does not remove it. Can be turned off in Settings > Display.

## Badge
While a run is alive, a small badge shows "HARDCORE  Lvl 23 - 12h 34m" with the run's rule state and how many guildmates are alive. Click it to open Epitaph. It moves together with the death banner (Settings > "Move banner & badge", or `/ep move`), or with Shift-drag. Can be turned off in Settings > Display.

## Progress timeline
The Run tab draws your level over time, with gold marks at every tenth level, next to your best previous run in grey for comparison.

## EllesmereUI integration
Epitaph uses EllesmereUI's official [Skinning API](https://github.com/EllesmereGaming/EllesmereUI/blob/main/SKINNING_API.md). When EllesmereUI is installed, the window shell, panels and fonts follow the user's EUI theme, and every accent element (tabs, buttons, checkboxes, bars) uses the user's accent color, updated live when it changes. Users can turn this off per addon in EllesmereUI (Blizzard Skins+ > Window Skins > Third-Party Addons).

Without EllesmereUI, Epitaph uses its own flat dark style with a crimson accent. The active style is shown at the bottom of the Settings tab.

## Files
| Module | File | Purpose |
|---|---|---|
| Core | `Core.lua` | Events, internal message bus, saved data, death records, witnesses |
| Run | `Run.lua` | Start, end and abandon the character's Hardcore run |
| Death | `Death.lua` | Death capture: killer and its NPC id (from Blizzard's death recap), zone, coordinates, level, /played, last words |
| Epitaph | `Epitaph.lua` | Writing, sending and receiving epitaphs |
| My runs | `Runs.lua` | Account-wide record of every run, level timeline |
| Rules | `Rules.lua` | Optional run rules, blocking and violations |
| Respects | `Respects.lua` | Pay respects messages and counts |
| Guild | `Guild.lua` | Guild status sharing, announcements, optional guild chat lines |
| Sync | `Sync.lua` | History requests and replies |
| Network | `Comm.lua` | Hidden `EpitaphDeaths` channel (where the server allows it) + yell range + guild + group + whispers to online friends; death announcements, witness confirmations, ping |
| Stats | `Stats.lua` | Deadliest killers and zones |
| Skin | `UI/Skin.lua` | Style adapter: EllesmereUI when available, Epitaph flat style otherwise |
| Widgets | `UI/Widgets.lua` | Buttons, checkboxes, stepper, text input, tabs, bars, dialog |
| Notifications | `UI/Toast.lua` | On-screen feedback messages |
| Hot zones | `UI/Heatmap.lua`, `Media/halo.tga` | World map halos, legend and tooltips |
| Mob tooltips | `UI/Tooltip.lua` | Deaths caused by a creature, in its tooltip |
| Badge | `UI/Badge.lua` | On-screen run badge |
| Gravestone | `UI/Gravestone.lua`, `Media/gravestone.tga` | Gravestone card and full-screen view |
| Banner | `UI/Banner.lua` | On-screen death alert with the killer's 3D portrait, queue, fades, filters, movable |
| Window | `UI/MainFrame.lua` | Main window, tabs, addon drawer entry |
| Pages | `UI/PageRun.lua`, `UI/PageLog.lua`, `UI/PageGraveyard.lua`, `UI/PageGuild.lua`, `UI/PageStats.lua`, `UI/PageSettings.lua` | The six tabs |
| Options | `UI/Options.lua` | Entry in the game's options panel |
| Commands | `Commands.lua` | `/ep` slash commands |

## Which deaths show a banner
Every death announced by any Epitaph user is recorded (log, stats, hot zones, mob tooltips). Settings > Death alerts > "Show death banners for" picks which ones also show a banner:

- **Everyone** (default): every death.
- **Guild & zone**: your guild, your friends list, your group, the zone you are in and players within yell range.
- **Guild only**: your guild and your group.

The minimum level applies on top. Your own death always shows.

## How witnesses work
When a player dies, their addon announces the death. Anyone who receives the announcement confirms it if they are in the same group or within roughly 5% of the zone map. With 3 confirmations the death is marked as "confirmed". This is a trust-based system: the dying player reports their own coordinates, so it is not cheat-proof.

## To verify in game
1. **Death recap**: does `C_DeathRecap.GetRecapEvents()` with no arguments return the latest death, and is `events[1]` the killing blow? If the killer is wrong or empty, check `ReadRecap` in `Death.lua` first.
2. **Hidden channel**: does `JoinTemporaryChannel` work on Forever, which has no realms? The channel must not show up in chat. Use `/ep debug` to see whether joining succeeds.
3. **Addon messages**: you need two accounts or a friend. One starts a run and dies; the other should see the banner and the entry in the Log tab.
4. **Secret values**: in instances or in combat some data may be hidden. The code skips it without errors, but check that a death inside a dungeon is still recorded.
5. **Killer portrait**: the banner shows the killer's 3D model (`PlayerModel:SetCreature(npcID)`) and falls back to the skull when the model cannot be loaded. The client can only load creatures it has cached. Check that the model fades in and out together with the banner.
6. **Guild**: with two guildmates using Epitaph, check the Guild tab, the start/milestone banners and (after enabling it) the guild chat lines.
7. **History sync**: with a friend online, log in with a character after a few deaths have happened and check the chat summary and the recovered rows in the log.
8. **Hot zones**: open the map of a zone where deaths were recorded; check halo position, size, the legend, the tooltip and that clicking the map still works.
9. **New in 0.8.0**: rule blocking for each window (auction house, mailbox, trade, guild bank), the mob tooltip line, the badge, the Pay respects button with a friend, the gravestone fonts (Morpheus) and the timeline lines.
10. **Window**: check both styles (with and without EllesmereUI), the addon drawer entry and the entry in the game's options.
11. **Interface version**: the `.toc` uses `16001`. If the addon shows as "out of date", get the correct number with `/dump select(4, GetBuildInfo())`.

## Quick solo test
- `/ep test`: shows a test death banner.
- `/ep ping`: every Epitaph user who hears you gets a notice, and you get one back for each of them, with the route used.
- `/ep diag`: what was sent on each route, the server's answer (0 = ok), what was received.
- Start a run on a test character, then die (for example by falling from a height): you should see the "Your Hardcore run is over" banner and an entry in the Log tab.
- `/ep reset`: resets the character's run so you can test again.

## Commands
Everything is available in the window; commands are shortcuts. Epitaph's feedback appears as on-screen notifications and its own dialogs, never in chat (only `/ep help` and debug messages use the chat window).

| Command | Action |
|---|---|
| `/ep` | Open or close the window |
| `/ep help` | List the commands in chat |
| `/ep start` | Start a Hardcore run on this character |
| `/ep epitaph <text>` | Write your epitaph (`/ep epitaph` alone opens the dialog) |
| `/ep status`, `/ep log`, `/ep graveyard`, `/ep guild`, `/ep stats`, `/ep settings` | Open a tab |
| `/ep banner on\|off` | Toggle death banners |
| `/ep sound on\|off` | Toggle the alert sound |
| `/ep alerts nearby\|guild\|all` | Death banners for guild & zone, guild only, or everyone (default) |
| `/ep minlevel <n>` | Only alert for deaths at level n or higher |
| `/ep heatmap on\|off` | Show or hide the hot zones on the world map |
| `/ep move`, `/ep lock`, `/ep resetpos` | Move, lock or reset the death banner |
| `/ep test` | Show a test death banner |
| `/ep ping` | Check which Epitaph users can hear you, and by which route |
| `/ep diag` | Connection details in chat (routes, send results, messages received) |
| `/ep abandon` | End the run without dying (asks first) |
| `/ep clear` | Empty the death log (asks first; run status and hot zones are unchanged) |
| `/ep reset` | Reset this character's run, for testing (asks first) |
| `/ep debug` | Toggle debug messages in chat |

## Names on WoW: Forever
Forever characters have a first and a last name. The game tells an addon only the first name ("Sonnino"), while other players receive its messages under the full name ("Sonnino Pira"). Epitaph accepts a death announced with the first name only when it matches the sender's own first name, and stores it under the sender's full name; a player can never announce someone else's death. Each client learns its own full name automatically from its first message echoed back (at login, with history sync or the guild status).

## Reporting a problem
Open an issue on GitHub with what you did and what you saw. Type `/ep diag` right after the problem and include its lines: they show what was sent, received or discarded. If another player is involved, ask them for their `/ep diag` too.

## Development
The addon files sit at the root of the repository. `tests/` holds offline tests that load the addon in Lua 5.1 against a stubbed WoW API (`tests/harness.lua`):

```
./run_tests.sh
```

`tests/`, `assets/` and `.github/` are left out of the packaged addon (`.pkgmeta`).

## License
Epitaph is released under the GNU General Public License v3.0. See `LICENSE`.
