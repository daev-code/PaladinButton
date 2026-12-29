# Paladin Button

One attack key for paladin tanks on the Forever client with Turtle-style classes (Holy Strike; Judgement uses up the seal).

- **Attack:** every press tries two spells, one when the key goes down and one when it comes up. They come from two short lists that each move on when their spell was cast: seal, Holy Strike, Judgement; and Holy Shield with Holy Strikes. Holy Strike comes first. While it's on, Consecration gets every third try, and the first free moment after the pull or after switching it on.
- **Smart start:** just before a fight the addon can still see the seal and the cooldowns. With a seal that's still up you start with Holy Strike and Judgement, otherwise with the seal and then Holy Strike.
- **Your own seal keys:** they cast the seal as always, and the attack key then keeps that one up. It only judges Righteousness by itself. Judge the others with your own Judgement key; the attack key puts the seal up again. That key casts a list of its own (Judgement, seal), so the addon knows when a seal was really used up. The addon finds these keys on the action bars and redirects them to its own button, so in a fight a click on the bar doesn't count.
- **Consecration on / off** and **Holy Shield on / off** (off-tanking): what the attack key includes. Both stay as you set them.

Addons can't choose spells by mana, health or buffs in combat. Small icons at the button's sides suggest another seal instead.

The button shows the seal and its time left, the cooldowns, the global cooldown, and a white frame around the spell that will probably go off next. The small icons are grey during the global cooldown. The first small icon is the seal, bright when it's due. Without a seal in a fight it turns grey with a dull red edge. If the seal ran out or was dispelled before it was judged, the attack key can't put it up again by itself; the icon then turns red and says SEAL: press your seal key once. It fades when idle.

Right-click the button or type `/paladinbutton` for keys, settings and help. Install: copy the `PaladinButton` folder to `Interface/AddOns`.

Test (simulated fights with the client's own cast sequence code; needs Python with lupa and Blizzard's UI source):

    python -I tests/test_button.py PaladinButton <ui source>/Interface/AddOns

Mockup: open `mockup/index.html` in a browser to try the keys, the order of the spells and the look without the game. It has its own copy of the rules, so change it together with the addon.
