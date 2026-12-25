#!/usr/bin/env bash
set -euo pipefail

IMAGE="rikkei-ss09-bai02-user-service:1.0.0"
JAR_PATH="build/libs/user-service.jar"

test -s "$JAR_PATH" || { echo "ERROR: $JAR_PATH is missing or empty" >&2; exit 1; }
docker build -t "$IMAGE" .
echo "Built image: $IMAGE"
