# Paladin Button

One attack key for paladin tanks. Keep pressing it: it puts your seal up and casts Holy
Strike, Judgement, Holy Shield and, if you want, Consecration. For the WoW Forever client
(Interface 16001) with classes where paladins have Holy Strike and Judgement uses up the seal.
Not tested on Blizzard's servers.

## Getting started

1. Right-click the button on your screen, or type `/paladinbutton`.
2. Set a key for **Attack**.
3. Put your seals and Judgement on action bar buttons that have a key. The addon finds those
   keys by itself and lists them in the window.

## Keys

| Key | Does |
|---|---|
| Attack | Keep pressing it. Each press tries two spells, one when the key goes down and one when it comes up. Holy Strike comes first |
| Consecration on / off | Whether the attack key also casts Consecration. It breaks crowd control |
| Holy Shield on / off | Whether the attack key also casts Holy Shield. Off is for off-tanking |
| Your own seal keys | Cast the seal as always. From then on the attack key keeps that one up |
| Your own Judgement key | Judges any seal. The attack key then puts the seal up again |

Both switches stay as you set them, also after a fight. You can click the Holy Shield and
Consecration icons too.

The attack key only judges Seal of Righteousness by itself. In a fight, use your seal and
Judgement *keys*: a click on the action bar isn't noticed.

With a seal already up when you pull, you start with Holy Strike and Judgement. Without one you
start with the seal.

## The button

- **Big icon:** your seal. The bar below it is the time left, and the dark sweep is the global
  cooldown. A grey icon with a dull red edge means no seal is up.
- **Red with `SEAL`:** the seal is gone and the attack key can't put it up by itself. Press your
  seal key once.
- **`OT`:** Holy Shield is off.
- **Small icons:** the seal, Holy Strike, Holy Shield, Judgement and Consecration with their
  cooldowns. The seal is bright when it's due. They're grey during the global cooldown.
- **White frame:** the spell that will probably go off next.
- **Icon on the left:** another seal would help your mana (Wisdom below 25%, back at 40%).
- **Icon on the right:** another seal would help your health (Light below 50%, back at 85%).

The game doesn't let addons choose spells by mana, health or buffs in a fight, so these icons
only suggest. You choose the seal.

## Settings

Right-click the button or type `/paladinbutton`. While the window is open the button doesn't
cast, and you can drag it. The window closes when a fight starts.

| Setting | Default | What it does |
|---|---|---|
| Hide button | Shown | Hides it from the screen. The keys keep working |
| Hide hints | Shown | The icons that suggest another seal |
| Hide tooltips | Shown | The explanations when you hover |
| Hide cooldowns | Shown | The row of small icons |
| Don't fade | Fades | Outside combat and without a target the button fades |
| Size | Normal | Small, normal or large |
| Show cast errors | Hidden | The "not ready yet" message after pressing the attack key, and the sound of a holy spell that fails. That sound is muted for everyone near you too |

Settings are saved per character. On other classes the addon does nothing.

## Install

Add `https://github.com/daev-code/PaladinButton` to your launcher, or `git clone` it into
`Interface\AddOns`. Leave the `.git` folder in place: launchers that install from git need it to
pull updates.

You can also copy the folder to `Interface\AddOns\PaladinButton` yourself, but then you'll need
to update it yourself too.

How it works inside is in [AGENTS.md](AGENTS.md), and how to help is in
[CONTRIBUTING.md](CONTRIBUTING.md).
