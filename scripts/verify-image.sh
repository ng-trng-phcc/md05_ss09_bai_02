#!/usr/bin/env bash
set -euo pipefail

IMAGE="rikkei-ss09-bai02-user-service:1.0.0"
JAR_PATH="build/libs/user-service.jar"
CONTAINER="rikkei-ss09-bai02-verify-$$"
TMP_JAR="$(mktemp /tmp/rikkei-ss09-bai02-app.XXXXXX.jar)"
cleanup() {
  docker rm -f "$CONTAINER" >/dev/null 2>&1 || true
  rm -f "$TMP_JAR"
}
trap cleanup EXIT

docker image inspect "$IMAGE" >/dev/null
docker image inspect "$IMAGE" --format 'WorkingDir={{.Config.WorkingDir}} Entrypoint={{json .Config.Entrypoint}} ExposedPorts={{json .Config.ExposedPorts}}'
docker run --rm --entrypoint java "$IMAGE" -version
docker run --rm --entrypoint sh "$IMAGE" -c 'test -s /app/app.jar && ls -lh /app/app.jar && test ! -e /app/gradlew && test ! -e /app/src'
docker create --name "$CONTAINER" --entrypoint sh "$IMAGE" -c true >/dev/null
docker cp "$CONTAINER:/app/app.jar" "$TMP_JAR"
host_hash="$(sha256sum "$JAR_PATH" | awk '{print $1}')"
image_hash="$(sha256sum "$TMP_JAR" | awk '{print $1}')"
echo "Host JAR SHA-256:  $host_hash"
echo "Image JAR SHA-256: $image_hash"
test "$host_hash" = "$image_hash"
echo "JAR integrity: MATCH"
