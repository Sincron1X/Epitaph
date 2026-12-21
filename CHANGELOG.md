# Changelog

## 1.3.0-beta3 - Ready for official Hardcore

- **"Here lies..."**: walk within a few yards of the exact spot where someone fell and their inscription fades in on screen: name, level, and their epitaph (or what killed them). Each grave speaks once every half hour. Turn it off in Settings > Display or with `/ep graves off`.
- **Duels to the Death (Mak'gora)**: on official Hardcore realms, a death at the hands of a player who was not flagged for PvP is a Duel to the Death. Epitaph announces it to every Epitaph user, and the Graveyard gets a third view, **Duels**: duellists ranked by the ears on their string, with their last victims.
- **Official titles**: on official Hardcore realms, reaching level 60 alive is announced with the game's title, **the Undying**, or **the Lone Survivor** for Self-Found characters. The Hall of the Undying shows both.
- **Official Hardcore realms**, where the game already enforces the rules:
  - the Run tab shows the ruleset (Hardcore or Self-Found) instead of Epitaph's run rules;
  - no Abandon button, and no "unconfirmed" deaths: the server is the witness;
  - no guild toasts at levels 10-50, which the game covers with its Hardcore achievements.
- On the Normal ruleset nothing changes: self-imposed Hardcore works as before.

## 1.3.0-beta2 - Danger radar

- **Danger radar**: Epitaph now warns you before you die, not only after.
  - **Deadly ground**: walk into a spot where several players around your level died and you get a notice, with the creature that killed most of them.
  - **Deadly creature**: target a creature that killed several players around your level and you get a "Careful" notice with their levels.
  - **Close call**: someone just died near you, and you learn how far away and to what.
  - One notice per place or creature, then quiet for a while. Turn it off in Settings > Display or with `/ep radar off`.

## 1.3.0-beta1 - WoW: Forever 1.60.2 PTR (official Hardcore)

Beta for testing on the WoW: Forever PTR, where the official Hardcore ruleset is in early testing.

- Loads on both the live game and the 1.60.2 PTR.
- On an official Hardcore character the Epitaph run starts on its own (no /ep start), and the Run tab says the game enforces one life.
- `/ep diag` shows the client's interface version and which Hardcore functions the game offers to addons, to help Epitaph hook into the official ruleset before it goes live.

## 1.2.0 - The survivors update

- **Undying**: reach level 60 without dying and every Epitaph user sees a gold banner with your name. Your Run tab and badge turn gold: you are Undying. Your run stays alive, so a later death still counts.
- **Hall of the Undying**: the Graveyard tab now has two views, Fallen and Undying. The Hall lists everyone who reached level 60 alive, with an honour plaque: class, guild, play time, run rules kept and date.
- **Survival milestones**: 10, 24 and 48 hours of play without dying. You get a notice, and guildmates with Epitaph get a gold toast (with "Announce my level milestones" on).
- Guildmates no longer get a separate "reached level 60" toast: the Undying banner replaces it.

## 1.1.0

- **Death screenshot**: when you die, Epitaph takes a screenshot once the death banner is on screen, a keepsake of your run's last moment. Turn it off in Settings > Death alerts.
- **While you were away**: at login, after the history sync, a notice tells you how many players fell while you were offline and which creature killed the most.
- **Darker gravestones**: the stone is now a real stone grey instead of near white, and the engraving reads better.
- Fixed: on WoW: Forever, the "history synced" notice never showed because of the first name / full name difference.
- `/ep diag` also reports whether the death screenshot was taken.

## 1.0.0

First public release: Hardcore runs, shared death log, death banners with the killer's portrait, hot zones, gravestones and epitaphs, run rules, guild tools, history sync, EllesmereUI integration.
