# To do

Tried in the mockup first (`mockup/index.html`), then moved to the addon together.

## Move to the addon
- [ ] Grey the small icons during the global cooldown, except Judgement, which can be cast during it.
- [ ] White frame on the spell that will probably go off next, all the time in a fight (being tried in the mockup).
- [ ] Taking turns (being tried in the mockup): two of three tries go to "seal, Holy Strike, Judgement", the third to "Holy Shield, Consecration, Holy Strike" with only those switched on. Other seals: every second try. Openings about halved in simulated fights, Holy Strikes about the same. The Judgement key must start the first sequence again, or it can get stuck without a seal.

## To decide
- [ ] Fewer tries for only the seal after a seal key (now 20, about 2 seconds).

## To check in the game
- [ ] The attack key also casts when it comes up (2.4.0).
- [ ] The red SEAL warning (2.5.0).

## Not possible
- Every press tries all spells. Tested in the game: a macro with Holy Shield and Holy Strike stops at Holy Shield while it is on cooldown.
- Another order of single spells for more seal uptime: about 4,600 orders simulated, none clearly better. More uptime costs Holy Strikes.
