#!/usr/bin/env bash
#
# cdh - Change Directory History | @n0tjohnny

CDH_VERSION="3.2.0"
# External tools are called as `command <tool>` and cd as `builtin cd`, so a user's
# aliases or functions (mv -i, rm -i, a cd wrapper) never change what cdh does.

_CDH_EMPTY_MSG="No history. Use 'cdh add' to start tracking."
# A Position as typed: rejects "1abc", "1 2", "007" and numbers too big for shell arithmetic
_CDH_POSITION='^[1-9][0-9]{0,8}$'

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

# History lines are "time<TAB>visits<TAB>path", in manual order. A plain path line
# (cdh 3.1 and older) reads as never visited and is rewritten on the next change.
# This awk rule turns every line into that form; p is the path. A blank line is no entry:
# it is skipped, so it is gone after the next change, and programs count rows themselves (not NR).
# shellcheck disable=SC2016  # $0 is the awk record
_CDH_ROW='$0 == "" { next } { if ($0 !~ /^[0-9]+\t[0-9]+\t/) $0 = "0\t0\t" $0; p = $0; sub(/^[^\t]*\t[^\t]*\t/, "", p) }'

_cdh_rows() {
    _cdh_paths
    [[ -f "$_CDH_HISTORY" ]] || return 0
    command awk -F '\t' "$_CDH_ROW"' { print }' "$_CDH_HISTORY"
}

# Rewrite the history through an awk program; it sees $1 time, $2 visits, p path,
# d = the optional 2nd argument (passed through the environment so backslashes stay literal).
# awk reads the file itself: if it cannot, nothing is replaced. The temp file is per shell ($$),
# so shells writing at once never move each other's half-written file into place.
# shortcut: two writes at the same instant keep only the last (one visit count is lost); add a lock if that ever matters.
_cdh_edit() {
    local src tmp
    _cdh_paths
    src=$_CDH_HISTORY tmp=$_CDH_HISTORY.$$
    [[ -e "$src" ]] || src=/dev/null
    if _CDH_D="${2:-}" command awk -F '\t' -v OFS='\t' 'BEGIN { d = ENVIRON["_CDH_D"] } '"$_CDH_ROW $1" "$src" > "$tmp"; then
        command mv "$tmp" "$_CDH_HISTORY"
    else
        command rm -f "$tmp"
        return 1
    fi
}

# Record a visit: bump time and count, or append a new entry. Over the limit,
# the least recently visited entries go first.
# shellcheck disable=SC2016  # $1/$2/$0 in the awk program are awk fields
_cdh_add() {
    local now max="${CDH_MAX_HISTORY:-100}"
    now=${EPOCHSECONDS:-$(command date +%s)}
    [[ "$max" =~ ^[1-9][0-9]*$ ]] || max=100
    _cdh_edit '{ t[++n] = $1; c[n] = $2; q[n] = p; if (p == d) hit = n }
        END {
            if (hit) { t[hit] = '"$now"'; c[hit]++ } else { n++; t[n] = '"$now"'; c[n] = 1; q[n] = d }
            for (k = n - '"$max"'; k > 0; k--) {
                m = 0
                for (i = 1; i <= n; i++) if (!(i in gone) && (!m || t[i] + 0 < t[m] + 0)) m = i
                gone[m] = 1
            }
            for (i = 1; i <= n; i++) if (!(i in gone)) print t[i], c[i], q[i]
        }' "$1"
}

# Sort orders for the list, in ctrl-s cycle and menu order; the first is the default.
# The numbers shown always follow the current sort.
_CDH_SORTS=(manual recent visits name)

_cdh_sort_label() {
    case "$1" in
        manual) echo "manual order" ;;
        recent) echo "most recent first" ;;
        visits) echo "most visited first" ;;
        name) echo "name A-Z" ;;
    esac
}

# The saved sort, or the default when unset or unknown
_cdh_sort() {
    local s want
    want=$(_cdh_config_get sort)
    for s in "${_CDH_SORTS[@]}"; do [[ "$s" == "$want" ]] && { echo "$s"; return 0; }; done
    for s in "${_CDH_SORTS[@]}"; do echo "$s"; return 0; done
}

_cdh_sort_next() {
    local s cur first="" take=0
    cur=$(_cdh_sort)
    for s in "${_CDH_SORTS[@]}"; do
        [[ -z "$first" ]] && first=$s
        [[ $take == 1 ]] && { echo "$s"; return 0; }
        [[ "$s" == "$cur" ]] && take=1
    done
    echo "$first"
}

_cdh_set_sort() {
    local s
    for s in "${_CDH_SORTS[@]}"; do
        if [[ "$s" == "$1" ]]; then
            _cdh_config_set sort "$s" && echo "✓ Sort: $(_cdh_sort_label "$s")"
            return
        fi
    done
    echo "Error: Unknown sort: $1 (use ${_CDH_SORTS[*]})" >&2
    return 1
}

# Menu to pick the sort; Enter keeps the current one
_cdh_prompt_sort() {
    local current reply s n
    current=$(_cdh_sort)
    echo "Sort:"
    n=0
    for s in "${_CDH_SORTS[@]}"; do
        n=$((n + 1))
        printf '  %s) %s%s\n' "$n" "$(_cdh_sort_label "$s")" "$([[ "$current" == "$s" ]] && echo '  [current]')"
    done
    while true; do
        printf 'Choice [Enter = keep]: '
        IFS= read -r reply || return 0
        [[ -z "$reply" ]] && return 0
        n=0
        for s in "${_CDH_SORTS[@]}"; do
            n=$((n + 1))
            [[ "$reply" == "$n" ]] && { _cdh_set_sort "$s"; return; }
        done
        echo "Error: Invalid choice: $reply" >&2
    done
}

# Paths in the current sort; line n is entry n
_cdh_view() {
    local tab=$'\t'
    case "$(_cdh_sort)" in
        recent) _cdh_rows | command sort -s -t "$tab" -k1,1nr ;;
        visits) _cdh_rows | command sort -s -t "$tab" -k2,2nr -k1,1nr ;;
        name) _cdh_rows | command sort -s -t "$tab" -k3 ;;
        *) _cdh_rows ;;
    esac | command cut -f3-
}

_cdh_at() { _cdh_view | command sed -n "${1}p"; }

# Counted from the rows the list shows: a last line without a newline counts, a blank line does not
_cdh_count() { _cdh_rows | command awk 'END { print NR }'; }

# Swap entry n with its neighbour (+1 or -1) in the manual order; prints the new position
# shellcheck disable=SC2016  # $1/$2/$0 in the awk program are awk fields
_cdh_move() {
    local n="$1" m=$(($1 + $2)) total
    total=$(_cdh_count)
    [[ $m -ge 1 && $m -le $total ]] || { echo "$n"; return 0; }
    _cdh_edit '{ L[++r] = $0 } END { x = L['"$n"']; L['"$n"'] = L['"$m"']; L['"$m"'] = x; for (i = 1; i <= r; i++) print L[i] }'
    echo "$m"
}

# Go to a history entry as a visit; the cd itself must not be tracked again
_cdh_go() {
    local CDH_AUTO_TRACK=0
    builtin cd -- "$1" || return 1
    _CDH_LAST_PWD=$PWD _CDH_LAST_ENTRY=$1
    _cdh_add "$1"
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
    } > "$_CDH_CONFIG.$$" && command mv "$_CDH_CONFIG.$$" "$_CDH_CONFIG"   # per shell, as in _cdh_edit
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

# Shorten entries by a "path<TAB>short path" list, in one rewrite, keeping the order. Entries
# that become the same one merge: visits add up, the latest time wins.
# shellcheck disable=SC2016  # $1/$2/$0 in the awk program are awk fields
_cdh_collapse() {
    _cdh_edit 'BEGIN { x = split(d, L, "\n"); for (i = 1; i <= x; i++) if (split(L[i], f, "\t") == 2) to[f[1]] = f[2] }
        { if (p in to) p = to[p]
          if (!(p in k)) { k[p] = ++n; q[n] = p; t[n] = $1; c[n] = $2 }
          else { j = k[p]; c[j] += $2; if ($1 + 0 > t[j] + 0) t[j] = $1 } }
        END { for (i = 1; i <= n; i++) print t[i], c[i], q[i] }' "$1"
}

# Save the mode (1-9 or all); a shallower mode offers to shorten existing entries
_cdh_set_mode() {
    local mode="$1" dir short reply shorten="" count=0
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
            shorten+="$dir"$'\t'"$short"$'\n'
            count=$((count + 1))
        fi
    done < <(_cdh_rows | command cut -f3-)
    [[ $count -gt 0 ]] || return 0

    if ! _cdh_interactive; then
        echo "Run 'cdh config $mode' in a terminal to shorten them."
        return 0
    fi
    printf 'Shorten them? [y/N] '
    IFS= read -r reply || reply=""
    if [[ "$reply" == [yY] ]]; then
        # Exactly the changes shown above are applied
        _cdh_collapse "$shorten" && echo "✓ Shortened $count entries"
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
    local total removed
    total=$(_cdh_count)

    if [[ ! "$index" =~ $_CDH_POSITION ]] || [[ $index -gt $total ]]; then
        echo "Error: Invalid index (must be 1-$total)" >&2
        return 1
    fi

    removed=$(_cdh_at "$index")
    _cdh_edit 'p != d' "$removed" && echo "✓ Removed: $removed"
}

# "N: label<TAB>path" in the current sort; the label shows the home folder as ~
_cdh_numbered() {
    _cdh_view | command awk '{
        h = ENVIRON["HOME"]; label = $0
        if (h != "" && h != "/" && (label == h || index(label, h "/") == 1)) label = "~" substr(label, length(h) + 1)
        printf "%2d: %s\t%s\n", NR, label, $0
    }'
}

# Numbered listing in the current sort, marking entries whose directory is gone
_cdh_list() {
    local label dir
    echo "Directory history:"
    while IFS=$'\t' read -r label dir; do
        if [[ -d "$dir" ]]; then
            printf '%s\n' "$label"
        else
            printf '%s [MISSING]\n' "$label"
        fi
    done < <(_cdh_numbered)
}

# Read one key from stdin (a newline reads as empty)
_cdh_key() {
    local key
    if [[ -n "${ZSH_VERSION:-}" ]]; then
        # With -u, zsh reads in line mode (waits for Enter), so a terminal is read directly
        if [[ -t 0 ]]; then read -r -k1 key || return 1; else read -r -k1 -u0 key || return 1; fi
    else
        IFS= read -r -n1 key || return 1
    fi
    [[ "$key" == $'\n' ]] && key=""
    printf '%s' "$key"
}

# After an install or upgrade, ask for the save mode and sort once, in a real terminal only.
# install.sh calls this too, so the first cdh run after it asks nothing.
_cdh_check_upgrade() {
    local seen intro="cdh updated to"
    seen=$(_cdh_config_get version)
    [[ "$seen" == "$CDH_VERSION" ]] && return 0
    _cdh_interactive || return 0
    # Remember first: if the config cannot be written, asking would repeat on every call
    _cdh_config_set version "$CDH_VERSION" 2>/dev/null || return 0
    [[ "${1:-}" == "config" ]] && return 0
    [[ -z "$seen" ]] && intro="Welcome to cdh"
    echo "$intro $CDH_VERSION. Choose how directories are saved and sorted (change later with 'cdh config')."
    # The env var fixes the save mode, so only the sort is asked then
    if [[ -z "${CDH_AUTO_TRACK_ROOT_ONLY:-}" ]]; then
        _cdh_prompt_mode
        echo ""
    fi
    _cdh_prompt_sort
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
            
            # Absolute path; resolving it must not fire tracking (zsh chpwd) nor print (CDPATH)
            local CDH_AUTO_TRACK=0
            target=$(builtin cd -- "$target" >/dev/null && pwd) || return 1
            _cdh_go "$target" && printf '✓ Added to history: %s\n' "$target"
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
            : > "$_CDH_HISTORY" && echo "✓ History cleared"
            ;;
            
        config)
            if [[ "${2:-}" == sort ]]; then
                if [[ -n "${3:-}" ]]; then
                    _cdh_set_sort "$3"
                elif _cdh_interactive; then
                    _cdh_prompt_sort
                else
                    echo "Sort: $(_cdh_sort_label "$(_cdh_sort)")"
                fi
                return
            fi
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
            count=$(_cdh_count)

            echo "cdh $CDH_VERSION"
            echo "  Save mode: $(_cdh_mode_label "$(_cdh_mode)") ($src)"
            echo "  Sort: $(_cdh_sort_label "$(_cdh_sort)")"
            echo "  History: $_CDH_HISTORY"
            echo "  Entries: $count"
            echo "  Config: $_CDH_CONFIG"
            echo "  CDH_AUTO_TRACK: ${CDH_AUTO_TRACK:-1} (1=enabled, 0=disabled)"
            echo "  CDH_MAX_HISTORY: ${CDH_MAX_HISTORY:-100}"
            echo "  CDH_USE_FZF: ${CDH_USE_FZF:-1} (1=use fzf if available, 0=disabled)"
            _cdh_interactive || return 0
            echo ""
            _cdh_prompt_mode
            echo ""
            _cdh_prompt_sort
            ;;
            
        help|-h|--help)
            # Unquoted: the sort names come from _CDH_SORTS; keep $, ` and \ out of this text
            command cat << EOF
cdh - jump back to directories you've used

    cdh                     show your directories and pick one
    cdh 3                   go to directory 3
    cdh add [dir]           go to a directory and add it to the list
    cdh remove 3            take directory 3 off the list
    cdh clean               empty the list
    cdh config [1-9|all]    show your settings, or how deep to save (default 1)
    cdh config sort [name]  choose the order: ${_CDH_SORTS[*]}

With the list open:
    1-9                     go to that directory
    ctrl-s                  change the order            (without fzf: s)
    ctrl-d                  take it off the list        (without fzf: d<n>)
    shift-up/down           move it, in your own order
    g<n>                    go to directory 10 or more  (without fzf)

Settings, above the line that loads cdh:
    DIR_HISTORY_FILE        where the list is kept (~/.dir_history)
    CDH_AUTO_TRACK=0        don't add directories when you cd
    CDH_AUTO_TRACK_ROOT_ONLY  1 saves projects, 0 every directory
    CDH_MAX_HISTORY         how many directories to keep (100)
    CDH_USE_FZF=0           don't use fzf
EOF
            ;;
            
        [0-9]*)
            # Jump to index
            if [[ ! -s "$_CDH_HISTORY" ]]; then
                echo "$_CDH_EMPTY_MSG" >&2
                return 1
            fi
            
            local index="$1" total target
            total=$(_cdh_count)

            if [[ ! "$index" =~ $_CDH_POSITION ]]; then
                echo "Error: Invalid index: $index" >&2
                return 1
            fi

            if [[ $index -gt $total ]]; then
                echo "Error: Index out of range (1-$total)" >&2
                return 1
            fi
            
            target=$(_cdh_at "$index")

            if [[ ! -d "$target" ]]; then
                echo "Error: Directory not found: $target" >&2
                return 1
            fi
            
            _cdh_go "$target" && echo "✓ #$index: $target"
            ;;
            
        "")
            # Both loops run until the history is empty (or the user leaves)
            # Try fzf if enabled and available
            if [[ "${CDH_USE_FZF:-1}" == "1" ]] && command -v fzf &>/dev/null; then
                local out key selection index sort header expect pos=1 lines height max preview
                while [[ -s "$_CDH_HISTORY" ]]; do
                    sort=$(_cdh_sort)
                    header="enter: go · 1-9: jump · ctrl-d: remove"$'\n'"ctrl-s: sort ($(_cdh_sort_label "$sort"))"
                    expect=ctrl-d,ctrl-s,1,2,3,4,5,6,7,8,9
                    # Moving only makes sense in the saved order; elsewhere shift-up/down keep fzf's preview scroll
                    if [[ "$sort" == manual ]]; then
                        header="$header · shift-↑↓: move"
                        expect="$expect,shift-up,shift-down"
                    fi
                    # As tall as the list (entries + prompt, info and 2 header lines), one empty row, and a
                    # 5-row preview with its border below it, at most 60% of the terminal (the empty row goes first). Counted here because fzf's
                    # adaptive height (~) leaves no room for a preview underneath. When that cannot fit
                    # the preview and 3 entries, the preview is hidden. LINES is unset in non-interactive shells.
                    lines=${LINES:-$(command tput lines 2>/dev/null)}
                    max=$((${lines:-24} * 60 / 100))
                    preview='down,5'
                    height=$(($(_cdh_count) + 4 + 1 + 5 + 2))
                    if [[ $height -gt $max ]]; then
                        height=$max
                        [[ $max -lt $((3 + 4 + 5 + 2)) ]] && preview="$preview,hidden"
                    fi
                    # Shows the label, searches it, previews the real path after the TAB, in columns
                    # shellcheck disable=SC2016  # the preview is expanded by fzf's shell, per entry
                    out=$(_cdh_numbered | fzf --height "$height" --preview-window "$preview" --reverse \
                        --expect="$expect" --header "$header" --delimiter=$'\t' --with-nth=1 --bind "load:pos($pos)" \
                        --preview 'COLUMNS=${FZF_PREVIEW_COLUMNS:-80} ls -ACp -- {2..} 2>/dev/null || echo "Directory not found"') ||
                        case $? in
                            # fzf could not start: older than 0.36 (load event, pos action) or broken
                            2) echo "Note: cdh needs fzf 0.36 or newer; showing the plain list (CDH_USE_FZF=0 skips fzf)" >&2
                               CDH_USE_FZF=0 cdh; return ;;
                            # 1 is also a query that matches nothing: a key from --expect still counts then
                            *) [[ -n "${out%%$'\n'*}" ]] || return 0 ;;
                        esac
                    key=${out%%$'\n'*}
                    selection=${out#*$'\n'}
                    index=${selection%%:*}
                    index=${index// /}
                    # Going uses cdh <n>, so its checks apply; on an error the picker opens again
                    case "$key" in
                        [1-9]) [[ $key -le $(_cdh_count) ]] && cdh "$key" && return ;;
                        ctrl-s) _cdh_set_sort "$(_cdh_sort_next)" >/dev/null; pos=1 ;;
                        *)
                            # The rest act on the highlighted entry: none when the query matches nothing
                            [[ "$index" =~ $_CDH_POSITION ]] || continue
                            case "$key" in
                                ctrl-d) _cdh_remove_index "$index"; pos=$index ;;
                                shift-up) pos=$(_cdh_move "$index" -1) ;;
                                shift-down) pos=$(_cdh_move "$index" 1) ;;
                                *) cdh "$index" && return; pos=$index ;;
                            esac
                            ;;
                    esac
                done
            else
                local key reply
                while [[ -s "$_CDH_HISTORY" ]]; do
                    _cdh_list
                    _cdh_interactive || return 0
                    printf '1-9: go · g<n>: go · d<n>: remove · s: sort (%s) · Enter/q: quit ' "$(_cdh_sort_label "$(_cdh_sort)")"
                    key=$(_cdh_key) || return 0
                    echo
                    case "$key" in
                        [1-9]) cdh "$key" && return ;;
                        s) _cdh_set_sort "$(_cdh_sort_next)" ;;
                        g|d)
                            printf 'Number: '
                            IFS= read -r reply || return 0
                            if [[ "$key" == d ]]; then
                                _cdh_remove_index "$reply"
                            elif [[ "$reply" == [0-9]* ]]; then
                                cdh "$reply" && return
                            else
                                echo "Error: Invalid index: $reply" >&2
                            fi
                            ;;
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
    
    local mode entry=$PWD
    mode=$(_cdh_mode)
    [[ "$mode" == "all" ]] || entry=$(_cdh_trim "$PWD" "$mode")
    # Moving around inside the same entry is one visit
    [[ "$entry" == "${_CDH_LAST_ENTRY:-}" ]] && return 0
    _CDH_LAST_ENTRY=$entry
    _cdh_add "$entry"
}

# Setup for zsh
if [[ -n "${ZSH_VERSION:-}" ]]; then
    zmodload zsh/datetime 2>/dev/null  # $EPOCHSECONDS for visit times, without forking date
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
