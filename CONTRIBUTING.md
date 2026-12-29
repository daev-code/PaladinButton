# Contributing

Issues and pull requests are welcome.

## Commit messages

This repo uses [Conventional Commits](https://www.conventionalcommits.org/):

```
<type>: <short summary>
```

The usual types are `feat` (new behaviour), `fix` (bug fix), `docs` (README and other docs),
`refactor` (code changes that don't change behaviour) and `chore` (repo setup, tooling).

Pull requests are squash-merged and the PR title becomes the commit message, so please give
the PR a title in the same format, for example `fix: keep the button's place after a reload`.

## Trying ideas

Open `mockup/index.html` in a browser to try the keys, the order of the spells and the look
without the game. It has its own copy of the rules. Try a change there first, then move it to
the addon in the same pull request. `TODO.md` lists open ideas, and things that were tried and
don't work.

## Testing

`tests/test_button.py` plays simulated fights with the real addon and the client's own cast
sequence code. It needs Python with `lupa`, and a copy of the interface code the client ships
with (`Interface/AddOns`). That code belongs to Blizzard, so it isn't in this repo.

    python -I tests/test_button.py PaladinButton <interface code>/Interface/AddOns

The simulation can't show what the game allows in combat, so also try your change in a real
fight (`/reload` first, or a full relog if you changed saved settings or the `.toc`). Say in the
PR what you tested.
