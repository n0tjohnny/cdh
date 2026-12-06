# Changelog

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
