# cdh - Change Directory History

`cdh` is a small shell function for Zsh and Bash. It remembers the directories you work in and lets you jump back to them by number, or with fuzzy search if you have fzf.

## Install

```bash
curl -fsSL https://github.com/n0tjohnny/cdh/releases/latest/download/install.sh -o /tmp/cdh-install.sh && sh /tmp/cdh-install.sh
```

This downloads the latest release to `~/.local/share/cdh/` (or `$XDG_DATA_HOME/cdh/`) and adds one `source` line to the startup file of your login shell (`~/.zshrc` or `~/.bashrc`; for other shells it prints the line to add). From a clone, run `./install.sh` instead to install that copy. Running it again updates cdh and shows the version change. Open a new terminal afterwards.

To install by hand instead:

```bash
mkdir -p ~/.local/share/cdh
cp cdh.zsh ~/.local/share/cdh/cdh.zsh
echo 'source ~/.local/share/cdh/cdh.zsh' >> ~/.zshrc   # or ~/.bashrc
```

See [CHANGELOG.md](CHANGELOG.md) for what changed in each version.

## Commands

| Command | What it does |
|---------|--------------|
| `cdh` | Pick a directory with fzf (`ctrl-d` removes the highlighted entry), or list the history and type `n` to go or `d<n>` to remove |
| `cdh <n>` | Go to entry number n |
| `cdh add [dir]` | Go to dir (default: here) and save exactly that folder |
| `cdh remove <n>` | Remove entry n (`rm` also works) |
| `cdh clean` | Clear the history (`clear` also works) |
| `cdh config [1-9\|all]` | Show the settings and choose how many levels to save; a number or `all` switches without asking |
| `cdh help` | Show help |

Directories are saved automatically when you `cd`. By default cdh keeps one level below the area: an area is a folder directly in your home (`~/workspace`, `~/Documents`), or directly in `/` outside home (`/tmp`).

| You enter | Saved (1 level, default) |
|-----------|--------------------------|
| `~/workspace/cdh/tests` | `~/workspace/cdh` |
| `~/Documents/robo/audios` | `~/Documents/robo` |
| `~/Downloads` | `~/Downloads` |
| `/tmp/x/y` | `/tmp/x` |

Removing an entry only removes it from the history; the directory on disk is untouched.

### Save mode

Run `cdh config` to choose 1, 2 or 3 levels, or every directory you enter; `cdh config 5` sets up to 9 levels. The choice is stored in `~/.config/cdh/config` (`$XDG_CONFIG_HOME/cdh/config`). Choosing fewer levels lists the saved entries it would shorten (`from -> to`) and asks first. After installing or upgrading, the first `cdh` you run in a terminal asks once.

## Settings

Set these before sourcing the script.

| Variable | Default | Meaning |
|----------|---------|---------|
| `DIR_HISTORY_FILE` | `~/.dir_history` | History file |
| `CDH_AUTO_TRACK` | `1` | `0` turns off automatic tracking |
| `CDH_AUTO_TRACK_ROOT_ONLY` | unset | `1` save by levels, `0` every directory; overrides `cdh config` |
| `CDH_MAX_HISTORY` | `100` | Maximum entries kept |
| `CDH_USE_FZF` | `1` | `0` ignores fzf even if installed |

fzf is optional.

## License

GPL-3.0
