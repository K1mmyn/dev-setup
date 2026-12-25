#!/usr/bin/env bash
# Track and combine the changes of /k-work agents, and stage them one section at a time.
# Only "next" stages and only "commit" commits. Never pushes.
#
#   snapshot              print an id for the project's files as they are now
#   changed|diff <what>   list or show changes. <what> is a snapshot id, a copy (not pulled yet),
#                         task:<n>, section (the one staged last) or all (everything uncommitted)
#   add <copy>...         make a separate copy of the project for each agent
#   pull <copy> [<n>]     bring a copy's changes in as part of task <n>; on conflict, change nothing
#   record <n> <id>       note that everything changed since snapshot <id> belongs to task <n>
#   refresh <copy>        bring the project's changes into a copy, with conflict markers if needed
#   remove <copy>...      delete copies whose changes have all been pulled
#   copies                list copies, and whether they hold changes that were not pulled
#   review [<n|all>]      list what there is to review; a task only from the master pane. Without <n>:
#                         every task of the run, and uncommitted files that belong to none
#   plan <n|all> < list   set the review sections: one "section<TAB>file" line per changed file. Files in
#                         the section "Not committed" are never staged; test files must be in it
#   tests < files         print the test files in a list of files
#   next [--whole]        stage the next section; --whole stages its files in full
#   commit < message      commit the section staged last; refuses if anything else is staged
#
# A copy is a git worktree in .claude/worktrees. refs/worktree/k-work/copy/<copy> holds the state it
# was last in step with the project, main the project after the last add or pull, and
# task/<n>/<part>/before and after each part of a task. Plans are in .git/k-work.
set -euo pipefail

die() { echo "k-git: $*" >&2; exit 1; }

TOP=$(git rev-parse --show-toplevel 2>/dev/null) || die "not a git project"
cd "$TOP"
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
COPIES="$TOP/.claude/worktrees"
STATE=$(git rev-parse --path-format=absolute --git-path k-work); mkdir -p "$STATE"
REFS=refs/worktree/k-work
export GIT_LITERAL_PATHSPECS=1  # file names are never patterns
git() { command git -c core.quotePath=false "$@"; }

copy_path() {
  [[ "$1" =~ ^[A-Za-z0-9][A-Za-z0-9-]*$ ]] || die "bad copy name: $1"
  echo "$COPIES/$1"
}
need_copy() { copy_path "$1" >/dev/null; git rev-parse -q --verify "refs/worktree/k-work/copy/$1" >/dev/null || die "no copy called $1"; }

# Store all non-ignored files under <dir> as a commit on no branch, using a throwaway index.
# Ignored .sql files count too when git already has .sql files in the same folder: some projects
# ignore the folder their release scripts are in and add each script by force.
snap() {
  local dir=$1 index tree
  index=$(git -C "$dir" rev-parse --path-format=absolute --git-path index)
  rm -f "$TMP/index"; [ ! -f "$index" ] || cp -p "$index" "$TMP/index"  # git needs the old timestamp to spot very recent edits
  GIT_INDEX_FILE="$TMP/index" git -C "$dir" add -A 2>"$TMP/err" || { cat "$TMP/err" >&2; die "could not read the files in $dir"; }
  git -C "$dir" ls-files | sed -n 's|^\(.*\)/[^/]*\.[Ss][Qq][Ll]$|\1|p' | sort -u | while IFS= read -r folder; do
    [ ! -d "$dir/$folder" ] || (cd "$dir" && find "./$folder" -maxdepth 1 -type f -iname '*.sql' -print0)
  done > "$TMP/sql"
  [ ! -s "$TMP/sql" ] || (cd "$dir" && GIT_INDEX_FILE="$TMP/index" xargs -0 git add -f -- < "$TMP/sql") || die "could not read the SQL files in $dir"
  tree=$(GIT_INDEX_FILE="$TMP/index" git -C "$dir" write-tree)
  GIT_AUTHOR_NAME=work GIT_AUTHOR_EMAIL=work@localhost GIT_COMMITTER_NAME=work GIT_COMMITTER_EMAIL=work@localhost \
    git -c commit.gpgsign=false commit-tree "$tree" -m "work snapshot"
}

# Turn the files under <dir> from state <from> into state <to>.
apply() {
  git diff --binary --no-ext-diff --no-textconv --no-renames "$2" "$3" > "$TMP/patch"
  [ ! -s "$TMP/patch" ] || git -C "$1" apply --whitespace=nowarn "$TMP/patch"
}

# range <id|copy>: set FROM and TO
range() {
  if git rev-parse -q --verify "refs/worktree/k-work/copy/$1" >/dev/null; then
    FROM=$(git rev-parse "refs/worktree/k-work/copy/$1"); TO=$(snap "$(copy_path "$1")")
  else
    FROM=$(git rev-parse -q --verify "$1^{tree}") || die "no snapshot or copy called $1"; TO=$(snap "$TOP")
  fi
}

number() { [[ "$1" =~ ^[1-9][0-9]*$ ]] || die "not a task number: $1"; }
parts() { git for-each-ref --sort=version:refname --format='%(refname)' "$REFS/task/$1/*/before" | sed 's|/before$||'; }
record() {
  number "$1"
  local part; part=$(( $(parts "$1" | wc -l) + 1 ))
  git update-ref "$REFS/task/$1/$part/before" "$2"
  git update-ref "$REFS/task/$1/$part/after" "$3"
}
need_master() {
  [ -f "$STATE/master" ] || die "no /k-work run here"
  [ "${TMUX_PANE:-}" = "$(cat "$STATE/master")" ] || die "run this in the master pane ($(cat "$STATE/master"))"
}

# show_changes <what> <git diff option>...
show_changes() {
  local what=$1 part files=(); shift
  if [ "$what" = section ]; then
    [ -s "$STATE/plan" ] && [ -s "$STATE/position" ] || die "no section is staged yet"
    while IFS= read -r part; do files+=("$part"); done < <(section_files "$(cat "$STATE/position")")
    what=$(cat "$STATE/scope"); [ "$what" = all ] || what=task:$what
  fi
  case "$what" in
    task:*)
      number "${what#task:}"; [ -n "$(parts "${what#task:}")" ] || die "nothing is recorded for task ${what#task:} yet"
      for part in $(parts "${what#task:}"); do git diff --no-ext-diff --no-renames "$@" "$part/before" "$part/after" -- ${files[@]+"${files[@]}"}; done ;;
    all) git diff --no-ext-diff --no-renames "$@" HEAD "$(snap "$TOP")" -- ${files[@]+"${files[@]}"} ;;
    *) range "$what"; git diff --no-ext-diff --no-renames "$@" "$FROM" "$TO" ;;
  esac
}
# Test files are never committed. Folders under Views and ViewModels are pages of an app, whatever their name.
TEST_FILES='(^|/)([^/]*[._-])?([Tt]ests?|[Ss]pecs?|__tests__|__mocks__|__snapshots__|[Ee]2[Ee]|[Cc]ypress|TestResults|TestRunner)/'
TEST_FILES+='|(^|/)[^/]*[a-z0-9](Tests?|Specs?)/|(^|/)(test_[^/]*|conftest\.py|[Tt]ests?\.[a-z]+)$'
TEST_FILES+='|[._-]([Tt]ests?|[Ss]pecs?)\.[a-z]+$|[A-Za-z0-9](Tests?|Specs?)\.(cs|vb|java|kt|swift|php|js|ts|tsx|jsx)$|\.snap$'
test_files() { grep -E "$TEST_FILES" | grep -vE '(^|/)(Views|ViewModels)/' || true; }

# staged_section: files staged from the current section; staged_other: all other staged files
staged_section() { git diff --cached --name-only --no-renames | grep -Fxf <(section_files "$(cat "$STATE/position")") || true; }
staged_other() { git diff --cached --name-only --no-renames | grep -vFxf <(section_files "$(cat "$STATE/position")") || true; }

# stage_parts <n> <file>: add task <n>'s changes to a file to the index in $TMP/try. Parts that are
# in there already, from an earlier review of the same task, are skipped.
stage_parts() {
  local part list=() i j skip ok
  while IFS= read -r part; do list+=("$part"); done < <(parts "$1")
  for ((i = 0; i < ${#list[@]}; i++)); do
    git diff --binary --full-index --no-ext-diff --no-textconv --no-renames "${list[i]}/before" "${list[i]}/after" -- "$2" > "$TMP/part$i"
  done
  put() { [ ! -s "$TMP/part$1" ] || GIT_INDEX_FILE="$TMP/$2" git apply --cached --whitespace=nowarn ${3:-} "$TMP/part$1" 2>/dev/null; }
  for ((skip = 0; skip <= ${#list[@]}; skip++)); do
    ok=1
    cp "$TMP/try" "$TMP/undo"
    for ((j = skip - 1; j >= 0; j--)); do put "$j" undo -R || { ok=0; break; }; done
    [ "$ok" = 1 ] || continue
    cp "$TMP/try" "$TMP/new"
    for ((j = skip; j < ${#list[@]}; j++)); do put "$j" new || { ok=0; break; }; done
    [ "$ok" = 1 ] && { mv "$TMP/new" "$TMP/try"; return 0; }
  done
  return 1
}
section_names() { cut -f1 "$STATE/plan" | awk '!seen[$0]++'; }
left_out() { [ ! -s "$STATE/left-out" ] || { echo "Not committed:"; sed 's/^/  /' "$STATE/left-out"; }; }
section_files() { awk -F'\t' -v s="$(section_names | sed -n "$1p")" '$1 == s { print $2 }' "$STATE/plan"; }

# merge <base> <ours> <theirs>: set MERGED; list conflicting files in $TMP/conflicts and return 1 on conflict
merge() {
  local status=0
  git merge-tree --write-tree --name-only --no-messages --merge-base="$1" "$2" "$3" > "$TMP/merge" || status=$?
  [ "$status" -le 1 ] || die "git could not merge"
  MERGED=$(head -1 "$TMP/merge"); sed 1d "$TMP/merge" > "$TMP/conflicts"
  return "$status"
}

cmd=${1:-}; [ $# -eq 0 ] || shift
case "$cmd" in
  snapshot) snap "$TOP" ;;
  changed) [ $# -eq 1 ] || die "usage: changed <what>"; show_changes "$1" --name-status | sort -uk2 ;;
  diff) [ $# -eq 1 ] || die "usage: diff <what>"; show_changes "$1" ;;
  record) [ $# -eq 2 ] || die "usage: record <n> <id>"; from=$(git rev-parse -q --verify "$2^{commit}") || die "no snapshot $2"; record "$1" "$from" "$(snap "$TOP")"; show_changes "task:$1" --name-status | sort -uk2 ;;

  add)
    [ $# -gt 0 ] || die "usage: add <copy>..."
    for name in "$@"; do
      path=$(copy_path "$name")
      [ ! -e "$path" ] && ! git rev-parse -q --verify "refs/worktree/k-work/copy/$name" >/dev/null || die "a copy called $name already exists; nothing was made"
    done
    mkdir -p "$COPIES"
    [ -e "$COPIES/.gitignore" ] || echo '*' > "$COPIES/.gitignore"  # keeps copies out of git status
    now=$(snap "$TOP")
    for name in "$@"; do
      git -c core.hooksPath=/dev/null worktree add -q --detach "$COPIES/$name" "$now" >&2
      git update-ref "refs/worktree/k-work/copy/$name" "$now"
      echo "$name  $COPIES/$name"
    done
    git update-ref refs/worktree/k-work/main "$now"
    ;;

  pull)
    { [ $# -eq 1 ] || [ $# -eq 2 ]; } || die "usage: pull <copy> [<n>]"; need_copy "$1"; [ $# -eq 1 ] || number "$2"
    base=$(git rev-parse "refs/worktree/k-work/copy/$1"); theirs=$(snap "$COPIES/$1"); ours=$(snap "$TOP")
    git diff --name-only --no-renames -z --diff-filter=d "$base" "$theirs" > "$TMP/files"
    if [ -s "$TMP/files" ] && (cd "$COPIES/$1" && xargs -0 grep -lE '^(<<<<<<<|>>>>>>>) ' < "$TMP/files") > "$TMP/marked"; then
      cat "$TMP/marked"; die "conflict markers are still in the files above; nothing was changed"
    fi
    stray=$(git diff --name-only --no-renames refs/worktree/k-work/main "$ours")
    [ -z "$stray" ] || printf 'note: the project also changed outside of pulls:\n%s\n' "$stray"
    merge "$base" "$ours" "$theirs" || { cat "$TMP/conflicts"; die "the files above conflict with the project; nothing was changed"; }
    apply "$TOP" "$ours" "$MERGED"
    git update-ref "refs/worktree/k-work/copy/$1" "$theirs"
    now=$(snap "$TOP"); git update-ref refs/worktree/k-work/main "$now"
    [ $# -eq 1 ] || record "$2" "$ours" "$now"
    echo "pulled $1:"; git diff --name-status --no-renames "$ours" "$MERGED"
    ;;

  refresh)
    [ $# -eq 1 ] || die "usage: refresh <copy>"; need_copy "$1"
    base=$(git rev-parse "refs/worktree/k-work/copy/$1"); theirs=$(snap "$COPIES/$1"); ours=$(snap "$TOP")
    clean=1; merge "$base" "$theirs" "$ours" || clean=0
    apply "$COPIES/$1" "$theirs" "$MERGED"
    git update-ref "refs/worktree/k-work/copy/$1" "$ours"
    if [ "$clean" = 1 ]; then echo "refreshed $1, no conflicts"; else echo "refreshed $1; settle the conflicts in these files:"; cat "$TMP/conflicts"; fi
    ;;

  remove)
    [ $# -gt 0 ] || die "usage: remove <copy>..."
    for name in "$@"; do
      need_copy "$name"
      [ -z "$(git diff --name-only "refs/worktree/k-work/copy/$name" "$(snap "$COPIES/$name")")" ] || die "$name has changes that were not pulled; kept it"
      git worktree remove --force "$COPIES/$name"  # forced because pulled changes are never committed there
      git update-ref -d "refs/worktree/k-work/copy/$name"
      echo "removed $name"
    done
    ;;

  copies)
    for ref in $(git for-each-ref --format='%(refname)' "$REFS/copy"); do
      name=${ref##*/}
      if [ -z "$(git diff --name-only "$ref" "$(snap "$COPIES/$name")")" ]; then echo "$name  pulled"; else echo "$name  not pulled"; fi
    done
    ;;

  review)
    [ $# -le 1 ] || die "usage: review [<n|all>]"
    if [ $# -eq 0 ]; then
      [ -s "$STATE/tasks" ] || die "no /k-work run here; use review all"
      : > "$TMP/owned"
      while IFS=$'\t' read -r n name who text; do
        echo "Task $n: $name ($who): $text"
        if [ -z "$(parts "$n")" ]; then echo "  nothing recorded yet"; continue; fi
        show_changes "task:$n" --name-status | sort -uk2 | sed 's/^/  /'
        show_changes "task:$n" --name-only >> "$TMP/owned"
      done < "$STATE/tasks"
      show_changes all --name-only | sort -u | comm -23 - <(sort -u "$TMP/owned") > "$TMP/loose"
      [ ! -s "$TMP/loose" ] || { echo "Not part of any task:"; sed 's/^/  /' "$TMP/loose"; }
      exit 0
    fi
    if [ "$1" = all ]; then show_changes all --name-status; else number "$1"; need_master; [ ! -f "$STATE/tasks" ] || awk -F'\t' -v n="$1" '$1 == n { print "Task " n ": " $2 " (" $3 "): " $4 }' "$STATE/tasks"; show_changes "task:$1" --name-status | sort -uk2; fi
    ;;

  plan)
    [ $# -eq 1 ] || die "usage: plan <n|all> < list"
    if [ "$1" = all ]; then what=all; else number "$1"; need_master; what=task:$1; fi
    grep -v '^[[:space:]]*$' > "$TMP/plan" || die "the list is empty"
    ! grep -qvE $'^[^\t]+\t[^\t]+$' "$TMP/plan" || die 'each line must be "section<TAB>file"'
    cut -f2 "$TMP/plan" | sort > "$TMP/planned"
    show_changes "$what" --name-only | sort -u > "$TMP/actual"
    if ! diff "$TMP/planned" "$TMP/actual" > "$TMP/wrong"; then
      sed -n 's/^< /not changed, or listed twice: /p; s/^> /missing from the list: /p' "$TMP/wrong"; die "the list must have every changed file once; nothing was saved"
    fi
    grep -v $'^Not committed\t' "$TMP/plan" > "$TMP/keep" || true
    cut -f2 "$TMP/keep" | test_files > "$TMP/tests"
    [ ! -s "$TMP/tests" ] || { cat "$TMP/tests"; die 'the test files above must be in the section "Not committed"; nothing was saved'; }
    sed -n $'s/^Not committed\t//p' "$TMP/plan" > "$STATE/left-out"
    mv "$TMP/keep" "$STATE/plan"; echo "$1" > "$STATE/scope"; rm -f "$STATE/position" "$STATE/pages"
    section_names | cat -n
    [ -s "$STATE/plan" ] || echo "nothing in this review gets committed"
    left_out
    staged=$(git diff --cached --name-only --no-renames); [ -z "$staged" ] || printf 'note: already staged before this review:\n%s\n' "$staged"
    ;;

  next)
    [ -s "$STATE/plan" ] || die "no review yet; run /k-review first"
    scope=$(cat "$STATE/scope"); [ "$scope" = all ] || need_master
    if [ -s "$STATE/position" ] && [ -n "$(staged_section)" ]; then
      die "section $(cat "$STATE/position") ($(section_names | sed -n "$(cat "$STATE/position")p")) is staged but not committed; commit it first"
    fi
    at=$(( $(cat "$STATE/position" 2>/dev/null || echo 0) + 1 )); total=$(section_names | wc -l | tr -d ' ')
    [ "$at" -le "$total" ] || { echo "All $total sections are done."; left_out; exit 0; }
    files=(); while IFS= read -r file; do files+=("$file"); done < <(section_files "$at")
    if [ "$scope" = all ] || [ "${1:-}" = --whole ]; then
      git update-index --add --remove -- "${files[@]}"
    else
      # Stage only this task's part of each file. Try it on a throwaway index first.
      index=$(git rev-parse --path-format=absolute --git-path index); cp -p "$index" "$TMP/try"; bad=()
      for file in "${files[@]}"; do
        stage_parts "$scope" "$file" || bad+=("$file")
      done
      if [ ${#bad[@]} -gt 0 ]; then
        printf '%s\n' "${bad[@]}"; die "the files above also have other unstaged changes this task builds on; nothing was staged. Stage those first, or use --whole to stage these files in full"
      fi
      git diff --cached --name-only >/dev/null; GIT_INDEX_FILE="$TMP/try" git ls-files -s -z -- "${files[@]}" > "$TMP/entries"
      { for file in "${files[@]}"; do printf '0 %s\t%s\0' 0000000000000000000000000000000000000000 "$file"; done; cat "$TMP/entries"; } | git update-index -z --index-info
    fi
    echo "$at" > "$STATE/position"
    echo "Section $at of $total: $(section_names | sed -n "${at}p")"
    show_changes section --name-status | sort -uk2
    [ -n "$(staged_section)" ] || echo "note: nothing new to stage; this section is already committed"
    picture=$(awk -F'\t' -v s="$(section_names | sed -n "${at}p")" '$1 == s { print $2 }' "$STATE/pages" 2>/dev/null) || true
    [ -z "$picture" ] || { echo "Picture: $picture"; [ -n "${K_NO_OPEN:-}" ] || open "$picture" || true; }
    [ "$at" -lt "$total" ] && echo "Next: $(section_names | sed -n "$((at + 1))p")" || echo "This is the last section."
    ;;

  tests) test_files ;;

  commit)
    [ -s "$STATE/plan" ] && [ -s "$STATE/position" ] || die "no section is staged yet"
    [ "$(cat "$STATE/scope")" = all ] || need_master
    [ -n "$(staged_section)" ] || die "nothing from this section is staged"
    other=$(staged_other)
    [ -z "$other" ] || { echo "$other"; die "the files above are staged too but are not part of this section; nothing was committed"; }
    branch=$(git branch --show-current)
    case "$branch" in "" | main | master | develop | [Rr][Ee][Ll][Ee][Aa][Ss][Ee]*) die "on ${branch:-no branch}; make a branch for this work first (git switch -c <name>)" ;; esac
    cat > "$TMP/message"; grep -q '[^[:space:]]' "$TMP/message" || die "the message is empty"
    git commit -q -F "$TMP/message" >&2
    git log -1 --format='committed %h on '"$branch"': %s'
    ;;
  *) sed -n '2,24s/^# \{0,1\}//p' "$0" >&2; exit 1 ;;
esac
