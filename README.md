# cdh - Change Directory History

<p align="center">
  <img width="627" height="305" alt="image"
    src="https://github.com/user-attachments/assets/17bd93e0-5d3c-4460-b275-341627af2bb8" />
</p>



`cdh` is a small shell function for Zsh and Bash. It remembers the directories you work in and lets you jump back to them by number, or with fuzzy search if you have fzf.

## Install

```bash
curl -fsSL https://github.com/n0tjohnny/cdh/releases/latest/download/install.sh -o /tmp/cdh-install.sh && sh /tmp/cdh-install.sh
```

Run it again to update. From a clone, use `./install.sh`. Then open a new terminal.

Or by hand:

```bash
mkdir -p ~/.local/share/cdh
cp cdh.zsh ~/.local/share/cdh/cdh.zsh
echo 'source ~/.local/share/cdh/cdh.zsh' >> ~/.zshrc   # or ~/.bashrc
```

## Commands

| Command | What it does |
|---------|--------------|
| `cdh` | Show your directories and pick one |
| `cdh 3` | Go to directory 3 |
| `cdh add [dir]` | Go to a directory and add it to the list (default: where you are) |
| `cdh remove 3` | Take directory 3 off the list (`rm` also works) |
| `cdh clean` | Empty the list (`clear` also works) |
| `cdh config` | Show your settings |
| `cdh config sort` | Choose the order of the list |
| `cdh help` | Show help |

With the list open:

| Key | What it does |
|-----|--------------|
| `1` to `9` | Go to that directory right away |
| `ctrl-s` | Change the order |
| `ctrl-d` | Take the directory off the list. It stays on your disk. |
| `shift-up` / `shift-down` | Move it up or down, when the list is in your own order |

Without fzf the keys are `s` to change the order, `d3` to take directory 3 off, and `g12` to go to directory 12.

The list can be in your own order (the default), last used first, most used first, or A to Z. The numbers always match what you see.

cdh adds directories by itself when you `cd`. It saves the project directory, so `~/workspace/cdh/tests` is saved as `~/workspace/cdh`. To save deeper, use `cdh config 2` (up to 9), or `cdh config all` to save every directory as it is.

## Settings

Put these in your shell startup file, above the line that loads cdh.

| Variable | Default | What it does |
|----------|---------|--------------|
| `DIR_HISTORY_FILE` | `~/.dir_history` | Where the list is kept |
| `CDH_AUTO_TRACK` | `1` | `0` stops cdh from adding directories by itself |
| `CDH_AUTO_TRACK_ROOT_ONLY` | unset | `1` saves projects, `0` every directory. Wins over `cdh config` |
| `CDH_MAX_HISTORY` | `100` | How many directories to keep. When full, the one you used longest ago goes |
| `CDH_USE_FZF` | `1` | `0` skips fzf even if you have it |

Works in Bash and Zsh on Linux. fzf is optional, 0.36 or newer: Debian 12+, Ubuntu 24.04+, Fedora 43+, Arch. Older fzf gets the plain list. See [CHANGELOG.md](CHANGELOG.md) for what changed.

## License

GPL-3.0
