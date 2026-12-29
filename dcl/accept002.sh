#!/bin/sh
set -eu
cd "$(dirname "$0")"
exec python3 -B accept002.py
