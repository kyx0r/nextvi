#!/bin/sh

help() {
	case $1 in
	"")	cat <<'EOF'
Patch2vi utility functions. Source on demand: . ./patch2vi.sh
Run "help <function>" or "./patch2vi.sh <function>" for details.

Functions:
patch2vi_wrapper [flag] input.patch [output.sh]
gitdiff2vi [flags] [output.sh]
regen input.sh
rebuild target.sh
extract_patches [file.sh]
extract_compats [file.sh]
dump_patch file.sh
view_patch file.sh
dump_commit [commit] [file.sh ...]
view_commit [commit] [file.sh ...]
dump_changes [commit] [file.sh ...]
view_changes [commit] [file.sh ...]
compat_order [README]
compat_check [max]
compat_fix
recompat target.sh [origin.sh]
base_fix
reindex [file.sh | 1]
discard_compats [file.sh]
run_patches [1]
regen_all [1]
rebuild_all [1]
commit_chain script.sh...
commit_drop [N]
reanchor target.sh [commit...]

Workflow for adding a compat patch:
commit_chain origin.sh... target.sh; edit sources; compat_fix
Workflow for editing a script's base patch:
commit_chain origin.sh... target.sh; edit sources; base_fix

Environment:
P2VI        patch2vi binary (default ./patch2vi, else patch2vi on $PATH)
P2VI_EX     editor commands for -C/-E/-I runs (batch default "led 0:q")
P2VI_PATCH  scripts applied so far in a chain (gates compat blocks and
            scripts made by base_fix on top of others)
QF2=1       a script reports missed hunks and carries on
QF1, DBG1, DBG2, INTR, VI  see a generated script's header
EOF
		;;
	patch2vi_wrapper) cat <<'EOF'
patch2vi_wrapper [flag] input.patch [output.sh]
Convert a .patch to a script. output defaults to input with .patch
replaced by .sh (or .sh appended). flag is passed to patch2vi.
EOF
		;;
	gitdiff2vi) cat <<'EOF'
gitdiff2vi [flags] [output.sh]
Convert "git diff" to a script; to stdout with no output. An existing
script keeps its compat blocks, only its patch is replaced, then it is
regenerated with the sources stashed back to HEAD. A new script is
made executable. flags are passed to patch2vi.
EOF
		;;
	regen) cat <<'EOF'
regen input.sh
Regenerate a script from the whole working tree, untracked files
included (the script itself excluded). Keeps compat blocks.
EOF
		;;
	rebuild) cat <<'EOF'
rebuild target.sh
Regenerate a script and re-derive its compat blocks against the new
base. A clean tree runs the script for the body; a dirty tree is the
body. The script is restored on failure. DBG1=1 shows missed anchors.
A gated script (see base_fix) is run on top of the scripts it needs, and
takes a clean tree only.
EOF
		;;
	extract_patches) cat <<'EOF'
extract_patches [file.sh]
Write each script's (default: all) embedded patch to <script>.patch.
EOF
		;;
	extract_compats) cat <<'EOF'
extract_compats [file.sh]
Write each compat block to compat/<script>-<n>-<origins>.patch and
convert it to a .sh next to it. Default: all scripts.
EOF
		;;
	dump_patch) cat <<'EOF'
dump_patch file.sh
Print the embedded patch, then each compat diff in storage order, to
stdout, separated by "# ===" banners. Works on dirty trees and on
scripts that do not apply.
EOF
		;;
	view_patch) cat <<'EOF'
view_patch file.sh
Write dump_patch's output to /tmp/<base>.patch (./<base>.patch if /tmp
is not writable) and open it in $EDITOR, else ./vi, else vi.
EOF
		;;
	dump_changes|view_changes) cat <<'EOF'
dump_changes [commit] [file.sh ...]
view_changes [commit] [file.sh ...]
Like dump_commit, but shows only changes to what the stored patches add
or remove. Shifted hunk headers, index lines and reworded context are
not marked as changes; the new text is shown as context. The header of
a hunk that was dropped is kept, to tell where it was.
dump_changes prints without a pager, view_changes uses Git's pager.
EOF
		;;
	dump_commit|view_commit) cat <<'EOF'
dump_commit [commit] [file.sh ...]
view_commit [commit] [file.sh ...]
Like "git diff <commit>^ <commit>" (commit defaults to HEAD, files
default *.sh), restricted to the stored patches and compat diffs.
dump_commit prints without a pager, view_commit uses Git's pager.
A commit of -N means HEAD~N; -N-M is the combined diff of HEAD~M
through HEAD~N, both included: -0-5 is the last 6 commits.
EOF
		;;
	compat_order) cat <<'EOF'
compat_order [README]
For each script with compat blocks or a gate, find by running and building an
order of it and its origins that works. Prints the chains, or with
README replaces its chain list (the lines after "Every line below is
one full chain" up to the "patch2vi.sh" line). Needs a clean tree.
EOF
		;;
	compat_check) cat <<'EOF'
compat_check [max]
Build every combination of each target's origins, smallest first, and
report those no order applies or builds in. Combinations a gate refuses
are left out. max caps the combinations
per target. Returns 1 if any failed. Needs a clean tree.
EOF
		;;
	base_fix) cat <<'EOF'
base_fix
After "commit_chain origin.sh... target.sh" and hand edits to the
sources that change target's own patch:
1. reads the chain from the run of "tmp:" commits at HEAD (the newest
   is the target); refuses if nothing was edited since, unless the
   chain changes the target's gate and the target applies on it;
   then runs "*build.sh b" if there is one; if it fails, stops with the
   tree as it was;
2. takes the target's patch plus the edits and new files as its new
   base patch (scripts, *.patch and compat/ excluded) and reverts them;
3. commit_drop's the tmp: commits;
4. replaces the target's base patch and re-emits it from its pre-image;
5. heads the target "Generated by base_fix on top of: origin.sh..." and
   gives it a gate: run without all of these in $P2VI_PATCH, it says so
   and exits 1 before touching a file. No origins, no gate: the header
   stays "Generated by patch2vi".
So the chain decides what the target needs: keep it to the origins the
base patch really builds on (agent.sh subagent.sh), and fix longer chains
with compat_fix. Re-emits keep the header and the gate.
Compat blocks and scripts depending on the target are left as they
are, stale by design. Does not commit. On failure the target is
restored and the patch is kept in /tmp and its path printed.
EOF
		;;
	compat_fix) cat <<'EOF'
compat_fix
After "commit_chain origin.sh... target.sh" and hand edits to the
sources that fix target's compat:
1. reads the chain from the run of "tmp:" commits at HEAD (at least 2;
   the newest is the target);
   then runs "*build.sh b" if there is one; if it fails, stops with the
   tree as it was;
2. saves the source edits and new files as the fix (generated scripts,
   patch2vi.sh, *.patch and compat/ excluded; cbuild.sh is a source)
   and reverts them;
3. commit_drop's the tmp: commits;
4. stacks the fix on the target as a new compat block gated on the
   origins (a matching existing label is reused verbatim), then
   reanchors the target.
Does not commit. On failure the fix is kept in /tmp and its path printed.
EOF
		;;
	recompat) cat <<'EOF'
recompat target.sh [origin.sh]
Collapse target's compat blocks from one origin into one, re-derived
via -C from the tree diff without and with them. With no origin, every
origin with more than one block. Does not commit.
EOF
		;;
	reindex) cat <<'EOF'
reindex [file.sh | 1]
Run a script (default: all) and store the diff it produces as its
embedded patch, staging it. 1: all scripts, building after each.
EOF
		;;
	discard_compats) cat <<'EOF'
discard_compats [file.sh]
DESTRUCTIVE: drop every compat block from a script (default: all) and
re-emit it. Run extract_compats first to keep them.
EOF
		;;
	run_patches) cat <<'EOF'
run_patches [1]
Run every generated script, restoring the tree after each.
1: also build after each.
EOF
		;;
	regen_all) cat <<'EOF'
regen_all [1]
Run and gitdiff2vi every generated script, committing each as
"<s>: regen". The commits are then squashed into one staged change,
unless the argument is 1.
EOF
		;;
	rebuild_all) cat <<'EOF'
rebuild_all [1]
rebuild every generated script, committing each as "<s>: rebuild";
stops at the first failure. Gated scripts are rebuilt on top of the
scripts they need. Needs a clean tree. The commits are then squashed
into one staged change, unless the argument is 1.
EOF
		;;
	commit_chain) cat <<'EOF'
commit_chain script.sh...
Run the scripts in order on the current branch, committing each as
"tmp: <name>" (./ stripped). P2VI_PATCH carries the names applied so
far, as in a chain. Needs a clean tree. Runs with QF2=1 and batch
P2VI_EX: missed hunks are reported and committed anyway, so the chain
always runs to the end. A script before the last whose gate lacks a script
is refused; the last one runs with its gate off, so base_fix can move it.
EOF
		;;
	commit_drop) cat <<'EOF'
commit_drop [N]
Undo the last N (default 1) commit_chain commits: restore the files
they touched to their state before them and delete files they added.
Other changes, staged or untracked, are kept. Refuses unless all N are
"tmp:", or if a touched file has uncommitted changes.
EOF
		;;
	reanchor) cat <<'EOF'
reanchor target.sh [commit...]
Re-emit a script with its base patch's pre-image files checked out, so
its file-validated anchors survive. Run after -C/-E, never before. The
pre-image is found from the patch's index lines, else among commits.
Without one it returns 1 and leaves the script alone.
EOF
		;;
	*)	help >&2
		printf "%s\n" "NO HELP: $1" >&2
		return 1
		;;
	esac
}

p2v_usage() { help; }

# run directly rather than sourced
case "$0" in
*patch2vi.sh)	help "$@" >&2; exit ;;
esac

P2VI=${P2VI:-./patch2vi}
P2VITMP=/tmp/p2vi.tmp.$$
# restored in subshells that split lists
P2VIFS=' 	
'
# awk: lbl() joins a compat header's src= fields into its label
P2VLBL='
function lbl(  i, s) {
	for (i = 1; i <= NF; i++)
		if (substr($i, 1, 4) == "src=")
			s = s (s == "" ? "" : " ") substr($i, 5)
	return s
}'

# --- helpers -----------------------------------------------------------------

# Is $1 one of our generated scripts?
p2v_ours() { head -2 "$1" | grep -q -e "Generated by patch2vi" -e "Generated by base_fix"; }

# The scripts $1's base patch is made on top of, in order, off the header
# base_fix gave it. patch2vi -e skips the gate itself, so ask here.
p2v_needs() { sed -n '2s/^# Generated by base_fix on top of: //p;2q' "$1"; }

# Does the applied list $1 hold everything script $2 needs?
p2v_gate() (
	IFS=$P2VIFS
	for o in $(p2v_needs "$2")
	do
		case " $1 " in
		*[\ /]"$o "*)	;;
		*)		return 1 ;;
		esac
	done
)

# Make $2 the header (line 2) of script $1, and rebuild the gate it asks for.
p2v_mark() (
	awk -v head="$2" '
	NR == 2		{ print head; next }
	body		{ print; next }
	/^# Gate: /	{ skip = 1 }
	skip		{ if ($0 == "") skip = 0; next }
	/^VI=/ {
		body = 1
		needs = head
		if (sub(/^# Generated by base_fix on top of: /, "", needs)) {
			print "# Gate: the base patch is made on top of these scripts"
			print "if ! ( for s in " needs "; do"
			print "        case \" $P2VI_PATCH \" in *[\\ /]\"$s \"*) ;; *) exit 1 ;; esac"
			print "    done ); then"
			print "    echo \"${0##*/}: not applied, it needs other scripts first:\" >&2"
			print "    echo \"./" needs " ${0##*/}\" >&2"
			print "    exit 1"
			print "fi"
			print ""
		}
	}
	{ print }
	' "$1" > "$P2VITMP.mark" && cp "$P2VITMP.mark" "$1" && chmod +x "$1"
	st=$?
	rm -f "$P2VITMP.mark"
	return $st
)

# Run "$2..." that re-emits script $1: patch2vi writes a new header, so put
# base_fix's header and gate back.
p2v_keephead() (
	s=$1
	shift
	head=$(sed -n '2{/^# Generated by base_fix on top of: /p;q;}' "$s")
	"$@" || return
	[ -z "$head" ] || p2v_mark "$s" "$head"
)

# Every generated script in the current directory, one per line.
p2v_scripts() {
	for s in *.sh
	do
		p2v_ours "$s" && printf '%s\n' "$s"
	done
	return 0
}
# $1 if ours, else every script when $1 is empty.
# A named file that is not ours fails.
p2v_list() {
	case "$1" in
	"")	p2v_scripts ;;
	*)	p2v_ours "$1" && printf '%s\n' "$1" ;;
	esac
}

# Keep the editor from drawing or stopping (-C, -E, -I).
p2v_batch() { export P2VI_EX="${P2VI_EX:-led 0:q}"; }

# Replace a script's embedded patch with file $2.
# Its own temp file, since $2 is often $P2VITMP.
p2v_splice() {
	sed '/^=== PATCH2VI PATCH ===$/q' "$1" > "$P2VITMP.splice"
	cat "$2" >> "$P2VITMP.splice"
	cp "$P2VITMP.splice" "$1"
	rm -f "$P2VITMP.splice"
	chmod +x "$1"	# written by sed, not by patch2vi's own -o
}

# Untracked files: list, stage as intent-to-add, drop.
p2v_newfiles() { git ls-files --others --exclude-standard; }
p2v_addnew() {
	[ -n "$1" ] && printf '%s\n' "$1" | xargs git add -N
	return 0
}
p2v_dropnew() {
	if [ -n "$1" ]; then
		printf '%s\n' "$1" | xargs git reset -q HEAD --
		printf '%s\n' "$1" | xargs rm -f
	fi
	return 0
}

# git "$@" limited to sources: not generated scripts, this file or
# extracted files. Other *.sh (cbuild.sh) are sources.
p2v_git_src() (
	# list the scripts before set -f: p2v_scripts globs *.sh
	ours=$(p2v_scripts)
	set -f
	IFS='
'
	ps=".
:!*.patch
:!compat
:!patch2vi.sh"
	for s in $ours
	do
		ps="$ps
:!$s"
	done
	git "$@" -- $ps
)

# Checkout everything except $1 and extracted files.
p2v_checkout_but() {
	git checkout -- . ":!$1" ':!*.patch' ':!compat' >/dev/null 2>&1
}

# Reset sources to HEAD and drop new files. With $1, also reset scripts
# except $1.
p2v_restore() {
	new=$(p2v_newfiles | grep -v '^compat/' || true)
	if [ -n "$1" ]; then
		p2v_checkout_but "$1"
	else
		p2v_git_src checkout >/dev/null 2>&1
	fi
	p2v_dropnew "$new"
}

# Run "$@" with a tty, via script(1) if none (status passed through a file).
p2v_tty() {
	# subshell: a failed redirection would kill a non-interactive shell
	if ( : >/dev/tty ) 2>/dev/null; then
		"$@"
	else	# "$*" needs IFS=' '
		p2v_ttyst=$P2VITMP.ttyst
		rm -f "$p2v_ttyst"
		( IFS=' '; script -qc "$*; echo \$? > $p2v_ttyst" /dev/null )
		p2v_ttyrc=$(cat "$p2v_ttyst" 2>/dev/null)
		rm -f "$p2v_ttyst"
		return "${p2v_ttyrc:-1}"
	fi
}

# Resolve $P2VI: ./patch2vi, else $PATH. Not a subshell: sets P2VI.
p2v_getbin() {
	[ -x $P2VI ] && return 0
	if p2v_bin=$(command -v "${P2VI##*/}") && [ -x "$p2v_bin" ]
	then	P2VI=$p2v_bin
		return 0
	fi
	echo "NO BINARY: no $P2VI and no ${P2VI##*/} on \$PATH" >&2
	return 1
}

# Write the working tree's sources to a git tree object; prints its hash.
p2v_snaptree() (
	export GIT_INDEX_FILE="$P2VITMP.idx"
	rm -f "$GIT_INDEX_FILE"
	p2v_git_src add -A
	git write-tree
	rm -f "$GIT_INDEX_FILE"
)

# The diff a just-run script produced, into $1, tree restored afterwards.
p2v_snapdiff() {
	new=$(p2v_newfiles)
	p2v_addnew "$new"
	git diff > "$1"
	git checkout . >/dev/null 2>&1
	p2v_dropnew "$new"
}

# --- compat blocks -----------------------------------------------------------

# A label is the block's src= origins, space-joined (no spaces in paths).
# The label of every compat block $1 carries, one per line, in storage order.
p2v_compatsrc() {
	awk "$P2VLBL"'
	!inb && /^=== PATCH2VI COMPAT / {
		print lbl()
		end = "=== END COMPAT " $4 " ==="
		inb = 1
		next
	}
	inb && $0 == end	{ inb = 0 }
	' "$1"
}

# Every distinct origin the compat blocks of $1 name, one per line.
p2v_origins() { p2v_compatsrc "$1" | tr ' ' '\n' | grep -v '^$' | sort -u; }
# Split label $1 into p2v_one and p2v_rest (no reliance on IFS).
p2v_shift() {
	p2v_one=${1%% *}
	case $1 in
	*\ *)	p2v_rest=${1#* } ;;
	*)	p2v_rest= ;;
	esac
}

# Run "$2..." with each origin of label $1 appended; stop at first failure.
p2v_eachorigin() {
	p2v_lbl="$1"
	shift
	while [ -n "$p2v_lbl" ]
	do
		p2v_shift "$p2v_lbl"
		p2v_lbl=$p2v_rest
		[ -n "$p2v_one" ] || continue
		"$@" "$p2v_one" || return $?
	done
}

# Run label $1's origins then $2 as one chain, so $2 sees them in $P2VI_PATCH.
p2v_runchain() (
	IFS=$P2VIFS
	set -- $1 "$2"
	next=$1
	shift
	case $next in
	/*)	"$next" "$@" ;;
	*)	"./$next" "$@" ;;
	esac
)

# Derive a compat block for label $1 onto $2 from patch $3 (one -C per origin).
p2v_co() {
	p2v_rest="$1"
	p2v_tgt="$2"
	p2v_pat="$3"
	set --
	p2v_flag=-oC
	while [ -n "$p2v_rest" ]
	do
		p2v_shift "$p2v_rest"
		[ -n "$p2v_one" ] || continue
		set -- "$@" "$p2v_flag" "$p2v_one"
		p2v_flag=-C
	done
	p2v_keephead "$p2v_tgt" p2v_tty $P2VI "$@" "$p2v_tgt" "$p2v_pat"
}

# Print $1 without compat blocks labeled $2 (all if empty). Re-emit after.
p2v_stripcompat() {
	awk -v src="$2" "$P2VLBL"'
	!inb && /^=== PATCH2VI COMPAT / {
		inb = 1
		end = "=== END COMPAT " $4 " ==="
		skip = src == "" || lbl() == src
	}
	!skip			{ print }
	inb && $0 == end	{ inb = 0; skip = 0 }
	' "$1"
}

# Split $1's compat blocks into $2/N.patch; print "N reg label" per block.
# A block's header names its register, with a .N suffix when the plain
# terminator would collide with a body line; the terminator repeats it.
p2v_splitcompat() {
	awk -v dir="$2" "$P2VLBL"'
	/^=== PATCH2VI COMPAT / && !incb {
		n++
		out = dir "/" n ".patch"
		printf "" > out
		reg = $4
		sub(/\..*/, "", reg)
		print n " " reg " " lbl()
		end = "=== END COMPAT " $4 " ==="
		incb = 1
		next
	}
	incb && $0 == end	{ incb = 0; next }
	incb			{ print > out }
	' "$1"
}

# --- conversion --------------------------------------------------------------

# Re-emit $1 in place with its base patch's pre-image files on disk, so the
# anchors patch2vi checks against them (a6-a9) survive; they are restored
# after. Pre-image from the index lines, else from the first commit of $3...
# the patch applies to. None found: $2=1 fails, else re-emits without it.
p2v_anchored() (
	IFS=$P2VIFS
	s=$1
	strict=$2
	shift 2
	w=$P2VITMP.anchored
	rm -rf "$w"
	mkdir -p "$w/save"
	sed '1,/^=== PATCH2VI PATCH ===$/d' "$s" > "$w/diff"
	# only files the patch edits; new ones need no pre-image
	files=$(git apply --numstat "$w/diff" 2>/dev/null | cut -f3 | grep -vxF "${s#./}" | sort -u)
	if [ -z "$files" ]; then
		rm -rf "$w"
		p2v_keephead "$s" $P2VI -o "$s" "$s"
		return
	fi
	export GIT_INDEX_FILE="$w/idx"
	ok=
	if git apply --build-fake-ancestor="$w/idx" "$w/diff" 2>/dev/null; then
		ok=1
	else
		for c in "$@"
		do
			rm -f "$w/idx"
			if git read-tree "$c" 2>/dev/null &&
				git apply --cached --check "$w/diff" 2>/dev/null; then
				ok=1
				break
			fi
		done
	fi
	pre=
	[ -n "$ok" ] && pre=$(git ls-files -- $files)
	unset GIT_INDEX_FILE
	if [ -z "$ok" ]; then
		if [ -n "$strict" ]; then
			rm -rf "$w"
			printf "%s\n" "NO PREIMAGE: $s left as it was, anchors a6-a9 may be lost" >&2
			return 1
		fi
		printf "%s\n" "NO PREIMAGE: $s re-emitted from the tree, anchors a6-a9 may be lost" >&2
	fi
	for f in $pre
	do
		[ -e "$f" ] || continue
		mkdir -p "$(dirname "$w/save/$f")"
		cp -p "$f" "$w/save/$f"
	done
	[ -z "$pre" ] || GIT_INDEX_FILE="$w/idx" git checkout-index -f -- $pre
	st=0
	p2v_keephead "$s" $P2VI -o "$s" "$s" || st=$?
	for f in $pre
	do
		if [ -e "$w/save/$f" ]; then
			cp -p "$w/save/$f" "$f"
		else
			rm -f "$f"
			case $f in */*) rmdir -p "${f%/*}" 2>/dev/null || true ;; esac
		fi
	done
	rm -rf "$w"
	return $st
)

# Re-emit $1 in place from its embedded patch and compat blocks.
p2v_reemit() { p2v_anchored "$1" "" ; }

# Strict p2v_anchored. Only after -C/-E: the replay must see the real tree.
reanchor() {
	if [ -z "$1" ]; then
		echo "Usage: reanchor target.sh [commit...]" >&2
		return 1
	fi
	p2v_ours "$1" || return 1
	p2v_getbin || return 1
	p2v_ra=$1
	shift
	p2v_anchored "$p2v_ra" 1 "$@" || return 1
	printf "%s\n" "REANCHORED: $p2v_ra" >&2
}

patch2vi_wrapper() {
	p2v_fl=
	case $1 in
	-*)	p2v_fl=$1
		shift
		;;
	esac
	if [ -z "$1" ]; then
		echo "Usage: patch2vi_wrapper [flag] input.patch [output.sh]" >&2
		return 1
	fi
	p2v_getbin || return 1
	if [ -n "$2" ]; then
		output="$2"
	else
		case "$1" in
		*.patch)	output="${1%.patch}.sh" ;;
		*)		output="$1.sh" ;;
		esac
	fi
	$P2VI $p2v_fl -o "$output" "$1"
	echo "Generated: $output"
}

# Run "$@" with sources stashed back to HEAD, sparing $1 and new files.
# git add -N entries are unstaged around the stash, which they break.
p2v_stashed_run() (
	IFS=$P2VIFS
	keep="$1"
	shift
	ita=$(git diff --name-only --diff-filter=A -- ":!$keep")
	[ -n "$ita" ] && git reset -q -- $ita
	stashed=$(git diff --name-only --diff-filter=MD -- ":!$keep")
	[ -n "$stashed" ] && git stash push -q -- $stashed
	"$@"
	st=$?
	[ -n "$stashed" ] && git stash pop -q
	[ -n "$ita" ] && git add -N -- $ita
	return $st
)

# Regenerate a script in place from its embedded patch.
patch2vi_stashed() {
	p2v_fl=
	case $1 in
	-*)	p2v_fl=$1
		shift
		;;
	esac
	p2v_stashed_run "$1" p2v_keephead "$1" $P2VI $p2v_fl -o "$1" "$1"
	echo "Generated: $1" >&2
}

# An existing script keeps its compat blocks; only its patch is spliced.
gitdiff2vi() {
	p2v_getbin || return 1
	p2v_fl=
	case $1 in
	-*)	p2v_fl=$1
		shift
		;;
	esac
	if [ -z "$1" ]; then
		git diff | $P2VI $p2v_fl
		return
	fi
	git diff -- ":!$1" > "$P2VITMP"
	if [ -f "$1" ] && p2v_ours "$1"; then
		p2v_splice "$1" "$P2VITMP"
	else	# new file: set +x here
		cp "$P2VITMP" "$1"
		chmod +x "$1"
	fi
	rm -f "$P2VITMP"
	patch2vi_stashed $p2v_fl "$1"
}

regen() {
	if [ -z "$1" ]; then
		echo "Usage: regen input.sh" >&2
		return 1
	fi
	p2v_getbin || return 1
	git add .
	# exclude the script itself
	git diff --staged -- ":!$1" > "$P2VITMP"
	git reset -q
	p2v_splice "$1" "$P2VITMP"
	rm -f "$P2VITMP"
	patch2vi_stashed "$1"
}

# Re-derive each saved compat block onto $2 via -C, in order, then clean up
# the replay's leftovers. DBG1=1 to show where anchors miss.
# Usage: p2v_reapply workdir target.sh
p2v_reapply() {
	p2v_newfiles | sort > "$1/pre"
	p2v_st=0
	# fd 3: the editor would otherwise eat stdin
	while read -r line <&3
	do
		n=${line%% *}
		rest=${line#* }
		reg=${rest%% *}		# the block's section register
		origin=${rest#* }	# the label, spaces and all
		[ "$origin" = "$rest" ] && origin=
		blk="block $n (reg $reg) of $2"
		if [ -z "$origin" ]; then
			printf "%s\n" "NO ORIGIN: $blk, cannot re-derive" >&2
			p2v_st=1
			break
		fi
		if [ ! -s "$1/$n.patch" ]; then
			printf "%s\n" "EMPTY: $blk from $origin, dropped" >&2
			continue
		fi
		printf "%s\n" "COMPAT: $2 <- $origin (block $n, reg $reg)" >&2
		# replay as a script, so anchors absorb drift in the origins
		$P2VI "$1/$n.patch" > "$1/$n.sh"
		chmod +x "$1/$n.sh"
		if ! ( export DBG1=1; p2v_co "$origin" "$2" "$1/$n.sh" ); then
			printf "%s\n" "COMPAT FAILED: $blk from $origin" >&2
			p2v_st=1
			break
		fi
	done 3< "$1/blocks"
	# undo the replay's leftovers, except the target
	p2v_checkout_but "$2"
	p2v_newfiles | sort > "$1/post"
	left=$(comm -13 "$1/pre" "$1/post")
	[ -n "$left" ] && printf '%s\n' "$left" | xargs rm -f
	return $p2v_st
}

# Commit the scripts $1 needs as tmp: commits, so that it runs on, and diffs
# against, the tree its base patch is made for. p2v_unwind takes them back.
# Not subshells: they set P2VI_PATCH and p2v_un.
p2v_under() {
	p2v_un=0
	p2v_env=$P2VI_PATCH
	p2v_rest=$(p2v_needs "$1")
	[ -z "$p2v_rest" ] || P2VI_PATCH=
	export P2VI_PATCH
	while [ -n "$p2v_rest" ]
	do
		p2v_shift "$p2v_rest"
		# only sources: staged scripts stay out of the commit
		if ! { "./$p2v_one" && p2v_git_src add -A &&
			p2v_git_src commit -q --allow-empty -m "tmp: $p2v_one"; }
		then
			printf "%s\n" "FAILED: $p2v_one, needed by $1" >&2
			git reset -q
			p2v_restore
			p2v_unwind
			return 1
		fi
		p2v_un=$((p2v_un + 1))
		P2VI_PATCH="$P2VI_PATCH $p2v_one"
	done
}
p2v_unwind() {
	P2VI_PATCH=$p2v_env
	[ "$p2v_un" -eq 0 ] || commit_drop "$p2v_un" 2>/dev/null
}

rebuild() (
	if [ -z "$1" ]; then
		echo "Usage: rebuild target.sh" >&2
		return 1
	fi
	target="$1"
	p2v_ours "$target" || return 1
	p2v_getbin || return 1
	p2v_batch
	work="$P2VITMP.rebuild"
	rm -rf "$work"
	mkdir -p "$work"
	cp "$target" "$work/orig.sh"
	# clean tree: run the script to produce the body
	own=
	if [ -z "$(git status --porcelain)" ]; then
		own=1
		if ! p2v_under "$target"; then
			rm -rf "$work"
			return 1
		fi
		if ! "./$target"; then
			p2v_restore "$target"
			p2v_unwind
			rm -rf "$work"
			printf "%s\n" "FAILED: $target does not apply, kept as it was" >&2
			return 1
		fi
	elif [ -n "$(p2v_needs "$target")" ]; then
		rm -rf "$work"
		printf "%s\n" "DIRTY TREE: $target needs $(p2v_needs "$target"), use commit_chain and base_fix" >&2
		return 1
	fi
	p2v_splitcompat "$target" "$work" > "$work/blocks"
	p2v_stripcompat "$target" > "$work/bare.sh"
	cp "$work/bare.sh" "$target"
	chmod +x "$target"
	regen "$target"			# base only
	# -C runs the origins itself, from the tree without them
	if [ -n "$own" ]; then
		p2v_restore "$target"
		p2v_unwind
	fi
	p2v_stashed_run "$target" p2v_reapply "$work" "$target"
	st=$?
	# restore only a tree we dirtied
	[ -n "$own" ] && p2v_restore "$target"
	if [ "$st" -ne 0 ]; then
		cp "$work/orig.sh" "$target"
		chmod +x "$target"
		rm -rf "$work"
		printf "%s\n" "FAILED: $target left as it was" >&2
		return 1
	fi
	# -C checked a gated base's anchors against a tree without its origins
	[ -z "$(p2v_needs "$target")" ] || reanchor "$target" || true
	rm -rf "$work"
	printf "%s\n" "REBUILT: $target"
)

# --- bulk operations ---------------------------------------------------------

extract_patches() (
	set -e
	IFS=$P2VIFS
	list=$(p2v_list "$1") || return 1
	for s in $list
	do
		out="${s%.sh}.patch"
		sed '1,/^=== PATCH2VI PATCH ===$/d' "$s" > "$out"
		if [ -s "$out" ]; then
			printf "%s\n" "EXTRACTED: $out"
		else	# no patch section, or an empty one
			rm -f "$out"
			printf "%s\n" "EMPTY: $s" >&2
		fi
	done
)

extract_compats() (
	set -e
	IFS=$P2VIFS
	list=$(p2v_list "$1") || return 1
	p2v_getbin || return 1
	work="$P2VITMP.extract"
	rm -rf "$work"
	mkdir -p "$work" compat
	for s in $list
	do
		p2v_splitcompat "$s" "$work" > "$work/blocks"
		while read -r n reg src <&3
		do
			if [ ! -s "$work/$n.patch" ]; then
				printf "%s\n" "EMPTY: $s block $n" >&2
				continue
			fi
			# name: <script>-<n>-<origins>, ./ and .sh dropped, joined by -
			p="compat/${s%.sh}-$n"
			case $src in
			?*)	p="$p-$(printf '%s' "$src" |
				sed 's|^\./||; s| \./| |g; s/\.sh$//; s/\.sh /-/g')" ;;
			esac
			mv "$work/$n.patch" "$p.patch"
			printf "%s\n" "EXTRACTED: $p.patch"
			$P2VI -o "$p.sh" "$p.patch"
			printf "%s\n" "GENERATED: $p.sh"
		done 3< "$work/blocks"
	done
	rm -rf "$work"
)

dump_patch() (
	set -e
	IFS=$P2VIFS
	if [ "$#" -ne 1 ] || [ -z "$1" ]; then
		echo "Usage: dump_patch file.sh" >&2
		return 1
	fi
	p2v_ours "$1"
	work=$(mktemp -d "${TMPDIR:-/tmp}/p2vi.dump.XXXXXX")
	trap 'rm -rf "$work"' EXIT
	trap 'exit 1' HUP INT TERM
	p2v_splitcompat "$1" "$work" > "$work/blocks"
	printf "%s\n" "# === $1: embedded patch ==="
	sed '1,/^=== PATCH2VI PATCH ===$/d' "$1"
	while read -r n reg src <&3
	do
		printf "%s\n" "# === compat $n (reg $reg)${src:+ from $src} ==="
		cat "$work/$n.patch"
	done 3< "$work/blocks"
)

view_patch() (
	set -e
	if [ "$#" -ne 1 ] || [ -z "$1" ]; then
		echo "Usage: view_patch file.sh" >&2
		return 1
	fi
	p2v_ours "$1"
	base=${1##*/}
	base=${base%.sh}
	out="/tmp/$base.patch"
	if ! { : > "$out"; } 2>/dev/null; then
		out="$base.patch"
		: > "$out"
	fi
	dump_patch "$1" > "$out"
	printf "%s\n" "VIEWING: $out" >&2
	[ -x ./vi ] && editor=./vi || editor=vi
	p2v_tty "${EDITOR:-$editor}" "$out"
)

# Like git diff <commit>^ <commit>, restricted to stored patches and compat diffs.
# Usage: p2v_commit pager-option quiet [commit] [file.sh ...] (commit defaults to HEAD)
# commit may be -N (HEAD~N) or -N-M (HEAD~M through HEAD~N, combined)
# quiet non-empty: hide changes to the patches' context, @@ and index lines
p2v_commit() (
	set -e
	pager=$1
	quiet=$2
	shift 2
	new=${1:-HEAD}
	case $new in
	-[0-9]|-[0-9]*[0-9])
		new=${new#-}
		old=HEAD~${new#*-}
		new=HEAD~${new%%-*} ;;
	*) old=$new ;;
	esac
	commit=$(git rev-parse --verify "$new^{commit}")
	old=$(git rev-parse --verify "$old^{commit}")
	[ "$#" -eq 0 ] || shift
	[ "$#" -gt 0 ] || set -- '*.sh'
	parent=$(git rev-parse --verify -q "$old~1^{commit}" 2>/dev/null || true)
	work=$(mktemp -d "${TMPDIR:-/tmp}/p2vi.diff.XXXXXX")
	trap 'rm -rf "$work"' EXIT
	trap 'exit 1' HUP INT TERM
	if [ -n "$parent" ]; then
		git diff --name-only --no-renames --no-relative "$parent" "$commit" -- "$@" > "$work/files"
	else
		git diff --name-only --root "$commit" -- "$@" > "$work/files"
	fi
	cat > "$work/extract.awk" <<'EOF'
/^=== PATCH2VI PATCH ===$/ { patch = 1 }
patch { print; next }
!compat && /^=== PATCH2VI COMPAT / { compat = 1; end = "=== END COMPAT " $4 " ==="; print; next }
compat && $0 == end { compat = 0; next }
compat { print }
EOF
	# Reads a full-context diff of two extracts and prints the old one with
	# the new one's text wherever only noise differs, so that diffing it
	# against the new one leaves the real changes.
	cat > "$work/quiet.awk" <<'EOF'
!body { if (/^@@ /) body = 1; next }
/^\\/ { next }
{ op = substr($0, 1, 1); l = substr($0, 2); noise = l ~ /^( |@@ |index |$)/ }
op != "-" { hdr = "" }
op == "-" && noise { if (l ~ /^@@ /) hdr = l; next }
op == "+" && !noise { next }
hdr != "" { print hdr; hdr = "" }	# a dropped hunk: keep where it was
{ print l }
EOF
	root=$(git rev-parse --show-toplevel)
	command cd "$root"
	mkdir "$work/a" "$work/b"
	while IFS= read -r s
	do
		mkdir -p "$work/a/$(dirname "$s")" "$work/b/$(dirname "$s")"
		: > "$work/old"
		if [ -n "$parent" ] && git cat-file -e "$parent:$s" 2>/dev/null; then
			git show "$parent:$s" > "$work/old"
		fi
		awk -f "$work/extract.awk" "$work/old" > "$work/a/$s"
		: > "$work/new"
		if git cat-file -e "$commit:$s" 2>/dev/null; then
			git show "$commit:$s" > "$work/new"
		fi
		awk -f "$work/extract.awk" "$work/new" > "$work/b/$s"
		[ -n "$quiet" ] || continue
		git --no-pager diff --no-index --no-color --no-ext-diff -U1000000 \
			-- "$work/a/$s" "$work/b/$s" > "$work/full" || [ "$?" -eq 1 ]
		[ -s "$work/full" ] || continue
		awk -f "$work/quiet.awk" "$work/full" > "$work/a/$s"
	done < "$work/files"
	command cd "$work"
	status=0
	git "$pager" diff --no-index --no-prefix -- a b || status=$?
	[ "$status" -le 1 ]
)

dump_commit() { p2v_commit --no-pager "" "$@"; }

dump_changes() { p2v_commit --no-pager 1 "$@"; }

view_commit() { p2v_commit --paginate "" "$@"; }

view_changes() { p2v_commit --paginate 1 "$@"; }

# The origins script $1 depends on, out of the edge list compat_order builds.
p2v_deps() { awk -v s="$1" '$1 == s && NF > 1 { print $2 }' "$P2VITMP.edges"; }

# Chain $1 as a command line: ./first rest... (each passes on $P2VI_PATCH).
p2v_cmdline() (
	IFS=$P2VIFS
	line=
	for c in $1
	do
		case $c in ./*) ;; *) [ -z "$line" ] && c="./$c" ;; esac
		line="${line:+$line }$c"
	done
	printf "%s\n" "$line"
)

# Run the scripts in list $1 in order via patch2vi -e; first failure wins.
p2v_runlist() (
	IFS=$P2VIFS
	[ -n "$1" ] || return 0
	$P2VI -e $1 >/dev/null 2>&1
)

# Save the caller's modified scripts, README and $1 into $P2VITMP.keep.
p2v_keepsh() (
	IFS=$P2VIFS
	rm -rf "$P2VITMP.keep"
	mkdir -p "$P2VITMP.keep"
	git status --porcelain -- '*.sh' ':!compat' | while read -r p2v_st p2v_f
	do
		cp "$p2v_f" "$P2VITMP.keep/"
	done
	for p2v_f in README "$1"
	do
		[ -n "$p2v_f" ] && [ -e "$p2v_f" ] && cp "$p2v_f" "$P2VITMP.keep/"
	done
	return 0
)

# p2v_restore, scripts included, then put p2v_keepsh's copies back.
p2v_restore_sh() (
	IFS=$P2VIFS
	p2v_restore
	git checkout -- '*.sh' ':!compat' >/dev/null 2>&1
	for p2v_k in "$P2VITMP.keep"/*
	do
		[ -e "$p2v_k" ] && cp "$p2v_k" .
	done
	return 0
)

# The tree a search node hands its children, saved as a snapshot: every
# Snapshot tracked and untracked files (except compat/) into DIR.
p2v_state_save() {
	rm -rf "$1"
	mkdir -p "$1"
	git ls-files -z -c -o --exclude-standard -- ':!compat' |
		xargs -0 cp --parents --target-directory="$1"
}

# Restore snapshot DIR over the tree, removing files added since.
# Usage: p2v_state_load DIR
p2v_state_load() {
	git ls-files -z --others --exclude-standard -- ':!compat' |
		xargs -0 rm -f
	cp -a "$1/." .
}

# Candidates in $1 with no unapplied origins left in $1.
# Usage: p2v_ready CANDIDATES
p2v_ready() {
	awk -v rest=" $1 " '
	NF > 1 && index(rest, " " $2 " ")	{ dep[$1] = dep[$1] " " $2 }
	END {
		n = split(substr(rest, 2, length(rest) - 2), a, " ")
		for (i = 1; i <= n; i++) {
			ok = 1
			m = split(dep[a[i]], ds, " ")
			for (j = 1; j <= m; j++)
				if (index(rest, " " ds[j] " "))
					ok = 0
			if (ok)
				print a[i]
		}
	}' "$P2VITMP.edges" 2>/dev/null
}
# DFS over apply orders: $1 is the chain so far, $2 the candidates left.
# Prints the first complete order that applies. Each level restores its
# parent's snapshot ($P2VITMP.state.<depth>) and applies one script on top.
p2v_search() (
	IFS=$P2VIFS
	if [ -z "$2" ]; then
		# skip orders whose build already failed
		p2v_n=$(cat "$P2VITMP.skip" 2>/dev/null || echo 0)
		[ "$p2v_n" -le 0 ] && { printf "%s\n" "$1"; return 0; }
		printf "%s\n" "$((p2v_n - 1))" > "$P2VITMP.skip"
		return 1
	fi
	# origins already applied in the snapshot
	P2VI_PATCH=$1
	export P2VI_PATCH
	# depth = chain length; loads state.<d>, saves state.<d+1>
	p2v_d=0
	for p2v_w in $1
	do
		p2v_d=$((p2v_d + 1))
	done
	# the first candidate runs on the tree as left; later ones reload
	p2v_fresh=1
	for c in $(p2v_ready "$2")
	do
		p2v_gate "$1" "$c" || continue
		[ -n "$p2v_fresh" ] || p2v_state_load "$P2VITMP.state.$p2v_d" || continue
		p2v_fresh=
		p2v_runlist "$c" || continue
		rest=
		for o in $2
		do
			[ "$o" = "$c" ] || rest="$rest $o"
		done
		# a leaf needs no snapshot
		[ -n "$rest" ] && p2v_state_save "$P2VITMP.state.$((p2v_d + 1))"
		p2v_search "$1 $c" "$rest" && return 0
	done
	return 1
)

# Set up for searches: save the caller's work, refuse dirty sources, build
# the edge list.
p2v_search_begin() (
	IFS=$P2VIFS
	p2v_keepsh "$1"
	# refuse dirty sources, except what p2v_keepsh saved
	dirty=$(p2v_git_src status --porcelain | while read -r st f
		do
			[ -e "$P2VITMP.keep/${f##*/}" ] || printf "%s\n" "$f"
		done)
	if [ -n "$dirty" ]; then
		echo "DIRTY TREE: commit or stash the sources first" >&2
		rm -rf "$P2VITMP.keep"
		return 1
	fi
	p2v_getbin || return 1
	# edge list: "script" per script, "script origin" per origin
	for s in $(p2v_scripts)
	do
		printf "%s\n" "$s"
		{ p2v_origins "$s"; p2v_needs "$s" | tr ' ' '\n'; } |
		sed 's|^\./||' | sort -u |
		while read -r d
		do
			printf "%s %s\n" "$s" "$d"
		done
	done > "$P2VITMP.edges"
)

# Clean up after p2v_search_begin.
p2v_search_end() {
	rm -rf "$P2VITMP.keep"
	rm -f "$P2VITMP.edges" "$P2VITMP.skip" "$P2VITMP.build"
	rm -rf "$P2VITMP".state.*
}

# $1 and its origins, transitively, dependencies first.
p2v_closure() {
	awk -v target="$1" '
	function walk(s, i) {
		if (s in seen)
			return
		seen[s] = 1
		for (i = 1; i <= ndep[s]; i++)
			walk(dep[s, i])
		print s
	}
	NF > 1 && !(($1 SUBSEP $2) in edge) {
		edge[$1 SUBSEP $2] = 1
		dep[$1, ++ndep[$1]] = $2
	}
	END { walk(target) }
	' "$P2VITMP.edges"
}

# Print the first order of candidates $1 that applies and builds, as a command
# line; 1 if none. $2 silences build output.
# Usage: p2v_chain candidates [quiet]
p2v_chain() (
	IFS=$P2VIFS
	skip=0
	while :
	do
		printf "%s\n" "$skip" > "$P2VITMP.skip"
		# root snapshot for the search
		p2v_state_save "$P2VITMP.state.0"
		chain=$(p2v_search "" "$1")
		searched=$?
		p2v_restore_sh
		if [ "$searched" -ne 0 ]; then
			# show the last failed build's output
			if [ "$skip" -gt 0 ]; then
				printf "%s\n" "LAST BUILD: $line" >&2
				cat "$P2VITMP.build" >&2
			fi
			return 1
		fi
		line=$(p2v_cmdline "$chain")
		printf "%s\n" "BUILDING: $line" >&2
		p2v_runlist "$chain"
		CFLAGS=-O0 ./cbuild.sh build > "$P2VITMP.build" 2>&1
		built=$?
		p2v_restore_sh
		if [ "$built" -eq 0 ]; then
			[ -z "$2" ] && cat "$P2VITMP.build" >&2
			printf "%s\n" "$line"
			return 0
		fi
		printf "%s\n" "BUILD FAILED: $line, trying next order" >&2
		skip=$((skip + 1))
	done
)

# Targets come from the edge list; README's chain list is matched by its
# "Every line below is one full chain" header up to the "patch2vi.sh" line.
compat_order() (
	IFS=$P2VIFS
	p2v_search_begin "$1" || return 1
	: > "$P2VITMP.order"
	st=0
	for target in $(awk 'NF > 1 { print $1 }' "$P2VITMP.edges" | sort -u)
	do
		printf "%s\n" "CHECKING: $target" >&2
		line=$(p2v_chain "$(p2v_closure "$target")")
		if [ -z "$line" ]; then
			printf "%s\n" "NO ORDER: $target, left out" >&2
			st=1
			continue
		fi
		printf "%s\n" "$line" >> "$P2VITMP.order"
	done
	p2v_search_end
	if [ -z "$1" ]; then
		cat "$P2VITMP.order"
		rm -f "$P2VITMP.order"
		return $st
	fi
	# replace the chain list in README (idempotent)
	awk -v order="$P2VITMP.order" '
	/^Every line below is one full chain/	{ skip = 1 }
	/^patch2vi\.sh$/			{
		skip = 0
		print "Every line below is one full chain, in an order that applies."
		print "Patches not listed are unconstrained. Combinations are generated"
		print "by compat_order in patch2vi.sh."
		print ""
		while ((getline line < order) > 0)
			print line
		close(order)
		print ""
	}
	!skip					{ print }
	' "$1" > "$P2VITMP.readme"
	cp "$P2VITMP.readme" "$1"
	rm -f "$P2VITMP.readme" "$P2VITMP.order"
	printf "%s\n" "UPDATED: $1" >&2
	return $st
)

# All 2^(n-1) subsets of list $1 that keep its last name, smallest first.
p2v_subsets() {
	printf "%s\n" "$1" | awk '
	{ a[++n] = $1 }
	END {
		for (m = 0; m < 2 ^ (n - 1); m++) {
			s = ""
			for (i = 1; i < n; i++)
				if (int(m / 2 ^ (i - 1)) % 2)
					s = s a[i] " "
			print s a[n]
		}
	}
	'
}

# Subsets via p2v_subsets; each one is a full p2v_chain search, so cap with $1.
compat_check() (
	IFS=$P2VIFS
	max=$1
	p2v_search_begin || return 1
	: > "$P2VITMP.bad"
	n=0
	for target in $(awk 'NF > 1 { print $1 }' "$P2VITMP.edges" | sort -u)
	do
		p2v_subsets "$(p2v_closure "$target")" > "$P2VITMP.subsets"
		combos=$(wc -l < "$P2VITMP.subsets" | tr -d ' ')
		printf "%s\n" "CHECKING: $target, $combos combinations" >&2
		# a combination at a time off fd 3, since the body runs whole
		# scripts, which own stdin; c counts this target's combinations,
		# n all of them, for the summary
		c=0
		stop=
		while read -r sub <&3
		do
			if [ -n "$max" ] && [ "$c" -ge "$max" ]; then
				stop=1
				break
			fi
			# a gate is meant to refuse these
			for s in $sub
			do
				p2v_gate "$sub" "$s" || continue 2
			done
			c=$((c + 1))
			n=$((n + 1))
			p2v_chain "$sub" quiet > /dev/null && continue
			line=$(p2v_cmdline "$sub")
			printf "%s\n" "FAILED: $line" >&2
			printf "%s\n" "$line" >> "$P2VITMP.bad"
		done 3< "$P2VITMP.subsets"
		[ -z "$stop" ] || continue
	done
	rm -f "$P2VITMP.subsets"
	p2v_search_end
	bad=$(wc -l < "$P2VITMP.bad" | tr -d ' ')
	printf "%s\n" "CHECKED: $n combinations, $bad failed" >&2
	cat "$P2VITMP.bad"
	rm -f "$P2VITMP.bad"
	[ "$bad" -eq 0 ]
)

# A is re-emitted bare, B is the script as is; their tree diff is the block.
recompat() (
	set -e
	if [ -z "$1" ]; then
		echo "Usage: recompat target.sh [origin.sh]" >&2
		return 1
	fi
	target="$1"
	p2v_ours "$target"
	p2v_getbin || return 1
	if [ -n "$2" ]; then
		list="$2"
	else	# an origin with a single block is already collapsed
		list=$(p2v_compatsrc "$target" | sort | uniq -d)
		if [ -z "$list" ]; then
			printf "%s\n" "NOTHING TO COLLAPSE: $target" >&2
			return 0
		fi
	fi
	p2v_batch
	# keep going past missed hunks, so A is a full tree
	export QF2=1
	work="$P2VITMP.recompat"
	# labels may hold spaces: read by line, off fd 3 (scripts own stdin)
	while read -r origin <&3
	do
		[ -n "$origin" ] || continue
		p2v_eachorigin "$origin" p2v_ours
		n=$(p2v_compatsrc "$target" | grep -cxF "$origin") || n=0
		if [ "$n" -eq 0 ]; then
			printf "%s\n" "NO BLOCKS: $target from $origin" >&2
			continue
		fi
		rm -rf "$work"
		mkdir -p "$work"
		cp "$target" "$work/orig.sh"
		p2v_restore
		# A: the collision without this origin's blocks
		p2v_stripcompat "$target" "$origin" > "$work/bare.sh"
		chmod +x "$work/bare.sh"
		p2v_reemit "$work/bare.sh"
		p2v_runchain "$origin" "$work/bare.sh"
		a=$(p2v_snaptree)
		p2v_restore
		# B: with this origin's blocks
		p2v_runchain "$origin" "$target"
		b=$(p2v_snaptree)
		git diff-tree -p "$a" "$b" > "$work/compat.patch"
		p2v_restore
		if [ ! -s "$work/compat.patch" ]; then
			printf "%s\n" "EMPTY: $origin resolves nothing, $target kept" >&2
			continue
		fi
		p2v_stripcompat "$target" "$origin" > "$work/new.sh"
		cp "$work/new.sh" "$target"
		chmod +x "$target"
		p2v_reemit "$target"
		if ! p2v_co "$origin" "$target" "$work/compat.patch"; then
			cp "$work/orig.sh" "$target"
			chmod +x "$target"
			p2v_restore
			printf "%s\n" "FAILED: $target <- $origin, left as it was" >&2
			return 1
		fi
		p2v_restore
		# -C checked the base's anchors against this tree: redo them
		reanchor "$target" || true
		printf "%s\n" "COLLAPSED: $target <- $origin, $n blocks into 1"
	done 3<<EOF
$list
EOF
	rm -rf "$work"
)

reindex() (
	set -e
	IFS=$P2VIFS
	dobuild=
	case "$1" in
	1)	dobuild=1; list=$(p2v_scripts) ;;
	*)	list=$(p2v_list "$1") || return 1 ;;
	esac
	for s in $list
	do
		printf "%s\n" "SCRIPT: $s"
		p2v_under "$s"
		"./$s"
		[ -n "$dobuild" ] && ./cbuild.sh build
		p2v_snapdiff "$P2VITMP"
		p2v_unwind
		p2v_splice "$s" "$P2VITMP"
		rm -f "$P2VITMP"
		git add "$s"
		printf "\n"
	done
	rm -f tmp *.orig *.rej
)

discard_compats() (
	set -e
	IFS=$P2VIFS
	list=$(p2v_list "$1") || return 1
	p2v_getbin || return 1
	for s in $list
	do
		grep -q '^=== PATCH2VI COMPAT ' "$s" || continue
		p2v_stripcompat "$s" > "$P2VITMP.compat"
		cp "$P2VITMP.compat" "$s"
		rm -f "$P2VITMP.compat"
		chmod +x "$s"
		p2v_reemit "$s"
		printf "%s\n" "DISCARDED: $s"
	done
)

# Each script runs alone (not chained), so P2VI_PATCH is threaded by hand.
commit_chain() (
	set -e
	IFS=$P2VIFS
	if [ "$#" -eq 0 ]; then
		echo "Usage: commit_chain script.sh..." >&2
		return 1
	fi
	for s in "$@"
	do
		if [ ! -f "$s" ] || ! p2v_ours "$s"; then
			printf "%s\n" "NOT A PATCH2VI SCRIPT: $s" >&2
			return 1
		fi
	done
	if [ -n "$(git status --porcelain)" ]; then
		echo "DIRTY TREE: commit or stash first" >&2
		return 1
	fi
	# the target may move to other origins, but they must be right
	done= i=0
	for s in "$@"
	do
		i=$((i + 1))
		if [ "$i" -lt "$#" ] && ! p2v_gate "$done" "$s"; then
			printf "%s\n" "GATED: $s needs $(p2v_needs "$s") before it" >&2
			return 1
		fi
		done="$done ${s#./}"
	done
	p2v_batch
	# keep going past missed hunks; never fail early
	QF2=1
	P2VI_PATCH=
	export QF2 P2VI_PATCH
	for s in "$@"
	do
		s=${s#./}
		printf "%s\n" "RUNNING: $s" >&2
		run=./$s
		if ! p2v_gate "$P2VI_PATCH" "$s"; then
			printf "%s\n" "GATE OFF: $s needs $(p2v_needs "$s"), base_fix will gate it on this chain" >&2
			run=$P2VITMP.ungated
			cp "$s" "$run"
			p2v_mark "$run" "# Generated by patch2vi from unified diff"
		fi
		"$run" || printf "%s\n" "FAILED: $s, committing anyway" >&2
		rm -f "$P2VITMP.ungated"
		git add -A
		git commit -q --allow-empty -m "tmp: $s"
		P2VI_PATCH="$P2VI_PATCH $s"
	done
	printf "%s\n" "DONE: $# commits" >&2
)

# Soft reset, then per-file restore: a hard reset would clobber unrelated work.
commit_drop() (
	set -e
	IFS=$P2VIFS
	n=${1:-1}
	case $n in
	''|*[!0-9]*|0)
		echo "Usage: commit_drop [N]" >&2
		return 1
		;;
	esac
	subj=$(git log -n "$n" --format=%s)
	if [ "$(printf '%s\n' "$subj" | grep -c '^tmp: ')" -ne "$n" ]; then
		printf "%s\n" "NOT ALL tmp: COMMITS in the last $n:" "$subj" >&2
		return 1
	fi
	base=$(git rev-parse "HEAD~$n")
	git -c core.quotepath=off diff --name-only --no-renames "$base" HEAD \
		> "$P2VITMP.drop"
	# never clobber uncommitted work in a file the commits touched
	busy=$(git -c core.quotepath=off status --porcelain --no-renames |
		cut -c4- | grep -Fxf "$P2VITMP.drop" || true)
	if [ -n "$busy" ]; then
		printf "%s\n" "UNCOMMITTED CHANGES in files to drop, commit or stash:" "$busy" >&2
		rm -f "$P2VITMP.drop"
		return 1
	fi
	git reset -q --soft "$base"
	while IFS= read -r f
	do
		if git cat-file -e "$base:$f" 2>/dev/null; then
			git checkout -q "$base" -- "$f"
		else	# added by the commits
			git rm -q --cached --ignore-unmatch -- "$f"
			rm -f "$f"
			case $f in */*) rmdir -p "${f%/*}" 2>/dev/null || true ;; esac
		fi
	done < "$P2VITMP.drop"
	c=$(wc -l < "$P2VITMP.drop" | tr -d ' ')
	rm -f "$P2VITMP.drop"
	printf "%s\n" "DROPPED: $n commits, $c files, now at $(git log -1 --format='%h %s')" >&2
)

# Build the tree with the project's *build.sh (cbuild.sh, build.sh, ...), the
# first one that is not a generated script. None there: nothing to do.
# A subshell: callers have globbing off.
p2v_prebuild() (
	set +f
	for s in ./*build.sh
	do
		[ -f "$s" ] && [ -x "$s" ] && ! p2v_ours "$s" || continue
		"$s" b >&2
		return
	done
	return 0
)

# Order matters: the fix is saved and the tree reverted before commit_drop,
# and -C runs on the dropped tree, so reanchor needs the tmp: commits.
compat_fix() (
	set -e
	IFS=$P2VIFS
	# the run of tmp: commits at HEAD, oldest first
	chain=$(git log --format=%s | sed -n '/^tmp: /!q; s/^tmp: //p' | sed -n '1!G;h;$p')
	n=$(printf '%s' "$chain" | grep -c '' || true)
	if [ "$n" -lt 2 ]; then
		echo "NO CHAIN: need at least 2 tmp: commits at HEAD (origins + target)" >&2
		return 1
	fi
	tgt=$(printf '%s\n' "$chain" | tail -n 1)
	origins=$(printf '%s\n' "$chain" | sed '$d' | tr '\n' ' ' | sed 's/ $//')
	if [ ! -f "$tgt" ] || ! p2v_ours "$tgt"; then
		printf "%s\n" "NOT A PATCH2VI SCRIPT: $tgt" >&2
		return 1
	fi
	label=$(p2v_compatsrc "$tgt" | sort -u | while IFS= read -r l
		do
			[ "$(printf '%s\n' $l | sed 's|^\./||' | tr '\n' ' ' | sed 's/ $//')" = "$origins" ] &&
				{ printf '%s\n' "$l"; break; }
		done) || true
	label=${label:-$origins}
	printf "%s\n" "CHAIN: $label -> $tgt" >&2
	# sources only: our scripts are generated, but other *.sh (cbuild.sh)
	# are sources a fix may edit
	p2v_scripts > "$P2VITMP.ours"
	echo patch2vi.sh >> "$P2VITMP.ours"
	set -f
	ps=". :!*.patch :!compat"
	while IFS= read -r s
	do
		ps="$ps :!$s"
	done < "$P2VITMP.ours"
	new=$(p2v_newfiles | grep -v -e '^compat/' -e '\.patch$' | grep -vxF -f "$P2VITMP.ours" || true)
	rm -f "$P2VITMP.ours"
	p2v_addnew "$new"
	rc=0
	git diff --binary HEAD -- $ps > "$P2VITMP.fix" || rc=$?
	# undo intent-to-add
	[ -z "$new" ] || printf '%s\n' "$new" | xargs git reset -q HEAD --
	if [ "$rc" -ne 0 ] || [ ! -s "$P2VITMP.fix" ]; then
		echo "NO FIX: no source edits in the tree" >&2
		rm -f "$P2VITMP.fix"
		return 1
	fi
	# build the edited tree before reverting it; on failure leave it all as is
	if ! p2v_prebuild; then
		echo "BUILD FAILED: edits left in the tree" >&2
		rm -f "$P2VITMP.fix"
		return 1
	fi
	# pre-image candidates for reanchor: the tmp: commits and their base
	cands=$(git rev-list --reverse -n "$((n + 1))" HEAD)
	keep=/tmp/compat_fix.$$.patch
	cp "$P2VITMP.fix" "$keep"
	git checkout -q HEAD -- $ps
	p2v_dropnew "$new"
	set +f
	if ! commit_drop "$n" || ! p2v_getbin; then
		printf "%s\n" "FAILED, fix kept: $keep" >&2
		rm -f "$P2VITMP.fix"
		return 1
	fi
	p2v_batch
	if ! p2v_co "$label" "$tgt" "$P2VITMP.fix"; then
		printf "%s\n" "FAILED: $tgt compat, fix kept: $keep" >&2
		rm -f "$P2VITMP.fix"
		return 1
	fi
	# -C checked the base's anchors against the dropped tree: redo them
	reanchor "$tgt" $cands || true
	rm -f "$P2VITMP.fix" "$keep"
	printf "%s\n" "FIXED: $tgt compat on $label" >&2
)

# Like compat_fix, but the edits become the target's new base patch:
# the diff from the commit before the target's tmp: commit to the tree.
base_fix() (
	set -e
	IFS=$P2VIFS
	chain=$(git log --format=%s | sed -n '/^tmp: /!q; s/^tmp: //p' | sed -n '1!G;h;$p')
	n=$(printf '%s' "$chain" | grep -c '' || true)
	if [ "$n" -lt 1 ]; then
		echo "NO CHAIN: need tmp: commits at HEAD (origins + target)" >&2
		return 1
	fi
	tgt=$(printf '%s\n' "$chain" | tail -n 1)
	if [ ! -f "$tgt" ] || ! p2v_ours "$tgt"; then
		printf "%s\n" "NOT A PATCH2VI SCRIPT: $tgt" >&2
		return 1
	fi
	printf "%s\n" "CHAIN: $(printf '%s\n' "$chain" | tr '\n' ' ')" >&2
	# the base patch applies on top of the origins: HEAD~1
	pre=$(git rev-parse HEAD~1)
	# sources only: not generated scripts, this file or extracted files
	p2v_scripts > "$P2VITMP.ours"
	echo patch2vi.sh >> "$P2VITMP.ours"
	set -f
	ps=". :!*.patch :!compat"
	while IFS= read -r s
	do
		ps="$ps :!$s"
	done < "$P2VITMP.ours"
	new=$(p2v_newfiles | grep -v -e '^compat/' -e '\.patch$' | grep -vxF -f "$P2VITMP.ours" || true)
	rm -f "$P2VITMP.ours"
	p2v_addnew "$new"
	rc=0 edits=0
	git diff "$pre" -- $ps > "$P2VITMP.base" || rc=$?
	git diff --quiet HEAD -- $ps || edits=1
	[ -z "$new" ] || printf '%s\n' "$new" | xargs git reset -q HEAD --
	needs=$(printf '%s\n' "$chain" | sed '$d' | tr '\n' ' ' | sed 's/ $//')
	was=$(p2v_needs "$tgt")
	# without edits there may still be a gate to change
	if [ "$rc" -ne 0 ] || { [ "$edits" -eq 0 ] && [ "$was" = "$needs" ]; }; then
		echo "NO FIX: no edits since the chain, and the gate is the same" >&2
		rm -f "$P2VITMP.base"
		return 1
	fi
	# build the edited tree before reverting it; on failure leave it all as is
	if ! p2v_prebuild; then
		echo "BUILD FAILED: edits left in the tree" >&2
		rm -f "$P2VITMP.base"
		return 1
	fi
	keep=/tmp/base_fix.$$.patch
	cp "$P2VITMP.base" "$keep"
	git checkout -q HEAD -- $ps
	set +f
	p2v_dropnew "$new"
	if ! commit_drop "$n" || ! p2v_getbin; then
		printf "%s\n" "FAILED, base patch kept: $keep" >&2
		rm -f "$P2VITMP.base"
		return 1
	fi
	cp "$tgt" "$P2VITMP.orig"
	# commit_chain goes on past missed hunks. Nobody edited them back in, so
	# they would be lost from the base patch: run it again, strictly.
	if [ "$edits" -eq 0 ]; then
		cp "$tgt" "$P2VITMP.ungated"
		p2v_mark "$P2VITMP.ungated" "# Generated by patch2vi from unified diff"
		rc=0
		( unset QF2; P2VI_PATCH=; export P2VI_PATCH
		p2v_runchain "$needs" "$P2VITMP.ungated" ) || rc=$?
		rm -f "$P2VITMP.ungated"
		p2v_restore
		if [ "$rc" -ne 0 ]; then
			printf "%s\n" "MISSED HUNKS: $tgt on ${needs:-nothing}: commit_chain again and edit them in" >&2
			rm -f "$P2VITMP.base" "$P2VITMP.orig" "$keep"
			return 1
		fi
	fi
	p2v_splice "$tgt" "$P2VITMP.base"
	# only a gated script needs base_fix's header
	head="# Generated by patch2vi from unified diff"
	[ -z "$needs" ] || head="# Generated by base_fix on top of: $needs"
	p2v_mark "$tgt" "$head"
	# the stored patch's index lines name $pre's blobs: anchors see them
	if ! p2v_anchored "$tgt" 1 "$pre"; then
		cp "$P2VITMP.orig" "$tgt"
		chmod +x "$tgt"
		printf "%s\n" "FAILED: $tgt left as it was, base patch kept: $keep" >&2
		rm -f "$P2VITMP.base" "$P2VITMP.orig"
		return 1
	fi
	rm -f "$P2VITMP.base" "$P2VITMP.orig" "$keep"
	printf "%s\n" "BASE UPDATED: $tgt" >&2
	[ "$was" = "$needs" ] ||
		printf "%s\n" "GATE CHANGED: $tgt needs ${needs:-nothing}, was ${was:-nothing}" >&2
)

run_patches() (
	set -e
	IFS=$P2VIFS
	for s in $(p2v_scripts)
	do
		printf "%s\n" "RUNNING: $s"
		p2v_runchain "$(p2v_needs "$s")" "$s"
		[ "$1" = "1" ] && ./cbuild.sh build
		# extracted patches are not the run's leavings: keep them
		new=$(p2v_newfiles | grep -v '\.patch$' || true)
		git checkout . >/dev/null 2>&1
		p2v_dropnew "$new"
		printf "\n"
	done
)

regen_all() (
	set -e
	IFS=$P2VIFS
	n=0
	for s in $(p2v_scripts)
	do
		p2v_under "$s"
		"./$s"
		new=$(p2v_newfiles)
		p2v_addnew "$new"
		gitdiff2vi "$s"
		p2v_checkout_but "$s"
		p2v_dropnew "$new"
		new=
		p2v_unwind
		git add "$s"
		if ! git diff --cached --quiet; then
			git commit -m "$s: regen"
			n=$((n + 1))
		fi
		git reset --hard
		p2v_dropnew "$new"
	done
	if [ -z "$1" ] && [ "$n" -gt 0 ]; then
		git reset HEAD~$n
		git add .
	fi
)

rebuild_all() (
	IFS=$P2VIFS
	n=0
	if [ -n "$(git status --porcelain)" ]; then
		echo "DIRTY TREE: commit or stash first" >&2
		return 1
	fi
	[ -z "$1" ] && p2v_batch
	for s in $(p2v_scripts)
	do
		if ! rebuild "$s"; then
			printf "%s\n" "STOPPED: $s, $n rebuilt before it" >&2
			return 1
		fi
		git add "$s"
		if ! git diff --cached --quiet; then
			git commit -m "$s: rebuild" || return 1
			n=$((n + 1))
		fi
		# leave a clean tree for the next rebuild
		git checkout -- .
		p2v_dropnew "$(p2v_newfiles)"
	done
	if [ -z "$1" ] && [ "$n" -gt 0 ]; then
		git reset HEAD~$n
		git add .
	fi
)
