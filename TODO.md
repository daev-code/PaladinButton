# To do

Ideas are tried in the mockup first (`mockup/index.html`), then moved to the addon together.

## To check in the game
- [ ] The attack key also casts when it comes up (2.4.0).
- [ ] The red SEAL warning (2.5.0).
- [ ] The two lists, the smart start, the white frame on the next spell and the grey icons (3.0.1).
- [ ] Consecration with tries of its own (3.1.0).

## To decide
- [ ] Fewer tries for only the first list after a seal key (now 20, about 2 seconds).

## Not possible
- Every press tries all spells. Tested in the game: a macro with Holy Shield and Holy Strike stops at Holy Shield while it is on cooldown.
- Another order of single spells for more seal uptime: about 4,600 orders simulated, none clearly better. More uptime costs Holy Strikes.
- Skipping Holy Shield or Consecration for a while after their own keys: simulated, makes the openings bigger, and those keys hardly matter to them anyway.
- Estimating the cooldown of Holy Strike: secure code sees no cooldowns, time or results of a press, and its auto-hide timer only starts after the mouse has been over the frame. A simulated 6-second beat mostly traded other casts for Holy Strikes anyway.
