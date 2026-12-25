# Báo cáo containerization — Session 09 / Exercise 02

## Overall result

**Packaging result: PASS.** The sanitized Java 17 Spring Boot `user-service` source produced an executable Spring Boot JAR with Gradle `bootJar`; that exact JAR was copied into a single-stage Java 17 JRE image and verified by SHA-256.

The full `./gradlew --no-daemon clean build` command was also attempted. It compiled and produced the Boot archive but failed in the existing `contextLoads()` test because the test requires PostgreSQL authentication that was not available. No tests were disabled and no database service was started. The justified packaging command `./gradlew --no-daemon clean bootJar` completed successfully.

## Source project

- **Selected service:** QuickBite `user-service`
- **Original repository:** https://github.com/ng-trng-phcc/md05_ss05_bai_04
- **Original source commit:** `5734a76ee28cc9a4fd164294fc3ac2b0080b2b9`
- **Sanitized source snapshot:** reused from the verified SS09 Exercise 01 hardening snapshot at local revision `a4e2fe0d1aab76bc3faa1ee410da0daa7252ed97` (repository-local final state)
- **Substitution status:** the authentic payment-service source was unavailable; this submission explicitly uses the existing `user-service` as a disclosed source substitution. It does not implement or claim payment-processing functionality, and no instructor approval is claimed.
- **Application identity:** preserved as `user-service`; Java packages remain `com.quickbite.user_service`.
- **Java toolchain:** Java 17
- **Spring Boot:** 4.1.0
- **Gradle Wrapper:** 9.5.1

### Security hardening carried into this copy

- Removed database username/password fallback values from `src/main/resources/application.yml`; `DB_USERNAME` and `DB_PASSWORD` are now required environment variables.
- Removed the JWT signing-key fallback; `JWT_SECRET_KEY` is now required from the environment.
- Replaced the hardcoded seeder password in `DataSeeder.java` with required `QUICKBITE_BOOTSTRAP_PASSWORD`.
- Added a sanitized `.env.example` containing placeholders only.
- Verified the copied source and built JAR contain none of the removed literal secret values.

The upstream repository was not modified.

## Dockerfile implementation

### Original incomplete template preserved

The original template is preserved at `docs/legacy/Dockerfile`.

### Original payment-service template solution

The exact assignment-reference completion is preserved at `docs/Dockerfile.assignment-reference`:

```dockerfile
FROM eclipse-temurin:17-jre-alpine

WORKDIR /app

COPY build/libs/payment-service-1.0.0.jar app.jar

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "app.jar"]
```

### Actual executable Dockerfile

```dockerfile
FROM eclipse-temurin:17-jre-alpine

WORKDIR /app

COPY build/libs/user-service.jar app.jar

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "app.jar"]
```

### Instruction explanations

1. **FROM** selects the official Eclipse Temurin Java 17 JRE Alpine base image. It supplies the runtime without a compiler toolchain.
2. **WORKDIR** sets `/app` as the working directory for later instructions and for the container process.
3. **COPY** copies the already-built executable JAR from the build context into `/app/app.jar`. The source path must exist before `docker build` starts.
4. **EXPOSE** declares `8080/tcp` as image metadata. It does not publish a host port, open a firewall, or change Spring Boot's configured listening port.
5. **ENTRYPOINT** uses JSON-array exec form to launch `java -jar app.jar` directly. This is appropriate for a fixed application startup command and supports normal signal delivery to the Java process.

`CMD` differs because it supplies default command/arguments that can be overridden by `docker run`; a common pattern is a fixed `ENTRYPOINT` plus overridable default arguments in `CMD`.

## Gradle build

- **Java used:** Eclipse Temurin 17.0.21.1+2
- **Wrapper version:** Gradle 9.5.1
- **Full build attempted:** `./gradlew --no-daemon clean build`
- **Full build status:** failed in `UserServiceApplicationTests.contextLoads()` due to PostgreSQL authentication; not reported as a successful test suite.
- **Packaging command:** `./gradlew --no-daemon clean bootJar`
- **Packaging status:** `BUILD SUCCESSFUL`
- **Executable JAR:** `build/libs/user-service.jar`
- **JAR size:** 66,720,311 bytes (about 64 MiB)
- **JAR SHA-256:** `51f2ca1c75d1b414145bfb5e5abc0e77d06e01f923164133c78453b641f22d58`

Archive inspection confirmed `META-INF/MANIFEST.MF`, `BOOT-INF/classes/`, `BOOT-INF/lib/`, `JarLauncher`, and `Start-Class: com.quickbite.user_service.UserServiceApplication`.

## Docker image

- **Docker host:** isolated authorized VM `rikkei-ci-runner`
- **Docker Engine:** 29.10.2
- **Build command:** `docker build --progress=plain -t rikkei-ss09-bai02-user-service:1.0.0 .`
- **Image tag:** `rikkei-ss09-bai02-user-service:1.0.0`
- **Image ID:** `sha256:66a62de54d298dc289afc9940df20f9d329ebff02bf86d22da9c4620c23230cb`
- **Image size:** 392,009,273 bytes (reported as 392 MB by `docker image ls`)
- **Base image:** `eclipse-temurin:17-jre-alpine`
- **Resolved base digest:** `sha256:2b4113ae80e31f103b284dd3bc3e008add670cf8555417b5b289fa1128f2f0a3`
- **Architecture:** `linux/amd64`

The `.dockerignore` excludes the repository by default and whitelists only `Dockerfile`, `build/`, `build/libs/`, and `build/libs/user-service.jar`. The image build transferred only the required packaging context and did not compile source code inside Docker.

## Image configuration verification

Actual image metadata reported:

- `WorkingDir=/app`
- `Entrypoint=["java","-jar","app.jar"]`
- `ExposedPorts={"8080/tcp":{}}`

Runtime checks passed:

- Java runtime: Temurin/OpenJDK `17.0.21.1`
- `/app/app.jar` exists and is non-empty (`64M`)
- `/app/gradlew` is absent
- `/app/src` is absent
- `javac` is absent from the base runtime image
- Temporary container had empty `HostConfig.PortBindings` and `NetworkSettings.Ports`; no host port was published

## JAR integrity

```text
Host JAR SHA-256:  51f2ca1c75d1b414145bfb5e5abc0e77d06e01f923164133c78453b641f22d58
Image JAR SHA-256: 51f2ca1c75d1b414145bfb5e5abc0e77d06e01f923164133c78453b641f22d58
JAR integrity: MATCH
```

## Evidence files

All six screenshots are readable 2560x1440 PNG files captured from the dedicated Hyprland evidence workspace after the corresponding command output was displayed:

| File | SHA-256 |
|---|---|
| `01_completed_dockerfile.png` | `d70fd2eee3725d873355eb3bedebcb32e79e5372889f52ba7eaefc9f9dd4e9e6` |
| `02_gradle_jar_build_success.png` | `578437c8b256df1e8665d1478a3e193d6a432a48527094f791949c0fa01be645` |
| `03_docker_build_success.png` | `5a378bc236a6e0a318da9e5c562f2334b49bf20fe632d542663a32f4c7d14ce7` |
| `04_docker_image_inspection.png` | `6d64f41394810eb6da2e3ac4a80067910587f6d3ebeb6775b3695ea27486a73d` |
| `05_runtime_image_verification.png` | `81517a9eb9c3e18208e45f775fb275f2ac6ef44bb78aad36827616a85ba92760` |
| `06_jar_integrity_verified.png` | `2c9c33e38abc6f2a6f14ed17da4cfab018f10aa3880118d814e85d862c728acb` |

## Application runtime limitation

The mandatory assignment levels (image creation, Java 17 execution, JAR presence, metadata, and JAR integrity) passed. Full application startup was not claimed because the service requires PostgreSQL plus runtime values for `DB_USERNAME`, `DB_PASSWORD`, `JWT_SECRET_KEY`, and `QUICKBITE_BOOTSTRAP_PASSWORD`. No insecure defaults were restored and no unrelated database or microservice was started.

The source configuration keeps its sanitized default `SERVER_PORT: 8081`, while the exercise requires image metadata `EXPOSE 8080`. `EXPOSE` does not change the Spring Boot port. A complete runtime test on port 8080 would require an explicit safe environment override and an available PostgreSQL dependency.

## Evidence and reproduction

Evidence files are under `homework/session_09/exercise_02/`. Reproduction scripts are under `scripts/` and the chronological command record is `homework/session_09/exercise_02/linux_commands.txt`.
