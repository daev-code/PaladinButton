# Paladin Button

One attack button for paladin tanks on the Forever client with Turtle-style classes (Holy Strike; Judgement uses up the seal).

- **Attack:** every press tries one spell: seal or Judgement, Holy Strike, Holy Shield. A spell on cooldown costs one press and never blocks the others. Hold Shift to add Consecration.
- **Switch seal:** Righteousness or Wisdom, with Shift Light. With Wisdom and Light it doesn't judge. Press twice to put the same seal up again.
- **Judge Wisdom:** seal and Judgement once, with Shift Seal of the Crusader. Attacking then goes on with the chosen seal.

Addons can't choose spells by mana, health or buffs in combat. Small icons at the button's sides suggest another seal instead.

Right-click the button or type `/paladinbutton` for keys, settings and help. Install: copy the `PaladinButton` folder to `Interface/AddOns`.

Test (simulated fights with the client's own cast sequence code; needs Python with lupa and Blizzard's UI source):

    python -I tests/test_button.py PaladinButton <ui source>/Interface/AddOns
