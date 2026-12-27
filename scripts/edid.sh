#!/usr/bin/env bash
# Copyright (C) MMVIII - MMXXVI Execute Software.  All rights reserved.
# SPDX-License-Identifier: MIT
set -euo pipefail
umask 077
export LC_ALL=C
if [[ $# != 1 || ( $1 != smoke && $1 != probe ) ]]; then
    echo 'Usage: scripts/edid.sh smoke|probe' >&2
    exit 2
fi
root=$(cd "$(dirname "$0")/.." && pwd)
sdk=${NIL_SDK:-"$root/.execute/djinn-runtime/nil-sdk/bin"}
if [[ ! -x $sdk/nilcompiler || ! -x $sdk/nilinterpreter || ! -d $sdk/nilstd ]]; then
    echo 'Set NIL_SDK to the directory containing nilcompiler, nilinterpreter and nilstd/.' >&2
    exit 1
fi
work=$(mktemp -d "${TMPDIR:-/tmp}/vesper-edid.XXXXXXXX")
trap 'rm -r -- "$work"' EXIT
"$sdk/nilcompiler" --quiet --no-bundle -I "$sdk/nilstd" -o "$work/edid.nil" \
    "$root/code/main.ny" "$root/code/vesper/edid.ny"
vm=("$sdk/nilinterpreter" --no-ai --strict-bounds --memory-mode=safe "$work/edid.nil" --)
if [[ $1 == smoke ]]; then
    "${vm[@]}" smoke
    python3 -B "$root/scripts/edid_smoke.py" "${vm[@]}"
else
    words=$(python3 -B "$root/scripts/edid.py")
    read -r -a values <<< "$words"
    "${vm[@]}" probe "${values[@]}"
fi
