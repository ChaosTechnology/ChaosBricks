#!/bin/bash

# Build and run ChaosBricks and restore/build all required dependencies.

set -euo pipefail

SolutionDir="$(realpath "$(dirname "${BASH_SOURCE[0]}")")/"
cd "$SolutionDir"

has_runtime() {
  local want="$1"

  # dotnet muxer on PATH: standard installations, interactive shells, etc
  if command -v dotnet >/dev/null 2>&1; then
    dotnet --list-runtimes 2>/dev/null | awk -v p="$want." '$1 == "Microsoft.NETCore.App" && index($2, p) == 1 {f=1} END {exit !f}'
    return
  fi

  # minimal environments or custom installs where the muxer isn't on PATH, try DOTNET_ROOT instead
  if [ -n "${DOTNET_ROOT:-}" ]; then
    compgen -G "$DOTNET_ROOT/shared/Microsoft.NETCore.App/$want.*" >/dev/null
    return
  fi

  # neither discoverable nor pointed at: treat as unavailable
  return 1
}

if   has_runtime 10; then tf="net10.0"
elif has_runtime 8;  then tf="net8.0"
else
  echo "No supported .NET runtime (8 or 10) found." >&2
  exit 1
fi

case "$(uname -s | tr '[:upper:]' '[:lower:]')" in
  mingw*|msys*|cygwin*|windows*) tf="$tf-windows" ;;
esac

bash ./build.sh
SolutionDir="$SolutionDir" bash -c 'dotnet run "./ChaosBricks.sln" --project "./ChaosBricks/" --framework "'"$tf"'" --configuration Release'
