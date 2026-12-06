#!/usr/bin/env bash
#
# cdh - Change Directory History | @n0tjohnny

CDH_VERSION="3.1.0"
# External tools are called as `command <tool>` and cd as `builtin cd`, so a user's
# aliases or functions (mv -i, rm -i, a cd wrapper) never change what cdh does.

_CDH_EMPTY_MSG="No history. Use 'cdh add' to start tracking."

# Resolve file locations from the environment on every call (no forks), so changing
# DIR_HISTORY_FILE or XDG_CONFIG_HOME mid-session takes effect immediately
_cdh_paths() {
    _CDH_HISTORY="${DIR_HISTORY_FILE:-$HOME/.dir_history}"
    _CDH_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/cdh/config"
}

# Keep the area plus <levels> folders below it. The area is a folder directly inside
# $HOME, or directly inside / for paths outside home. Shallower paths are kept as they are.
_cdh_trim() {
    local dir="$1" keep="$2" out rest part i=0
    if [[ "$dir" == "$HOME" || "$dir" == "$HOME"/* ]]; then
        out=$HOME rest=${dir#"$HOME"}
    else
        out="" rest=$dir
    fi
    rest=${rest#/}
    while [[ -n "$rest" && $i -le $keep ]]; do
        part=${rest%%/*}
        out="$out/$part"
        if [[ "$rest" == */* ]]; then rest=${rest#*/}; else rest=""; fi
        i=$((i + 1))
    done
    printf '%s\n' "${out:-/}"
}

# Add directory to history
_cdh_add() {
    local dir="$1"
    _cdh_paths
    local max_history="${CDH_MAX_HISTORY:-100}"
    
    # Skip if already in history
    [[ -s "$_CDH_HISTORY" ]] && command grep -Fxq "$dir" "$_CDH_HISTORY" && return 0
    
    # Create file if needed
    [[ ! -f "$_CDH_HISTORY" ]] && command touch "$_CDH_HISTORY"
    
    # Add to history
    printf '%s\n' "$dir" >> "$_CDH_HISTORY"
    
    # Trim if too long
    local lines
    lines=$(command wc -l < "$_CDH_HISTORY" | command tr -d ' ')
    if [[ $lines -gt $max_history ]]; then
        command tail -n "$max_history" "$_CDH_HISTORY" > "${_CDH_HISTORY}.tmp"
        command mv "${_CDH_HISTORY}.tmp" "$_CDH_HISTORY"
    fi
}

# Settings file: plain key=value lines, parsed as text and never sourced
_cdh_config_get() {
    local line
    _cdh_paths
    [[ -f "$_CDH_CONFIG" ]] || return 0
    while IFS= read -r line || [[ -n "$line" ]]; do
        line=${line%$'\r'}
        if [[ "$line" == "$1="* ]]; then
            echo "${line#*=}"
            return 0
        fi
    done < "$_CDH_CONFIG"
}

# Replace or append key=value, keeping every other line
_cdh_config_set() {
    local line found=0
    _cdh_paths
    command mkdir -p "${_CDH_CONFIG%/*}" || return 1
    {
        if [[ -f "$_CDH_CONFIG" ]]; then
            while IFS= read -r line || [[ -n "$line" ]]; do
                if [[ "${line%$'\r'}" == "$1="* ]]; then
                    [[ $found == 0 ]] && echo "$1=$2"
                    found=1
                else
                    printf '%s\n' "$line"
                fi
            done < "$_CDH_CONFIG"
        fi
        [[ $found == 1 ]] || echo "$1=$2"
    } > "$_CDH_CONFIG.tmp" && command mv "$_CDH_CONFIG.tmp" "$_CDH_CONFIG"
}

# Effective save mode: a number of levels (1-9) or "all". A missing or unknown saved value
# means 1 level. A non-empty CDH_AUTO_TRACK_ROOT_ONLY wins: 1 = use levels, anything else = all.
_cdh_mode() {
    local mode
    mode=$(_cdh_config_get mode)
    case "$mode" in [1-9]|all) ;; *) mode=1 ;; esac
    if [[ -n "${CDH_AUTO_TRACK_ROOT_ONLY:-}" ]]; then
        if [[ "$CDH_AUTO_TRACK_ROOT_ONLY" != "1" ]]; then
            mode=all
        elif [[ "$mode" == "all" ]]; then
            mode=1
        fi
    fi
    echo "$mode"
}

_cdh_mode_label() {
    case "$1" in
        all) echo "every directory" ;;
        1) echo "1 level below the area" ;;
        *) echo "$1 levels below the area" ;;
    esac
}

# Shorten every entry to <levels>, keeping the first of each and the order
_cdh_collapse() {
    local levels="$1" dir short count=0
    _cdh_paths
    : > "$_CDH_HISTORY.tmp"
    while IFS= read -r dir; do
        short=$(_cdh_trim "$dir" "$levels")
        [[ "$short" != "$dir" ]] && count=$((count + 1))
        command grep -Fxq -- "$short" "$_CDH_HISTORY.tmp" || printf '%s\n' "$short" >> "$_CDH_HISTORY.tmp"
    done < "$_CDH_HISTORY"
    command mv "$_CDH_HISTORY.tmp" "$_CDH_HISTORY" && echo "✓ Shortened $count entries"
}

# Save the mode (1-9 or all); a shallower mode offers to shorten existing entries
_cdh_set_mode() {
    local mode="$1" dir short reply count=0
    _cdh_paths

    if [[ ! "$mode" =~ ^([1-9]|all)$ ]]; then
        echo "Error: Unknown save mode: $mode (use 1-9 or all)" >&2
        return 1
    fi
    _cdh_config_set mode "$mode" || return 1
    echo "✓ Save mode: $(_cdh_mode_label "$mode")"
    if [[ -n "${CDH_AUTO_TRACK_ROOT_ONLY:-}" ]]; then
        echo "Note: CDH_AUTO_TRACK_ROOT_ONLY is set and overrides this choice" >&2
    fi
    [[ "$mode" != "all" && -s "$_CDH_HISTORY" ]] || return 0

    while IFS= read -r dir; do
        short=$(_cdh_trim "$dir" "$mode")
        if [[ "$short" != "$dir" ]]; then
            [[ $count == 0 ]] && echo "These entries are deeper than that and would be shortened:"
            printf '  %s -> %s\n' "$dir" "$short"
            count=$((count + 1))
        fi
    done < "$_CDH_HISTORY"
    [[ $count -gt 0 ]] || return 0

    if ! _cdh_interactive; then
        echo "Run 'cdh config $mode' in a terminal to shorten them."
        return 0
    fi
    printf 'Shorten them? [y/N] '
    IFS= read -r reply || reply=""
    if [[ "$reply" == [yY] ]]; then
        _cdh_collapse "$mode"
    fi
}

# Menu to pick the save mode; Enter keeps the current one
_cdh_prompt_mode() {
    local current reply n
    current=$(_cdh_mode)
    echo "Save mode:"
    for n in 1 2 3; do
        printf '  %s) %s%s\n' "$n" "$(_cdh_mode_label "$n")" "$([[ "$current" == "$n" ]] && echo '  [current]')"
    done
    printf '  4) every directory%s\n' "$([[ "$current" == "all" ]] && echo '  [current]')"
    echo "  (more levels: cdh config 4..9)"
    while true; do
        printf 'Choice [Enter = keep]: '
        IFS= read -r reply || return 0
        case "$reply" in
            "") return 0 ;;
            [123]) _cdh_set_mode "$reply"; return ;;
            4) _cdh_set_mode all; return ;;
            *) echo "Error: Invalid choice: $reply" >&2 ;;
        esac
    done
}

# True when stdin and stdout are a terminal (tests override this)
_cdh_interactive() {
    [[ -t 0 && -t 1 ]]
}

# Remove entry <n> from the history; the directory on disk is untouched
_cdh_remove_index() {
    local index="$1"
    _cdh_paths
    local total removed
    total=$(command wc -l < "$_CDH_HISTORY" 2>/dev/null | command tr -d ' ')

    if [[ ! "$index" =~ ^[1-9][0-9]{0,8}$ ]] || [[ $index -gt ${total:-0} ]]; then
        echo "Error: Invalid index (must be 1-${total:-0})" >&2
        return 1
    fi

    removed=$(command sed -n "${index}p" "$_CDH_HISTORY")
    command sed -i.bak "${index}d" "$_CDH_HISTORY" && command rm "${_CDH_HISTORY}.bak"
    echo "✓ Removed: $removed"
}

# Numbered listing, marking entries whose directory is gone
_cdh_list() {
    _cdh_paths
    local i=0 dir
    echo "Directory history:"
    while IFS= read -r dir; do
        i=$((i + 1))
        if [[ -d "$dir" ]]; then
            printf "%2d: %s\n" "$i" "$dir"
        else
            printf "%2d: %s [MISSING]\n" "$i" "$dir"
        fi
    done < "$_CDH_HISTORY"
}

# After an install or upgrade, ask for the save mode once, in a real terminal only
_cdh_check_upgrade() {
    local seen intro="cdh updated to"
    seen=$(_cdh_config_get version)
    [[ "$seen" == "$CDH_VERSION" ]] && return 0
    _cdh_interactive || return 0
    # Remember first: if the config cannot be written, asking would repeat on every call
    _cdh_config_set version "$CDH_VERSION" 2>/dev/null || return 0
    [[ "${1:-}" == "config" || -n "${CDH_AUTO_TRACK_ROOT_ONLY:-}" ]] && return 0
    [[ -z "$seen" ]] && intro="Welcome to cdh"
    echo "$intro $CDH_VERSION. Choose how directories are saved (change later with 'cdh config')."
    _cdh_prompt_mode
    echo ""
}

# Main function
cdh() {
    _cdh_paths
    _cdh_check_upgrade "${1:-}"
    
    case "${1:-}" in
        add)
            local target="${2:-$PWD}"
            if [[ ! -d "$target" ]]; then
                echo "Error: Directory not found: $target" >&2
                return 1
            fi
            
            # Mute auto-tracking so the trimmed parent isn't saved too (zsh chpwd / bash prompt)
            local CDH_AUTO_TRACK=0
            builtin cd -- "$target" || return 1
            _CDH_LAST_PWD=$PWD
            _cdh_add "$PWD"
            printf '✓ Added to history: %s\n' "$PWD"
            ;;
            
        remove|rm)
            if [[ -z "${2:-}" ]]; then
                echo "Usage: cdh remove <index>" >&2
                return 1
            fi
            _cdh_remove_index "$2"
            ;;
            
        clean|clear)
            # ":" is required: a bare "> file" runs NULLCMD (cat) in zsh and hangs
            : > "$_CDH_HISTORY"
            echo "✓ History cleared"
            ;;
            
        config)
            if [[ -n "${2:-}" ]]; then
                _cdh_set_mode "$2"
                return
            fi

            local src="default" count=0
            if [[ -n "${CDH_AUTO_TRACK_ROOT_ONLY:-}" ]]; then
                src="CDH_AUTO_TRACK_ROOT_ONLY"
            else
                case "$(_cdh_config_get mode)" in [1-9]|all) src="config file" ;; esac
            fi
            [[ -f "$_CDH_HISTORY" ]] && count=$(command wc -l < "$_CDH_HISTORY" | command tr -d ' ')

            echo "cdh $CDH_VERSION"
            echo "  Save mode: $(_cdh_mode_label "$(_cdh_mode)") ($src)"
            echo "  History: $_CDH_HISTORY"
            echo "  Entries: $count"
            echo "  Config: $_CDH_CONFIG"
            echo "  CDH_AUTO_TRACK: ${CDH_AUTO_TRACK:-1} (1=enabled, 0=disabled)"
            echo "  CDH_MAX_HISTORY: ${CDH_MAX_HISTORY:-100}"
            echo "  CDH_USE_FZF: ${CDH_USE_FZF:-1} (1=use fzf if available, 0=disabled)"
            _cdh_interactive || return 0
            echo ""
            _cdh_prompt_mode
            ;;
            
        help|-h|--help)
            command cat << 'EOF'
cdh - Directory history navigator

Usage:
    cdh                    - Pick a directory (fzf: ctrl-d removes; list: d<n> removes)
    cdh <index>            - Change to directory at index
    cdh add [dir]          - Add directory to history
    cdh remove <index>     - Remove entry at index
    cdh clean              - Clear history
    cdh config [1-9|all]   - Show settings / choose how many levels to save
    
Environment variables:
    DIR_HISTORY_FILE           - History file path (default: ~/.dir_history)
    CDH_AUTO_TRACK             - Auto-track on cd (default: 1)
    CDH_AUTO_TRACK_ROOT_ONLY   - 1=save by levels, 0=every dir; overrides 'cdh config'
    CDH_MAX_HISTORY            - Max entries (default: 100)
    CDH_USE_FZF                - Use fzf for selection (default: 1)
EOF
            ;;
            
        [0-9]*)
            # Jump to index
            if [[ ! -s "$_CDH_HISTORY" ]]; then
                echo "$_CDH_EMPTY_MSG" >&2
                return 1
            fi
            
            local index="$1"
            local total
            total=$(command wc -l < "$_CDH_HISTORY" | command tr -d ' ')

            # Reject "1abc", "1 2", "007" and huge numbers before any arithmetic
            if [[ ! "$index" =~ ^[1-9][0-9]{0,8}$ ]]; then
                echo "Error: Invalid index: $index" >&2
                return 1
            fi

            if [[ $index -gt $total ]]; then
                echo "Error: Index out of range (1-$total)" >&2
                return 1
            fi
            
            local target
            target=$(command sed -n "${index}p" "$_CDH_HISTORY")
            
            if [[ ! -d "$target" ]]; then
                echo "Error: Directory not found: $target" >&2
                return 1
            fi
            
            builtin cd -- "$target" && echo "✓ #$index: $target"
            ;;
            
        "")
            # Both loops run until the history is empty (or the user leaves)
            # Try fzf if enabled and available
            if [[ "${CDH_USE_FZF:-1}" == "1" ]] && command -v fzf &>/dev/null; then
                local out key selection index target
                # shortcut: cursor resets to the top after ctrl-d; use --bind 'load:pos(N)' (fzf >=0.36) if users complain
                while [[ -s "$_CDH_HISTORY" ]]; do
                    # shellcheck disable=SC2016  # the preview is expanded by fzf's shell, per entry
                    out=$(command nl -w2 -s': ' "$_CDH_HISTORY" | fzf --height 40% --reverse --expect=ctrl-d \
                        --header 'enter: go · ctrl-d: remove' --delimiter=': ' \
                        --preview 'COLUMNS=${FZF_PREVIEW_COLUMNS:-80} ls -ACp -- {2..} 2>/dev/null || echo "Directory not found"' \
                        --preview-window=down:3) || return 0
                    key=${out%%$'\n'*}
                    selection=${out#*$'\n'}
                    if [[ "$key" == "ctrl-d" ]]; then
                        index=${selection%%:*}
                        _cdh_remove_index "${index// /}"
                        continue
                    fi
                    target="${selection#*: }"
                    builtin cd -- "$target" && echo "✓ $target"
                    return
                done
            else
                local reply
                while [[ -s "$_CDH_HISTORY" ]]; do
                    _cdh_list
                    _cdh_interactive || return 0
                    printf 'Number to go, d<n> to remove, Enter or q to quit: '
                    IFS= read -r reply || return 0
                    case "$reply" in
                        d*) _cdh_remove_index "${reply#d}" ;;
                        [0-9]*) cdh "$reply"; return ;;
                        *) return 0 ;;
                    esac
                done
            fi
            echo "$_CDH_EMPTY_MSG"
            ;;
            
        *)
            echo "Unknown command: $1" >&2
            echo "Use 'cdh help' for usage" >&2
            return 1
            ;;
    esac
}

# Auto-tracking function
_cdh_track() {
    [[ "${CDH_AUTO_TRACK:-1}" == "0" ]] && return 0
    
    local mode
    mode=$(_cdh_mode)
    if [[ "$mode" == "all" ]]; then
        _cdh_add "$PWD"
    else
        _cdh_add "$(_cdh_trim "$PWD" "$mode")"
    fi
}

# Setup for zsh
if [[ -n "${ZSH_VERSION:-}" ]]; then
    autoload -U add-zsh-hook 2>/dev/null && add-zsh-hook chpwd _cdh_track
fi

# Setup for bash (requires PROMPT_COMMAND)
if [[ -n "${BASH_VERSION:-}" ]]; then
    _cdh_prompt_command() {
        local exit_code=$?
        # Track only when the folder changed, like zsh's chpwd hook
        if [[ "$PWD" != "${_CDH_LAST_PWD:-}" ]]; then
            _CDH_LAST_PWD=$PWD
            _cdh_track
        fi
        return $exit_code
    }
    
    if [[ "${PROMPT_COMMAND:-}" != *"_cdh_prompt_command"* ]]; then
        PROMPT_COMMAND="_cdh_prompt_command${PROMPT_COMMAND:+;$PROMPT_COMMAND}"
    fi
fi
