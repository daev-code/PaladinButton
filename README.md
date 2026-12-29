# Paladin Button

One attack button for paladin tanks on the Forever client with Turtle-style classes (Holy Strike; Judgement uses up the seal).

- **Attack:** every press tries one spell: seal or Judgement, Holy Strike, Holy Shield. A spell on cooldown costs one press and never blocks the others.
- **Switch seal:** Righteousness or Wisdom, with Shift Light. With Wisdom and Light it doesn't judge. Press twice to put the same seal up again.
- **Consecration on / off:** casts it now, and the attack key keeps it going until you press it again after attacking or the fight ends.
- **Main tank / off-tank:** off-tank leaves out Holy Shield. Also by clicking the Holy Shield icon, and in combat.

Addons can't choose spells by mana, health or buffs in combat. Small icons at the button's sides suggest another seal instead.

The button shows the chosen seal, the time left on it, the cooldowns of its spells and a flash when one is cast. Without a seal in a fight it turns grey with a dull red edge. It fades when idle.

Right-click the button or type `/paladinbutton` for keys, settings and help. Install: copy the `PaladinButton` folder to `Interface/AddOns`.

Test (simulated fights with the client's own cast sequence code; needs Python with lupa and Blizzard's UI source):

    python -I tests/test_button.py PaladinButton <ui source>/Interface/AddOns
