<p align="center">
  <img src="logo-512.png" alt="RateMe logo" width="128" height="128">
</p>

<h1 align="center">RateMe</h1>

<p align="center"><b>Player notes &amp; blacklist.</b> A World of Warcraft addon that remembers the players you meet: rate them, flag ninja looters and toxic players, and get warned when they cross your path again.</p>

<p align="center"><a href="https://www.curseforge.com/wow/addons/rateme-blacklist-player-notes">Download on CurseForge</a></p>

<p align="center">WoW Forever (modern client, Interface 16001, level 60) · English &amp; French · v1.10.0</p>

---

![Player card: ratings, tags and notes](gallery/rm-1-player.png)

*The players in these pictures are made up.*

## Why RateMe?

- The game's ignore list only blocks people. RateMe remembers everyone, good or bad, with stars, tags and your own note.
- You are warned when a flagged player is nearby, whispers you, opens a trade or shows up in the Group Finder, before you group with them again.
- Everything stays on your computer, unless you choose to share your ratings with friends.

## Features

- **Logbook of the players you meet**: group members, whispers, trades, and (optionally) players you hover or target. Level, class, zone, first and last time seen, how often you met.
- **Ratings**: an overall star rating plus five criteria (Skill, Friendly, Reliable, Teamplay, Fun), a free comment, and tags such as *Ninja looter*, *Toxic*, *Scammer*, *Good tank*… Up to 4 custom tags of your own.
- **Avoid list**: an alert if an avoided player joins your group, and an option (off by default) to hide their messages in chat.
- **Search** by name, guild or note, with or without accents, and **Fix name** to correct a card: rating, comment and history follow.
- **Warnings**: toast and sound when a flagged player is nearby or whispers you, a banner on the trade window, skull / star icons in chat, rating in the tooltip and on nameplates.
- **"Rate your group" popup** after a dungeon or when you leave a group (thresholds configurable).
- **Group Finder**: ratings shown next to applicants and group leaders.
- **Group history** (last 5 groups per player) and **loot log** (Need / Greed / wins of group members).
- **Max level date**: "Level 60 for 3 days" and a **New** badge, from the "Master" class achievement of the players you meet (shared by their whole account).
- **Sharing**: export / import codes to swap ratings with friends, and optional auto-share with friends (and guild). Imported ratings are kept apart from your own.
- **Stats page**, trash with restore, automatic clean-up of empty entries, choice of font, window scale, minimap button and addon compartment entry.

## Installation

1. Download the latest release zip from [CurseForge](https://www.curseforge.com/wow/addons/rateme-blacklist-player-notes) or the [Releases](../../releases) page.
2. Extract it so that the `RateMe` folder ends up in `World of Warcraft/_forever_/Interface/AddOns/`.
3. Restart the game or type `/reload`, and check that *RateMe* is enabled in the AddOns list.
4. Type `/rate` to open your logbook.

## Commands

`/rateme` works like `/rate`.

| Command | What it does |
|---|---|
| `/rate` | Open or close the list |
| `/rate add [name]` | Add a player by name (or right-click / Ctrl+click their name in chat) |
| `/rate note [1-5] [text]` | Rate your target (without a number: open their card) |
| `/rate skill\|friendly\|fiable\|teamplay\|ambiance [1-5]` | Rate one criterion of your target |
| `/rate export` · `/rate import` | Share your ratings with friends |
| `/rate oublieami Name` | Delete the ratings imported from a friend |
| `/rate sync [on\|off]` | Auto-share with your friends |
| `/rate plates [all\|bad\|off]` | Summary on nameplates (everything / flagged only / nothing) |
| `/rate popup` | "Rate your group" popup on/off (`/rate popup test` to try it) |
| `/rate chat` | Chat icons on/off |
| `/rate butin` | Loot log on/off |
| `/rate minimap` | Show or hide the minimap button |
| `/rate vus` | Record players you only hover or target on/off |
| `/rate tooltip` | Rating in the tooltip on/off |
| `/rate purge [days]` | Delete empty entries now |
| `/rate auto [days]` | Delay before empty entries are deleted (default 1, 0 = never) |
| `/rate lang auto\|fr\|en` | Interface language (after `/reload`) |
| `/rate help` | List the commands in game |

## Privacy

Your logbook is saved locally in the `RateMeDB` SavedVariables file. Nothing is sent unless you use sharing:

- **Export / import codes** are text you copy and paste yourself.
- **Auto-share** is off by default. When you turn it on, RateMe exchanges your own ratings by addon whisper (prefix `RateMe1`) only with players on your friends list, and with your guild if you also enable that option. Ratings received are stored under the real sender's name.

## Screenshots

| Your stats | Nameplates | Options |
|---|---|---|
| ![Your stats](gallery/rm-2-stats.png) | ![Nameplates](gallery/rm-3-nameplates.png) | ![Options](gallery/rm-4-options.png) |

## More addons from the same author

- [Bag Rat](https://github.com/Blaeste/BagRat): bags, bank and inventory sorting, with quest items marked keep or toss.

## License

[MIT](LICENSE)
