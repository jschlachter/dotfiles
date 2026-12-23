#!/usr/bin/env bash
#
# nvim-purge.sh: remove every trace of a Neovim setup (config, plugins, Mason tools,
# Treesitter parsers, state, undo history, caches), including LazyVim and other
# setups kept under a different NVIM_APPNAME. Can archive the config first.
#
# The Neovim program itself is never touched.

set -euo pipefail
shopt -s nullglob

prog=$(basename "$0")

usage() {
	cat <<EOF
Usage: $prog [options]

Removes Neovim's config, data, state and cache folders:
  config  \$XDG_CONFIG_HOME/nvim   init.lua, lua/, lockfiles
  data    \$XDG_DATA_HOME/nvim     plugins (vim.pack, lazy.nvim / LazyVim), Mason, parsers
  state   \$XDG_STATE_HOME/nvim    shada, swap, logs, lazy.nvim state
  cache   \$XDG_CACHE_HOME/nvim    Lua bytecode, undo history, plugin caches
plus the same folders for other app names (nvim-*, lazyvim*, \$NVIM_APPNAME).

Options:
  -a, --archive [FILE]  Archive the config folder(s) to a .tar.gz before erasing.
                        Default FILE: ~/nvim-config-YYYYmmdd-HHMMSS.tar.gz
  -A, --archive-all [FILE]
                        Archive data, state and cache too (can be large). Implies -a.
  -n, --dry-run         Show what would be archived and removed; change nothing.
  -y, --yes             Don't ask for confirmation.
  -h, --help            Show this help.

A symlinked config folder (e.g. into a dotfiles repo) is archived by content,
but only the link is removed: the folder it points to is left alone.
EOF
}

die() {
	printf '%s: %s\n' "$prog" "$*" >&2
	exit 1
}

# --- Options -----------------------------------------------------------------

archive=""
archive_all=false
dry_run=false
assume_yes=false

while [ $# -gt 0 ]; do
	case "$1" in
	-a | --archive)
		archive="default"
		if [ $# -gt 1 ] && [ "${2#-}" = "$2" ]; then
			archive="$2"
			shift
		fi
		;;
	--archive=*) archive="${1#--archive=}" ;;
	-A | --archive-all)
		archive_all=true
		[ -n "$archive" ] || archive="default"
		if [ $# -gt 1 ] && [ "${2#-}" = "$2" ]; then
			archive="$2"
			shift
		fi
		;;
	-n | --dry-run) dry_run=true ;;
	-y | --yes) assume_yes=true ;;
	-h | --help)
		usage
		exit 0
		;;
	*) die "unknown option: $1 (see --help)" ;;
	esac
	shift
done

if [ "$archive" = "default" ]; then
	archive="$HOME/nvim-config-$(date +%Y%m%d-%H%M%S).tar.gz"
fi
case "$archive" in
"" | /*) ;;
*) archive="$PWD/$archive" ;;
esac

# --- Find targets ------------------------------------------------------------

config_home=${XDG_CONFIG_HOME:-$HOME/.config}
data_home=${XDG_DATA_HOME:-$HOME/.local/share}
state_home=${XDG_STATE_HOME:-$HOME/.local/state}
cache_home=${XDG_CACHE_HOME:-$HOME/.cache}

config_targets=()
other_targets=()

contains() {
	local needle=$1
	shift
	local item
	for item in "$@"; do
		[ "$item" = "$needle" ] && return 0
	done
	return 1
}

add_target() { # kind path
	local kind=$1 path=$2
	[ -e "$path" ] || [ -L "$path" ] || return 0
	if [ "$kind" = config ]; then
		contains "$path" ${config_targets[@]+"${config_targets[@]}"} || config_targets+=("$path")
	else
		contains "$path" ${other_targets[@]+"${other_targets[@]}"} || other_targets+=("$path")
	fi
}

collect() { # kind base
	local kind=$1 base=$2 path
	for path in "$base/nvim" "$base"/nvim-* "$base"/lazyvim* "$base"/LazyVim*; do
		add_target "$kind" "$path"
	done
	if [ -n "${NVIM_APPNAME:-}" ]; then
		add_target "$kind" "$base/$NVIM_APPNAME"
	fi
}

collect config "$config_home"
collect other "$data_home"
collect other "$state_home"
collect other "$cache_home"
add_target other "$HOME/.nvimlog"

all_targets=(${config_targets[@]+"${config_targets[@]}"} ${other_targets[@]+"${other_targets[@]}"})

if [ ${#all_targets[@]} -eq 0 ]; then
	echo "No Neovim configuration found. Nothing to do."
	exit 0
fi

# Refuse anything that isn't clearly a Neovim folder
for t in "${all_targets[@]}"; do
	case "$t" in
	"" | / | "$HOME" | "$config_home" | "$data_home" | "$state_home" | "$cache_home")
		die "refusing to touch '$t'"
		;;
	esac
done

# --- Show the plan -----------------------------------------------------------

describe() {
	local t=$1
	if [ -L "$t" ]; then
		printf '  %-8s %s -> %s (only the link is removed)\n' "link" "$t" "$(readlink "$t")"
	else
		printf '  %-8s %s\n' "$(du -sh "$t" 2>/dev/null | cut -f1)" "$t"
	fi
}

echo "Neovim configuration to remove:"
for t in "${all_targets[@]}"; do
	describe "$t"
done

archive_targets=(${config_targets[@]+"${config_targets[@]}"})
if $archive_all; then
	archive_targets=("${all_targets[@]}")
fi

if [ -n "$archive" ]; then
	echo
	if [ ${#archive_targets[@]} -eq 0 ]; then
		echo "No config folder to archive; skipping the archive."
		archive=""
	else
		echo "Archive first to: $archive"
		for t in "${archive_targets[@]}"; do
			echo "  $t"
		done
	fi
fi

if pgrep -x nvim >/dev/null 2>&1; then
	echo
	echo "Warning: Neovim is running. Quit it first, or it may write files back."
fi

if $dry_run; then
	echo
	echo "Dry run: nothing was changed."
	exit 0
fi

if ! $assume_yes; then
	echo
	printf "Type 'yes' to continue: "
	read -r reply
	[ "$reply" = "yes" ] || die "aborted, nothing was changed"
fi

# --- Archive -----------------------------------------------------------------

if [ -n "$archive" ]; then
	[ -e "$archive" ] && die "archive already exists: $archive"
	mkdir -p "$(dirname "$archive")"
	tmp_tar=$(mktemp "${TMPDIR:-/tmp}/nvim-purge.XXXXXX")
	trap 'rm -f "$tmp_tar"' EXIT

	# Paths are stored relative to / so the archive restores with: tar -xzf FILE -C /
	first=true
	for t in "${archive_targets[@]}"; do
		rel=${t#/}
		if [ -L "$t" ]; then
			# Store a symlinked config by content (-h follows only what is named)
			flags=(-h)
		else
			flags=()
		fi
		if $first; then
			tar -c ${flags[@]+"${flags[@]}"} -f "$tmp_tar" -C / "$rel"
			first=false
		else
			tar -r ${flags[@]+"${flags[@]}"} -f "$tmp_tar" -C / "$rel"
		fi
	done
	gzip -c "$tmp_tar" >"$archive"

	# Don't erase anything unless the archive reads back
	tar -tzf "$archive" >/dev/null 2>&1 || die "archive failed to verify, nothing was removed: $archive"
	echo "Archived $(tar -tzf "$archive" | wc -l | tr -d ' ') entries to $archive"
	echo "Restore with: tar -xzf '$archive' -C /"
fi

# --- Remove ------------------------------------------------------------------

for t in "${all_targets[@]}"; do
	if [ -L "$t" ]; then
		rm -f -- "$t"
	else
		rm -rf -- "$t"
	fi
	echo "Removed $t"
done

echo "Done. Neovim will start fresh next time."
