#!/usr/bin/env bash
set -euo pipefail

# Sets up Python on self-hosted ADO agents.
#
# Phase 1 (always): Seed the Azure Pipelines toolcache so `python` is available.
# Phase 2 (optional): Create a venv, install project dependencies, and prepend to PATH.
#
# Usage:
#   setup_python.sh <tools_directory>                                       # toolcache only (default 3.12)
#   setup_python.sh <tools_directory> <project_directory>                   # toolcache + venv
#   setup_python.sh <tools_directory> <project_directory> <python_version>  # pick 3.11 or 3.12

tools_dir="${1:-${AGENT_TOOLSDIRECTORY:-}}"
project_dir="${2:-}"

# ── Phase 1: Seed toolcache ───────────────────────────────────────────
requested_version="${3:-3.12}"
case "$requested_version" in
  3.11)
    py_ver="3.11.15"
    py_tag="3.11.15-22631496413"
    ;;
  3.12)
    py_ver="3.12.13"
    py_tag="3.12.13-22652080177"
    ;;
  *)
    echo "ERROR: unsupported pythonVersion '$requested_version'. Allowed: 3.11, 3.12" >&2
    exit 1
    ;;
esac

if [ "${LOOKUP_ONLY:-}" = "1" ]; then
  echo "py_ver=$py_ver py_tag=$py_tag"
  exit 0
fi

if [ -z "$tools_dir" ]; then
  echo "ERROR: agent tools directory not provided. Pass \$(Agent.ToolsDirectory) as arg 1." >&2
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
  *) platform="linux-22.04-x64" ;;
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
  # https://github.com/actions/python-versions/releases/download/3.12.13-22652080177/python-3.12.13-linux-22.04-x64.tar.gz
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

export LD_LIBRARY_PATH="$tc_lib${job_ld:+:$job_ld}"
echo "##vso[task.setvariable variable=LD_LIBRARY_PATH]$LD_LIBRARY_PATH"
echo "##vso[task.prependpath]${tc_root}/bin"
export PATH="${tc_root}/bin:$PATH"
echo "Python toolcache ready: ${tc_root}/bin/python"

# ── Phase 2: Create venv ──────────────────────────────────────────────
if [ -z "$project_dir" ]; then
  exit 0
fi

if [ ! -d "$project_dir" ]; then
  echo "ERROR: project directory does not exist: $project_dir" >&2
  exit 1
fi

echo "Setting up venv in ${project_dir}"
cd "$project_dir"
python -V
rm -rf .venv
python -m venv .venv
.venv/bin/python -m pip install --upgrade pip
.venv/bin/python -m pip install -e .
echo "##vso[task.prependpath]$(pwd)/.venv/bin"
echo "Python venv ready: $(pwd)/.venv"
