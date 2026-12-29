# To do

Tried in the mockup first (`mockup/index.html`), then moved to the addon together.

## Move to the addon
- [ ] Grey the small icons during the global cooldown, except Judgement, which can be cast during it.
- [ ] White frame on the spell that will probably go off next, all the time in a fight (being tried in the mockup).
- [ ] Taking turns (being tried in the mockup): two of three tries go to "seal, Holy Strike, Judgement", the third to "Holy Shield, Consecration, Holy Strike" with only those switched on. Other seals: every second try. Openings about halved in simulated fights, Holy Strikes about the same. The Judgement key casts a third sequence, "Judgement, seal", and the attack key checks that one for 24 tries after it and 1 in 16 later in that fight. Without it the first sequence can get stuck without a seal.

## To decide
- [ ] Smart start (being tried in the mockup). Outside combat and just before the fight locks the buttons, as long as no list has been used: with more than 8 seconds left on the seal of Righteousness the first list starts at Holy Strike (Holy Strike, Judgement, seal); with another seal the seal comes after as many Holy Strikes as fit in its time left. The second list starts at the first of its other spells that is ready within 1.5 seconds. Without a seal the second list starts at Holy Strike and only 4 tries go to the first list alone, so nothing slips in before Holy Strike. A seal key puts the first list back to starting with the seal. If the seal ran out before the pull, start the lists over (the addon now misses that). In chains of short fights: about 10% more Holy Strikes, the first after 0.6 seconds instead of 2.1.
- [ ] The automatic order (being tried in the mockup): "Holy Strike first", and while Consecration is on "taking turns" with the second list Consecration, Holy Strike, Holy Shield, Consecration, Holy Strike, Holy Shield, Holy Strike (about 0.4 more Holy Strikes a minute than plain turns, for the same number of other casts). Switching Consecration on in a fight starts the second list with it.
- [ ] Fewer tries for only the seal after a seal key (now 20, about 2 seconds).

## To check in the game
- [ ] The attack key also casts when it comes up (2.4.0).
- [ ] The red SEAL warning (2.5.0).

## Not possible
- Every press tries all spells. Tested in the game: a macro with Holy Shield and Holy Strike stops at Holy Shield while it is on cooldown.
- Another order of single spells for more seal uptime: about 4,600 orders simulated, none clearly better. More uptime costs Holy Strikes.
- Skipping Holy Shield or Consecration for a while after their own keys: simulated, makes the openings bigger, and those keys hardly matter to them anyway.
- Estimating the cooldown of Holy Strike: secure code sees no cooldowns, time or results of a press, and its auto-hide timer only starts after the mouse has been over the frame. A simulated 6-second beat mostly traded other casts for Holy Strikes anyway.
