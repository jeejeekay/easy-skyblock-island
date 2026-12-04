#!/usr/bin/env bash
# Builds the Easy Skyblock Island jar(s) into dist/.
#
#   ./compile.sh                     the folder you're in (main = Forge 1.20.1), or every mc/* branch once there are some
#   ./compile.sh 1.21.1              only these mc/* branches
#   ./compile.sh --here              only the folder you're in, including changes you haven't committed
#   ./compile.sh --mods <folder>     also install the jar into that mods folder (replaces the old one)
#
# mc/* branches are each built in their own folder under .build/ (a "git worktree"), so your current
# branch and uncommitted work are never touched. Needs JDK 17 (run ./install.sh): ForgeGradle 6 /
# Gradle 8.8 can't run on Java 23 or newer. Windows: use compile.bat instead.
set -u
cd "$(dirname "$0")"
ROOT="$(pwd)"

HERE=0; MODS=""; VERSIONS=()
while [ $# -gt 0 ]; do
  case "$1" in
    --here) HERE=1 ;;
    --mods) shift; MODS="${1:-}" ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    mc/*) VERSIONS+=("${1#mc/}") ;;
    *) VERSIONS+=("$1") ;;
  esac
  shift
done
if [ -n "$MODS" ] && [ ! -d "$MODS" ]; then echo "Mods folder not found: $MODS"; exit 1; fi

# ---- Java 17-22 ----
java_major() { "$1" -version 2>&1 | grep -m1 'version "' | sed -E 's/.*version "([0-9]+).*/\1/'; }
JAVA=""
for c in "${JAVA_HOME:-}/bin/java" \
         /Library/Java/JavaVirtualMachines/temurin-17.jdk/Contents/Home/bin/java \
         /usr/lib/jvm/temurin-17-jdk-*/bin/java /usr/lib/jvm/java-17-openjdk*/bin/java \
         /usr/lib/jvm/*/bin/java "$(command -v java 2>/dev/null)"; do
  if [ -x "$c" ]; then
    m="$(java_major "$c")"
    if [ "$m" -ge 17 ] 2>/dev/null && [ "$m" -le 22 ]; then JAVA="$c"; break; fi
  fi
done
if [ -z "$JAVA" ]; then
  echo "No JDK 17 found. Run ./install.sh first (or set JAVA_HOME to a JDK 17)."; exit 1
fi
export JAVA_HOME="$(cd "$(dirname "$JAVA")/.." && pwd)"
echo "Using Java: $JAVA_HOME"

prop() { grep -E "^$2=" "$1" | head -1 | cut -d= -f2- | tr -d '\r'; }

mkdir -p dist/logs
RESULTS=()

# build_one <folder> <label>
build_one() {
  local dir="$1" label="$2" id mc mv loader jar log out note
  id="$(prop "$dir/gradle.properties" mod_id)"
  mc="$(prop "$dir/gradle.properties" minecraft_version)"
  mv="$(prop "$dir/gradle.properties" mod_version)"
  if [ -n "$(prop "$dir/gradle.properties" neo_version)" ]; then loader=neoforge
  elif [ -n "$(prop "$dir/gradle.properties" forge_version)" ]; then loader=forge
  else loader=fabric; fi
  log="$ROOT/dist/logs/$label.log"
  out="$id-$loader-$mc-$mv.jar"
  echo; echo "=== $label  $loader  (Minecraft $mc, mod $mv)   log: dist/logs/$label.log"
  rm -f "$ROOT/dist/$out"   # never leave an old jar that looks current
  chmod +x "$dir/gradlew" 2>/dev/null
  if ! (cd "$dir" && ./gradlew build --console=plain) >"$log" 2>&1; then
    grep -E "error:|What went wrong|^> [^T]|FAILED" "$log" | head -15
    RESULTS+=("FAILED  $label   (see dist/logs/$label.log)"); return
  fi
  jar="$(ls -t "$dir/build/libs/"*.jar 2>/dev/null | grep -v -e '-sources' -e '-dev' -e '-slim' -e '-javadoc' | head -1)"
  if [ -z "$jar" ]; then RESULTS+=("FAILED  $label   (built, but no jar in build/libs)"); return; fi
  cp "$jar" "$ROOT/dist/$out"
  note="dist/$out"
  if [ -n "$MODS" ]; then
    rm -f "$MODS/$id-"*.jar
    cp "$jar" "$MODS/$out" && note="$note  + installed into $MODS"
  fi
  RESULTS+=("OK      $label   $note")
}

BRANCHES=()
if [ -d .git ]; then
  while read -r v; do [ -n "$v" ] && BRANCHES+=("$v"); done < <(
    git for-each-ref --format='%(refname:short)' refs/heads/mc/ refs/remotes/origin/mc/ \
      | sed -e 's#^origin/##' -e 's#^mc/##' | sort -u -V)
fi

if [ "$HERE" = 1 ] || { [ ${#BRANCHES[@]} -eq 0 ] && [ ${#VERSIONS[@]} -eq 0 ]; }; then
  b="$(git branch --show-current 2>/dev/null | tr '/' '-')"
  build_one "$ROOT" "here-${b:-folder}"
else
  git fetch --quiet origin 2>/dev/null || echo "(couldn't reach GitHub, using the branches already on this computer)"
  [ ${#VERSIONS[@]} -eq 0 ] && VERSIONS=("${BRANCHES[@]}")
  [ -n "$(git status --porcelain 2>/dev/null)" ] && \
    echo "Note: you have uncommitted changes. They are NOT in these builds (only committed code is). Use --here to build them."
  mkdir -p .build
  for v in "${VERSIONS[@]}"; do
    # your local branch if you have one (it may have commits you haven't pushed), otherwise GitHub's
    if git rev-parse -q --verify "refs/heads/mc/$v" >/dev/null; then ref="mc/$v"
    elif git rev-parse -q --verify "refs/remotes/origin/mc/$v" >/dev/null; then ref="origin/mc/$v"
    else RESULTS+=("FAILED  $v   (no branch mc/$v)"); continue; fi
    wt="$ROOT/.build/mc-$v"
    if [ -e "$wt/.git" ]; then git -C "$wt" checkout -q --force --detach "$ref"
    else rm -rf "$wt"; git worktree prune; git worktree add -q --force --detach "$wt" "$ref"; fi
    build_one "$wt" "$v"
  done
fi

echo; echo "================ Summary ================"
printf '%s\n' "${RESULTS[@]}"
echo "Jars are in: $ROOT/dist"
printf '%s\n' "${RESULTS[@]}" | grep -q '^FAILED' && exit 1 || exit 0
