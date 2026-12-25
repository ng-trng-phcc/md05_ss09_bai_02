#!/usr/bin/env bash
set -euo pipefail

JAR_PATH="build/libs/user-service.jar"

java_version="$(java -version 2>&1 | head -n 1)"
if [[ "$java_version" != *'"17.'* ]]; then
  echo "ERROR: Java 17 is required. Detected: $java_version" >&2
  exit 1
fi

chmod +x ./gradlew
./gradlew --no-daemon clean bootJar

test -s "$JAR_PATH"
echo "Executable JAR: $JAR_PATH"
sha256sum "$JAR_PATH"
