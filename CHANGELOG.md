# Changelog

## [3.2.0] - 2026-12-06

### Added

- Sort the list four ways: manual (your own order, the default), most recent first, most visited first, or name A-Z. Press `ctrl-s` in fzf or `s` in the plain list to switch, or run `cdh config sort recent`. cdh remembers your choice.
- Press a number from 1 to 9 to go straight to that folder, in fzf and in the plain list. For 10 and up, type `g` and the number in the plain list, or use `cdh 12`.
- In manual order, `shift-up` and `shift-down` in fzf move the highlighted folder up or down the list.
- The installer asks for the save mode and the sort when you run it in a terminal.

### Changed

- The numbers follow the sort on screen: `cdh 2` and `cdh remove 2` mean the second folder in the list you see.
- The fzf list is only as tall as your history, with a bigger preview of the folder below it. On very short terminals the preview hides so the list still fits.
- Folders in your home show as `~/…`.
- When the list is full, cdh drops the folder you visited longest ago instead of the oldest line.
- The history file now keeps when you last visited each folder and how often, as `time<TAB>visits<TAB>path` lines. Older files keep working and are upgraded on the next change. An older cdh cannot read the new lines, so don't downgrade without clearing the history.

### Fixed

- After you remove a folder in fzf, the cursor stays where it was instead of jumping to the top.
- Terminals saving at the same moment, like tabs opening together, can no longer wipe the history.
- Empty lines in the history file no longer show up as nameless folders, and a last line without a newline can be picked too.
- `cdh clean` no longer says the history was cleared when it could not write it.

## [3.1.0] - 2026-12-06

### Added

- Remove a folder from your list where you pick it: press `ctrl-d` in fzf, or type `d` and its number (like `d3`) in the plain list. Only the list entry goes away. The folder on disk stays.
- Choose how deep cdh remembers: run `cdh config` and pick 1, 2 or 3 levels below the area (like `~/workspace` or `~/Documents`), or every folder. `cdh config 2` or `cdh config all` switches without asking.
- When you pick fewer levels, cdh lists the saved entries it would shorten (`from -> to`) and asks before changing them.
- After you install or update, the first `cdh` you run asks this once.
- Install or update with one command (see the README). From a clone, `./install.sh` installs that copy.

### Changed

- cdh no longer looks for `.git`, `package.json` or other project files to decide what to save. It keeps one level below the area by default, so `~/workspace/cdh/tests` is saved as `~/workspace/cdh`, and a `package.json` in your home folder no longer turns everything into `~`.
- `cdh add` saves exactly the folder you give it.
- The fzf preview shows what is inside the folder.
- `CDH_AUTO_TRACK_ROOT_ONLY` still works and overrides `cdh config`: `1` saves by levels, `0` saves every folder.

### Fixed

- The fzf preview works for folders with spaces in their name.
- In bash, cdh no longer slows down every prompt: it only does work when you change folders.
- Aliases such as `mv -i` or `rm -i` no longer make cdh ask "overwrite?".
- `cdh add` no longer also saves a shortened parent folder when auto-tracking is on.
- In the plain list, `q` or any other text quits; before, only Enter left the prompt.
- In zsh, folder names with a backslash are saved correctly.
- The installer adds its `source` line when your startup file loads a different copy of cdh, and warns about the old line. Before, it said "Already loaded" and the old copy kept running. It also writes to `$ZDOTDIR/.zshrc` when `ZDOTDIR` is set.
- The README install command now fails visibly if the download fails, instead of doing nothing.

## [3.0.0] - 2026-10-30

- Jump back to recent folders by number or with fzf. cdh saves folders automatically when you `cd` into them.

[3.1.0]: https://github.com/n0tjohnny/cdh/compare/v3.0.0...v3.1.0
[3.0.0]: https://github.com/n0tjohnny/cdh/releases/tag/v3.0.0
