#!/usr/bin/env bash
# One-time setup for building Easy Skyblock Island on macOS or Linux:
# installs JDK 17 (Eclipse Temurin) and Git if they're missing.
# Forge 1.20.1 builds with Gradle 8.8, which runs on Java 17-22 (not 23+).
# Windows: use install.bat instead.
set -u

have_java17() {
  for c in "${JAVA_HOME:-}/bin/java" /Library/Java/JavaVirtualMachines/temurin-17.jdk/Contents/Home/bin/java \
           /usr/lib/jvm/temurin-17-jdk-*/bin/java /usr/lib/jvm/java-17-openjdk*/bin/java /usr/lib/jvm/*/bin/java \
           "$(command -v java 2>/dev/null)"; do
    if [ -x "$c" ]; then
      v="$("$c" -version 2>&1 | grep -m1 'version "' | sed -E 's/.*version "([0-9]+).*/\1/')"
      if [ "$v" -ge 17 ] 2>/dev/null && [ "$v" -le 22 ]; then echo "JDK $v found: $c"; return 0; fi
    fi
  done
  return 1
}

case "$(uname -s)" in
  Darwin)
    if ! command -v brew >/dev/null; then
      echo "Homebrew is needed first. Install it from https://brew.sh, then run this script again."; exit 1
    fi
    have_java17 || brew install --cask temurin@17
    command -v git >/dev/null || brew install git
    ;;
  Linux)
    if ! have_java17; then
      if command -v apt-get >/dev/null; then
        # Adoptium's apt repository (https://adoptium.net/installation/linux/)
        sudo apt-get update && sudo apt-get install -y wget apt-transport-https gpg
        sudo mkdir -p /etc/apt/keyrings
        wget -qO - https://packages.adoptium.net/artifactory/api/gpg/key/public | gpg --dearmor | sudo tee /etc/apt/keyrings/adoptium.gpg >/dev/null
        echo "deb [signed-by=/etc/apt/keyrings/adoptium.gpg] https://packages.adoptium.net/artifactory/deb $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}") main" \
          | sudo tee /etc/apt/sources.list.d/adoptium.list >/dev/null
        sudo apt-get update && sudo apt-get install -y temurin-17-jdk
      elif command -v dnf >/dev/null; then
        sudo dnf install -y java-17-openjdk-devel
      elif command -v pacman >/dev/null; then
        sudo pacman -S --needed jdk17-openjdk
      else
        echo "Install JDK 17 yourself from https://adoptium.net, then run this again."; exit 1
      fi
    fi
    if ! command -v git >/dev/null; then
      if command -v apt-get >/dev/null; then sudo apt-get install -y git
      elif command -v dnf >/dev/null; then sudo dnf install -y git
      elif command -v pacman >/dev/null; then sudo pacman -S --needed git; fi
    fi
    ;;
  *) echo "Unknown system. On Windows run install.bat."; exit 1 ;;
esac

echo
if have_java17 && command -v git >/dev/null; then
  echo "All set. Build the mod with:  ./compile.sh"
else
  echo "Something is still missing (see above). Open a NEW terminal and run this script again."
  exit 1
fi
