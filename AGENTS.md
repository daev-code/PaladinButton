# AGENTS.md - PaladinButton

One attack key for paladin tanks on the WoW Forever client. What it does for players (keys, the
button, settings) is in `README.md`; this file covers internals and how to work on it.

Files:

- `PaladinButton/`: the addon (`PaladinButton.lua`, `PaladinButton.toc`, `Bindings.xml`, which the
  game loads itself and isn't in the `.toc`, and `glow.tga`)
- `tests/test_button.py`: simulated fights
- `mockup/index.html`: the rules and the look in a browser, with its own copy of the rules
- `TODO.md`: open checks and ideas, and what turned out not to be possible
- `README.md` (user docs), `CONTRIBUTING.md`, this file

## The secure buttons

- Four `SecureActionButtonTemplate` buttons of type `macro`: `PaladinButtonMain` (attack),
  `PaladinButtonSeal` (your own seal and Judgement keys), `PaladinButtonConsecrate` and
  `PaladinButtonRole` (the two switches). Their state is in attributes on the main button.
- The `OnClick` code wrapped around them is restricted code: no braces, no `function`, only what
  the restricted environment offers. It can't see cooldowns, time, buffs or whether a cast worked.
- One press is two clicks (`AnyDown` and `AnyUp`). `useOnKeyDown` tells the game which to act on,
  so the wrapped code sets it on every click.

## The lists

Every try is one step of a `/castsequence`, which the game only moves on when that spell was cast.
`writeMacros` fills them in, without spells the character doesn't have.

| List | Attribute | Holds |
|---|---|---|
| First | `seal-<mode>` | Righteousness: seal, Holy Strike, Judgement. Other seals: the seal and three Holy Strikes |
| Second | `round-S`, or `round-` with Holy Shield off | Holy Shield, Holy Strike, Holy Strike |
| Net | `net` | Judgement, Seal of Righteousness. Cast by your own Judgement key, so it reaches the seal only once Judgement really went off |
| Consecration | `cast-C` | Consecration alone |

- The attack key takes turns: first, second, or first, Consecration, second. `lead` tries go to the
  first list alone at the start of a fight or after a switch, then `burn` tries to Consecration.
  `watch` counts the tries after your Judgement key that partly go to the net.
- The game remembers a place in a sequence by its text. `#` in a list is replaced by a number
  (`variant`, `round`) in the reset part, so another number starts the list again.
- `planned` and `first` replace the second and first list for one fight. `plan` sets them outside
  combat, ten times a second and in `PLAYER_REGEN_DISABLED`, which comes just before the lockdown.
  There it can still read the seal and the cooldowns.
- `ranked` adds a spell's rank only where the game confirms it's the same spell ID, because a
  sequence moves on by ID.

## Your own keys

`findKeys` looks for seals and Judgement on the action bars and among direct spell bindings, and
redirects those keys to `PaladinButtonSeal` with override bindings. The player's own bindings are
never changed. It runs again after a change of keys or bars, never in combat.

## What's on the screen

- Everything visible is on `view`, which isn't secure, so it can change in combat. The click areas
  on the two switches are secure and anchored to the main button: anything a secure frame is
  anchored to is locked in combat too.
- `active` is the seal that's up: a table, `false` for none, `nil` when the game didn't tell. In
  combat it comes from the player's own casts, not from the buff.
- Mana and health can be hidden values. The hints hand them to curves (`C_CurveUtil`) and the game
  sets the visibility, so the addon never compares them. Check other values with `secret()` first.
- The time left on a cooldown is hidden in combat, but not whether it runs. `measure` learns how
  long each one is, and `nextSpell` (the white frame) estimates from that.
- `sealLost` (the red SEAL): the seal is gone and the first list isn't at the seal. The addon can
  see that but can't change the list in combat.

## Settings

`PaladinButtonOptions` (per character): `mode` (letter of the seal), `consecrate`, `offtank`,
`place`, `size`, `hidden`, `noHints`, `noTooltips`, `noRow`, `noFade`, `fizzle`. A missing value
means the default.

## Environment

- Client: WoW Forever (Interface 16001), Lua 5.1, with the modern game API.
- The class spells are not those of the original game: Holy Strike exists and Judgement uses up the
  seal. Holy Strike's 6 seconds are the clock that renews the other seals.

## Working copy vs repo

Edit the files in this repo, not the game's copy. To test, copy the `PaladinButton` folder's
changed files into the game's `Interface\AddOns\PaladinButton` folder and `/reload` in game. Before
copying, check that the game's copy still matches the last commit (for example by comparing
hashes), so you don't overwrite changes made there; if it doesn't, ask first.

The game folder's location is in your local, private instructions. If it isn't there, ask
for it. Never write it into this repo (it's public).

## Rules

- One press may only try to cast. Don't add ways around the game's combat limits.
- UI conventions: prefer buttons and settings over slash commands (slash commands only as
  show/hide/toggle shortcuts); muted, darkened status colours; tooltips after a short delay, with
  a setting to turn them off and the same explanations in the help text.
- Nothing here needs network access; go easy on external APIs.

## Pre-commit checklist

1. Update `README.md` and the help text in the settings window (`HELP`) for any user-visible change,
   and this file for internals (lists, attributes, stored values). Don't repeat one in the other.
2. Keep the mockup's rules the same as the addon's, and `TODO.md` up to date.
3. Keep the header comment in the `.lua` in sync with what the code does.
4. Run `tests/test_button.py` (see `CONTRIBUTING.md`) and extend it for new behaviour. Then verify in
   game, also in a real fight. Say in the report what wasn't tested.
5. Copy the changed files into the game folder and test there, then commit code and docs together.
6. Don't commit scratch notes, logs or downloaded third-party files, such as Blizzard's interface
   code. The repo is public: keep personal details (names, local paths, account or character names)
   out of files and commit messages, and don't name the specific client, launcher, server or realm
   this is played on. Say "WoW Forever" instead.
7. Use [Conventional Commits](https://www.conventionalcommits.org/) for commit messages
   and PR titles (`feat:`, `fix:`, `docs:`, `refactor:`, `chore:`). See `CONTRIBUTING.md`.
8. Before pushing a change players will notice, bump `## Version:` in the `.toc` once
   per push: minor (1.1.0 -> 1.2.0) when there's a `feat:`, patch (1.1.0 -> 1.1.1) for fixes
   only. Docs-only and other changes players don't notice don't need a bump.
