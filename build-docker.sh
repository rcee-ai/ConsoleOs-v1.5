#!/usr/bin/env bash
# Build the ISO from any OS that has Docker (Ubuntu, Fedora, macOS, Windows with WSL2).
# Usage: ./build-docker.sh [--steam] [--emulators] [--legacy-bios]
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
docker run --rm --privileged \
    -e HOST_UID="$(id -u)" -e HOST_GID="$(id -g)" \
    -v "$PWD":/work -w /work archlinux:latest \
    bash -c '
        set -e
        pacman-key --init && pacman-key --populate archlinux
        pacman -Syu --noconfirm --needed archiso
        status=0
        ./build.sh "$@" || status=$?
        chown -R "$HOST_UID:$HOST_GID" /work/build /work/out 2>/dev/null || true
        exit $status
    ' bash "$@"
