# Straight to the Pavilion

A retro, pixel-art cricket trump card game for 80s, 90s and 2000s kids. Play it in your browser on a phone or a computer, against bots or with friends.

**Play:** https://abhibolega.github.io/straight-to-the-pavilion/

Pure HTML, CSS and JavaScript in a single `index.html`, with no build step. Made with curiosity by [abhibolega](https://abhibolega.github.io) (Abhinav Mishra). It's a fan-made game and isn't affiliated with any cricket board.

## Features

- **Four formats**
  - **Tests:** play until one player holds every card.
  - **ODIs:** 50 rounds.
  - **T20Is:** 20 rounds, with 20 seconds to pick a stat.
  - **T10:** a quick match. 7 all-rounders each, ODI stats, 10 rounds.
- **Remix rules.** Each round one random stat flips. Normally it's the lowest number that wins. For bowling average, economy and bowling strike rate it's the highest.
- **Single player.** Play against 1 to 3 bots, and resume an unfinished match later.
- **Multiplayer.** 2 to 6 friends join a table with a 4-letter code, then use chat, emoji reactions, forfeit votes and rematches. Players who run out of cards can spectate.
- **Fresh decks.** Every Test, ODI and T20I match deals 60 random cards from that format's pool, 12 per role.
- **Six stadiums.** MCG, Lord's, Eden Gardens, The Oval, SCG and Wankhede.
- **Finishing touches**
  - Man of the Match, Clean Bowled and Out for a Duck animations.
  - Shareable result cards.
  - Separate switches for crowd noise and chat alerts.
- **Accounts are optional.** Guests just type a display name. An account keeps your name and win/loss stats on every device.
- **Installable app.** Android and desktop Chrome get one-tap install. On iPhone it's Share → Add to Home Screen.

## Folder layout

```
index.html              the game (all code)
cards.csv               every card: stats plus a link to the player's photo
manifest.webmanifest    app name, colours and icons for "install app"
sw.js                   service worker (network-first; serves the downloadable offline copy when there is no internet)
icons/                  app icons and the browser-tab icon
players/                player photos, one file per player (e.g. rahul-dravid.jpg)
flags/                  country flags (round, shiny style)
stadiums/               stadium backgrounds, 800 x 1067 px
audio/                  crowd-sfx.mp3
database/               supabase-setup.sql (online accounts) and paused-tests.sql (paused Test matches), each run once in Supabase
.github/workflows/      keep-alive.yml (stops the free Supabase project from pausing)
```

## Run it on your PC

`index.html` loads `cards.csv` with `fetch`, and browsers block that when you double-click the file. Use a local server instead: in VS Code, install **Live Server**, right-click `index.html` and choose **Open with Live Server**.

## Publish

Upload changed files on GitHub with **Add file → Upload files**. Don't paste code into the web editor: large files get cut off silently. GitHub Pages is set to **Settings > Pages > Deploy from a branch > main / root** and rebuilds in a minute or two.

## Editing cards.csv

One row per player per format. Save as **CSV UTF-8** and keep the header row as it is.

| column | notes |
|---|---|
| format | `Test`, `ODI` or `T20I` |
| name | shown on the card |
| country | `IND AUS PAK ENG SL WI SA NZ BAN ZIM AFG IRE NED` (each needs a flag in `flags/`) |
| role | `Batsman`, `Bowler`, `Wicket-keeper`, `Batting All-rounder`, `Bowling All-rounder` |
| matches, runs, average, hundreds, fifties, wickets, bowl_avg, catches_stumpings, not_outs, highest | numbers. Leave `bowl_avg` blank if the player never bowled. Keepers: catches + stumpings |
| bbi_wickets, bbi_runs | best bowling in an innings, e.g. 5 and 32. Blank if none |
| strike_rate, econ_rate, bowl_sr | T20I rows only. T20I cards show bowling strike rate instead of 100s/50s. If `bowl_sr` is blank, the game works it out from `bowl_avg` and `econ_rate` |
| photo | path such as `players/rahul-dravid.jpg` |

**A row is only played once its `photo` cell is filled in.** Rows with a blank photo stay out of the game, so the database can grow gradually. Fill in a photo, upload `cards.csv`, and that card is in play from the next page load.

How the deal works:
- **Tests, ODIs and T20Is** draw 60 random cards per match, 12 from each role. If a role is short, other roles fill the gap. If a pool has fewer than 60 cards, all of them are used.
- **T10** draws from ODI all-rounders, batters with 50+ ODI wickets and bowlers with 1,500+ ODI runs.
- **Hands** are always equal, and a few cards are left out if needed.
- **New cards.csv uploads:** players on an older copy of the page are asked to refresh before joining a table.

## Adding a player photo

1. Export the image at about 600 x 645 px (ratio 0.93:1), as a JPG of roughly 40 to 80 KB.
2. Name it after the player in lowercase with dashes, e.g. `sachin-tendulkar.jpg`, and put it in `players/`.
3. Put `players/sachin-tendulkar.jpg` in the `photo` column for each of that player's rows (all three formats if he plays all three).

The name banner sits below the photo and the flag covers the top-right corner, so keep the face clear of that corner.

## Online accounts and multiplayer

Multiplayer tables use Supabase Realtime. Accounts use a Supabase database table: run `database/supabase-setup.sql` once, then put the project URL and public key in `const DBCFG={url:"",key:""};` near the top of the script in `index.html`. Without that setup, accounts are saved on each device only. Then run `database/paused-tests.sql` once to let logged-in friends pause a Test at stumps (by majority vote) and resume it from the menu within 7 days.

Free Supabase projects pause after a week with little database activity. The `keep-alive.yml` GitHub Action pings the database regularly to keep it awake.

## Analytics

Visits and game events are counted with [GoatCounter](https://www.goatcounter.com). It's privacy-friendly and uses no cookies. Events include:

- `game-start/<format>/<bots|friends>` and `game-end/...`, where the format gets a `-remix` suffix for Remix games;
- `table-created` and `table-joined`;
- `share-result`, `app-installed` and `ios-install-help`.
