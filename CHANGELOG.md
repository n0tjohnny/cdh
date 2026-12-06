# Changelog

## [3.2.0] - 2026-12-06

### Added

- Four sorts: manual (your own order, the default), most recent, most visited, name A-Z. Switch with `ctrl-s` in fzf, `s` in the plain list, or `cdh config sort recent`. The choice is saved.
- Press 1-9 to jump to that folder, in fzf and the plain list. For 10 and up, type `g` and the number in the plain list, or run `cdh 12`.
- In manual order, `shift-up` and `shift-down` in fzf move the highlighted folder.
- The installer asks for the save mode and sort when run in a terminal.

### Changed

- Numbers follow the sort on screen: `cdh 2` and `cdh remove 2` mean the second folder you see.
- The fzf list is only as tall as your history, with a bigger preview below. Very short terminals hide the preview so the list fits.
- Folders in your home show as `~/…`.
- A full list drops the folder visited longest ago, not the oldest line.
- The history file stores each folder's last visit and visit count as `time<TAB>visits<TAB>path`. Old files still work and are upgraded on the next change. Older cdh can't read the new lines, so clear the history before downgrading.

### Fixed

- Removing a folder in fzf keeps the cursor where it was.
- Terminals saving at once, like tabs opening together, no longer wipe the history.
- Empty lines in the history no longer show as nameless folders, and a last line without a newline can be picked.
- `cdh clean` no longer says it cleared the history when it couldn't write it.

## [3.1.0] - 2026-12-06

### Added

- Remove a folder from the list where you pick it: `ctrl-d` in fzf, or `d` and its number (`d3`) in the plain list. The folder on disk stays.
- `cdh config` sets how deep cdh remembers: 1, 2 or 3 levels below the area (like `~/workspace` or `~/Documents`), or every folder. `cdh config 2` or `cdh config all` skips the prompt.
- Picking fewer levels lists the entries it would shorten (`from -> to`) and asks first.
- The first `cdh` after an install or update asks this once.
- Install or update with one command (see the README). From a clone, `./install.sh` installs that copy.

### Changed

- cdh no longer checks for `.git`, `package.json` or other project files. It saves one level below the area by default, so `~/workspace/cdh/tests` becomes `~/workspace/cdh`, and a `package.json` in your home no longer turns everything into `~`.
- `cdh add` saves exactly the folder you give it.
- The fzf preview shows what is inside the folder.
- `CDH_AUTO_TRACK_ROOT_ONLY` still works and overrides `cdh config`: `1` saves by levels, `0` saves every folder.

### Fixed

- The fzf preview works for folders with spaces.
- In bash, cdh only does work when you change folders, not on every prompt.
- Aliases like `mv -i` or `rm -i` no longer make cdh ask "overwrite?".
- `cdh add` no longer also saves a shortened parent when auto-tracking is on.
- In the plain list, `q` or any other text quits. Before, only Enter did.
- In zsh, folder names with a backslash save correctly.
- The installer adds its `source` line when your startup file loads a different copy of cdh, and warns about the old line. Before, it said "Already loaded" and the old copy kept running. It writes to `$ZDOTDIR/.zshrc` when `ZDOTDIR` is set.
- The README install command fails visibly when the download fails.

## [3.0.0] - 2026-10-30

- Jump back to recent folders by number or with fzf. cdh saves folders automatically when you `cd` into them.

[3.1.0]: https://github.com/n0tjohnny/cdh/compare/v3.0.0...v3.1.0
[3.0.0]: https://github.com/n0tjohnny/cdh/releases/tag/v3.0.0
