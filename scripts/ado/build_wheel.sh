#!/usr/bin/env bash
set -euo pipefail

# Build a Python wheel using uv and set ADO output variables for downstream stages.
# Usage: build_wheel.sh [source_dir]

SOURCE_DIR="${1:-.}"
cd "$SOURCE_DIR"

echo "Installing uv..."
pip install --quiet --disable-pip-version-check uv

echo "Building wheel..."
uv build --wheel

# Discover the built wheel
WHEEL_FILE=$(find dist -maxdepth 1 -name '*.whl' -print -quit 2>/dev/null)
if [[ -z "$WHEEL_FILE" ]]; then
  echo "##[error]No wheel file found in dist/"
  exit 1
fi

WHEEL_BASENAME=$(basename "$WHEEL_FILE")

# Extract version from standard wheel filename: {name}-{version}-{python}-{abi}-{platform}.whl
VERSION=$(echo "$WHEEL_BASENAME" | sed -E 's/^[^-]+-([0-9]+\.[0-9]+\.[0-9]+[^-]*)-.*$/\1/')

echo "Built: $WHEEL_BASENAME (version $VERSION)"

# Set ADO output variables
echo "##vso[task.setvariable variable=wheelFile;isOutput=true]$WHEEL_BASENAME"
echo "##vso[task.setvariable variable=wheelVersion;isOutput=true]$VERSION"
