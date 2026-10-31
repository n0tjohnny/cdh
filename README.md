# cdh - Change Directory History

`cdh` is a small shell function for Zsh and Bash. It remembers the directories you work in and lets you jump back to them by number, or with fuzzy search if you have fzf.

## Install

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
| `cdh config` | Show the settings and version |
| `cdh help` | Show help |

Directories are tracked automatically when you `cd`. By default only the project root is stored: the nearest parent with a `.git`, `.hg`, `package.json`, `Cargo.toml`, `go.mod`, `pom.xml` or `Makefile`.

## Settings

Set these before sourcing the script.

| Variable | Default | Meaning |
|----------|---------|---------|
| `DIR_HISTORY_FILE` | `~/.dir_history` | History file |
| `CDH_AUTO_TRACK` | `1` | `0` turns off automatic tracking |
| `CDH_AUTO_TRACK_ROOT_ONLY` | `1` | `0` stores every directory you visit |
| `CDH_MAX_HISTORY` | `100` | Maximum entries kept |
| `CDH_USE_FZF` | `1` | `0` ignores fzf even if installed |

fzf is optional.

## License

GPL-3.0
