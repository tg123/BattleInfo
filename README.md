# BattleInfo

Enrich your battleground information

Curseforge Download: https://www.curseforge.com/wow/addons/battleinfo

## Features

On top of the screen during a battleground:

 * Number of players of each team. Hover for classes, average rank and the largest realm, click to tell your team, hold Alt and drag to move
 * Time elapsed
 * Spirit healer timer

Elsewhere:

 * Time left to enter below the battleground ready window
 * Class colors on the score board, and team composition when hovering its faction tabs
 * Class colors on the battlefield map, except where the client already has them
 * Leaves the battleground automatically some seconds after it ends
 * Win rate of today, yesterday, this week, last week and lifetime for each battleground, next to the honor or PvP tab

During a match the client may not let addons send chat. Then type `/i` and a space in the chat box, click the number and press Enter.

## Commands

 * `/bi` opens the options
 * `/bi fontsize 14` changes the text size on top of the screen, `0` restores the default

## Translations

Translations live in this repository: `locales.lua` for the addon, and the `Title` and `Notes` lines of `BattleInfo.toc` for the addon list. Send a pull request to improve them. `ci/run.lua` fails when a language misses a phrase.

## Tests

A git checkout linked into `Interface\AddOns` also loads the files in `tests`, which the released package does not have.

 * `/battleinfotest` in the open world checks the client APIs and simulates a battleground
 * `/battleinfotest` inside a battleground checks the live data instead
 * `lua5.1 ci/run.lua` runs the same tests offline against stubs of the Forever and Classic clients. Pull requests have to pass it
