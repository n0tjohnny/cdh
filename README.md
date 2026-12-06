# cdh - Change Directory History

`cdh` is a small shell function for Zsh and Bash. It remembers the directories you work in and lets you jump back to them by number, or with fuzzy search if you have fzf.

## Install

```bash
curl -fsSL https://github.com/n0tjohnny/cdh/releases/latest/download/install.sh -o /tmp/cdh-install.sh && sh /tmp/cdh-install.sh
```

Run it again to update. From a clone, use `./install.sh`. Open a new terminal afterwards.

Or by hand:

```bash
mkdir -p ~/.local/share/cdh
cp cdh.zsh ~/.local/share/cdh/cdh.zsh
echo 'source ~/.local/share/cdh/cdh.zsh' >> ~/.zshrc   # or ~/.bashrc
```

## Commands

| Command | What it does |
|---------|--------------|
| `cdh` | Pick a directory with fzf, or list the history without it |
| `cdh <n>` | Go to entry number n |
| `cdh add [dir]` | Go to dir (default: here) and track it |
| `cdh remove <n>` | Remove entry n (`rm` also works) |
| `cdh clean` | Clear the history (`clear` also works) |
| `cdh config [1-9\|all]` | Show the settings, or set the save mode |
| `cdh help` | Show help |

To remove an entry while picking, press `ctrl-d` in fzf, or type `d<n>` in the list. The directory itself is not touched.

Directories are tracked automatically when you `cd`. By default cdh stores one level below the area, a directory directly in your home or in `/`: `~/workspace/cdh/tests` is stored as `~/workspace/cdh`. `cdh config` sets 1 to 9 levels, or `all` for every directory.

## Settings

Set these before sourcing the script.

| Variable | Default | Meaning |
|----------|---------|---------|
| `DIR_HISTORY_FILE` | `~/.dir_history` | History file |
| `CDH_AUTO_TRACK` | `1` | `0` turns off automatic tracking |
| `CDH_AUTO_TRACK_ROOT_ONLY` | unset | `1` stores by levels, `0` every directory; overrides `cdh config` |
| `CDH_MAX_HISTORY` | `100` | Maximum entries kept |
| `CDH_USE_FZF` | `1` | `0` ignores fzf even if installed |

fzf is optional. See [CHANGELOG.md](CHANGELOG.md) for changes.

## License

GPL-3.0
