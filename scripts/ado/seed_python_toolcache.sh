#!/usr/bin/env bash
set -euo pipefail

# Workaround for UsePythonVersion/setup.sh failing with missing libpython on some self-hosted Ubuntu images.
# Seeds the Azure Pipelines toolcache using actions/python-versions and exports the runtime linker path.

tools_dir="${1:-${AGENT_TOOLSDIRECTORY:-}}"
py_ver="${2:-3.11.14}"
py_tag="${3:-3.11.14-18393181605}"

if [ -z "$tools_dir" ]; then
  echo "ERROR: agent tools directory not provided. Pass $(Agent.ToolsDirectory) as arg 1." >&2
  exit 1
fi

for cmd in curl tar find dirname mktemp; do
  command -v "$cmd" >/dev/null 2>&1 || { echo "ERROR: missing $cmd in PATH" >&2; exit 1; }
done

os_id=""
if [ -f /etc/os-release ]; then
  os_id="$(. /etc/os-release && echo "${VERSION_ID:-}" || true)"
fi
case "$os_id" in
  20.04|22.04|24.04) platform="linux-${os_id}-x64" ;;
  *) platform="linux-24.04-x64" ;;
esac

py_mm="${py_ver%.*}"
libpy="libpython${py_mm}.so.1.0"

tc_base="${tools_dir}/Python/${py_ver}"
tc_root="${tc_base}/x64"
tc_lib="${tc_root}/lib"
tc_complete="${tc_base}/x64.complete"

job_ld="${LD_LIBRARY_PATH:-}"

if [ ! -f "$tc_complete" ]; then
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT

  url="https://github.com/actions/python-versions/releases/download/${py_tag}/python-${py_ver}-${platform}.tar.gz"
  curl -fsSL "$url" -o "$tmp/python.tgz"
  tar xzf "$tmp/python.tgz" -C "$tmp"

  root="$tmp"
  [ -f "$tmp/python/setup.sh" ] && root="$tmp/python"

  export AGENT_TOOLSDIRECTORY="$tools_dir"
  export RUNNER_TOOL_CACHE="$tools_dir"

  libpython_src="$(find "$root" -type f -name "$libpy" -print -quit)"
  [ -n "$libpython_src" ] || { echo "ERROR: $libpy not found under $root" >&2; exit 1; }
  export LD_LIBRARY_PATH="$(dirname "$libpython_src")${job_ld:+:$job_ld}"

  (cd "$root" && /usr/bin/bash ./setup.sh)

  mkdir -p "$tc_lib"
  cp -f "$libpython_src" "$tc_lib/"
fi

if [ ! -f "$tc_lib/$libpy" ]; then
  echo "ERROR: missing $tc_lib/$libpy after seed" >&2
  ls -la "$tc_root" || true
  ls -la "$tc_lib" || true
  exit 1
fi

# Make the seeded python runnable in later tasks.
echo "##vso[task.setvariable variable=LD_LIBRARY_PATH]$tc_lib${job_ld:+:$job_ld}"
echo "##vso[task.prependpath]${tc_root}/bin"
