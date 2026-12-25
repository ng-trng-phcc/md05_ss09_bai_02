# Rikkei DevOps — Module 05 / Session 09 / Exercise 02

## 1. Mục tiêu

Hoàn thiện Dockerfile cơ bản cho một executable Spring Boot JAR đã được build **bên ngoài Docker**, sau đó đóng gói JAR vào Java 17 runtime image. Bài này không thêm business logic thanh toán giả.

## 2. Nguồn dự án và disclosure

- Service được chọn: **QuickBite `user-service`**.
- Repository nguồn: [ng-trng-phcc/md05_ss05_bai_04](https://github.com/ng-trng-phcc/md05_ss05_bai_04).
- Commit nguồn xác minh: `5734a76ee28cc9a4fd164294fc3ac2b0080b2b9a`.
- Snapshot dùng cho submission: bản `user-service` đã được harden trong SS09 Exercise 01 (local revision `a4e2fe0d1aab76bc3faa1ee410da0daa7252ed97`).
- QuickBite payment-service gốc không khả dụng trong discovery, nên `user-service` được dùng làm **source substitution được công khai**. Không claim instructor approval và không claim service này xử lý payment.
- Package và identity ứng dụng vẫn giữ nguyên `com.quickbite.user_service` / `user-service`.

### Hardening bảo mật

- `DB_USERNAME`, `DB_PASSWORD`, `JWT_SECRET_KEY` chỉ nhận từ environment, không còn fallback credential/signing key.
- Mật khẩu seed chuyển thành `QUICKBITE_BOOTSTRAP_PASSWORD` bắt buộc.
- Có `.env.example` chỉ chứa placeholder.
- Không commit `.env`, JAR build hoặc credential thật.

## 3. Dockerfile gốc chưa hoàn thiện

Được giữ nguyên tại [`docs/legacy/Dockerfile`](docs/legacy/Dockerfile).

## 4. Năm instruction bắt buộc

| Instruction | Vai trò |
|---|---|
| `FROM` | Chọn base image Java 17 JRE. |
| `WORKDIR` | Đặt working directory `/app`. |
| `COPY` | Chép executable JAR đã build vào image. |
| `EXPOSE` | Khai báo metadata `8080/tcp`; không publish host port. |
| `ENTRYPOINT` | Chạy cố định `java -jar app.jar` ở exec form. |

### Nghiệm đúng template payment-service

Được lưu tại [`docs/Dockerfile.assignment-reference`](docs/Dockerfile.assignment-reference):

```dockerfile
FROM eclipse-temurin:17-jre-alpine

WORKDIR /app

COPY build/libs/payment-service-1.0.0.jar app.jar

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "app.jar"]
```

### Dockerfile thực tế của source substitution

```dockerfile
FROM eclipse-temurin:17-jre-alpine

WORKDIR /app

COPY build/libs/user-service.jar app.jar

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "app.jar"]
```

## 5. Giải thích instruction

- **FROM:** tạo build stage từ official Eclipse Temurin Java 17 JRE Alpine. JRE đủ để chạy JAR, không cần compiler.
- **WORKDIR:** `/app` trở thành thư mục làm việc mặc định; destination tương đối `app.jar` thành `/app/app.jar`.
- **COPY:** source phải nằm trong Docker build context. JAR được Gradle build trước rồi mới chép vào image.
- **EXPOSE:** chỉ mô tả cổng ứng dụng dự kiến; không mở firewall, không publish host port và không thay đổi Spring Boot `server.port`.
- **ENTRYPOINT:** JSON exec form chạy Java trực tiếp, giúp signal delivery bình thường. `CMD` chủ yếu cung cấp default command/arguments và có thể bị override bởi `docker run`; `ENTRYPOINT` phù hợp hơn cho startup command cố định.

## 6. JRE và JDK

JDK có `javac` và công cụ compile; JRE chỉ có runtime. Vì Java compilation diễn ra ngoài Docker, image này dùng `eclipse-temurin:17-jre-alpine` để giữ runtime-only semantics.

## 7. Gradle build

```bash
chmod +x ./gradlew
./gradlew --no-daemon clean bootJar
```

- Java: Eclipse Temurin `17.0.21.1+2`.
- Gradle Wrapper: `9.5.1`.
- Spring Boot: `4.1.0`.
- Executable JAR: `build/libs/user-service.jar`.
- Size: 66,720,311 bytes (about 64 MiB).
- SHA-256: `51f2ca1c75d1b414145bfb5e5abc0e77d06e01f923164133c78453b641f22d58`.
- Manifest xác nhận `JarLauncher`, `Start-Class: com.quickbite.user_service.UserServiceApplication`, `BOOT-INF/classes/` và `BOOT-INF/lib/`.

Lệnh đầy đủ `./gradlew --no-daemon clean build` đã được thử nhưng test `contextLoads()` thất bại vì PostgreSQL authentication không có sẵn. Không tắt test và không báo cáo full test suite PASS; chỉ `bootJar` được dùng cho mục tiêu packaging.

## 8. Docker build context và build result

`.dockerignore` loại toàn bộ context rồi chỉ whitelist:

- `Dockerfile`
- `build/libs/user-service.jar`

Build thực tế trên isolated authorized VM `rikkei-ci-runner`:

```bash
docker build --progress=plain -t rikkei-ss09-bai02-user-service:1.0.0 .
```

- Base tag: `eclipse-temurin:17-jre-alpine`.
- Base digest: `sha256:2b4113ae80e31f103b284dd3bc3e008add670cf8555417b5b289fa1128f2f0a3`.
- Image tag: `rikkei-ss09-bai02-user-service:1.0.0`.
- Image ID: `sha256:66a62de54d298dc289afc9940df20f9d329ebff02bf86d22da9c4620c23230cb`.
- Image size: 392,009,273 bytes (392 MB theo `docker image ls`).

## 9. Image verification

Metadata đọc trực tiếp từ Docker:

- `WorkingDir=/app`
- `Entrypoint=["java","-jar","app.jar"]`
- `ExposedPorts={"8080/tcp":{}}`
- Architecture: `linux/amd64`

Runtime checks:

- Java thực tế: Temurin/OpenJDK `17.0.21.1`.
- `/app/app.jar` tồn tại, non-empty, khoảng `64M`.
- `/app/src` và `/app/gradlew` không có trong image.
- `javac` không có trong base runtime image.
- Temporary container có `HostConfig.PortBindings={}` và `NetworkSettings.Ports={}`; không publish host port.

## 10. JAR integrity

```text
Host JAR SHA-256:  51f2ca1c75d1b414145bfb5e5abc0e77d06e01f923164133c78453b641f22d58
Image JAR SHA-256: 51f2ca1c75d1b414145bfb5e5abc0e77d06e01f923164133c78453b641f22d58
JAR integrity: MATCH
```

## 11. Khác biệt với SS08 Exercise 02

- **SS08 Exercise 02:** compile/build application bên trong Docker builder stage, sau đó copy output sang final stage (multi-stage build).
- **SS09 Exercise 02:** build executable JAR trước bằng Gradle trên host, rồi dùng một runtime-only Dockerfile một stage để `COPY` JAR vào image.

## 12. Tái hiện

```bash
export JAVA_HOME=/path/to/java17
export PATH="$JAVA_HOME/bin:$PATH"
chmod +x ./gradlew scripts/*.sh
./scripts/build-jar.sh
./scripts/build-image.sh
./scripts/verify-image.sh
```

Các script không chứa credential. Full details nằm ở:

- [`docs/research-notes.md`](docs/research-notes.md)
- [`docs/containerization-report.md`](docs/containerization-report.md)
- [`homework/session_09/exercise_02/linux_commands.txt`](homework/session_09/exercise_02/linux_commands.txt)

## 13. Bằng chứng

- [`01_completed_dockerfile.png`](homework/session_09/exercise_02/01_completed_dockerfile.png)
- [`02_gradle_jar_build_success.png`](homework/session_09/exercise_02/02_gradle_jar_build_success.png)
- [`03_docker_build_success.png`](homework/session_09/exercise_02/03_docker_build_success.png)
- [`04_docker_image_inspection.png`](homework/session_09/exercise_02/04_docker_image_inspection.png)
- [`05_runtime_image_verification.png`](homework/session_09/exercise_02/05_runtime_image_verification.png)
- [`06_jar_integrity_verified.png`](homework/session_09/exercise_02/06_jar_integrity_verified.png)

## 14. SHA-256 bằng chứng

- `01_completed_dockerfile.png`: `d70fd2eee3725d873355eb3bedebcb32e79e5372889f52ba7eaefc9f9dd4e9e6`
- `02_gradle_jar_build_success.png`: `578437c8b256df1e8665d1478a3e193d6a432a48527094f791949c0fa01be645`
- `03_docker_build_success.png`: `5a378bc236a6e0a318da9e5c562f2334b49bf20fe632d542663a32f4c7d14ce7`
- `04_docker_image_inspection.png`: `6d64f41394810eb6da2e3ac4a80067910587f6d3ebeb6775b3695ea27486a73d`
- `05_runtime_image_verification.png`: `81517a9eb9c3e18208e45f775fb275f2ac6ef44bb78aad36827616a85ba92760`
- `06_jar_integrity_verified.png`: `2c9c33e38abc6f2a6f14ed17da4cfab018f10aa3880118d814e85d862c728acb`

## 15. Runtime limitation

Full application startup không được claim vì cần PostgreSQL và runtime environment secrets đã externalize. Không restore insecure defaults, không start database/microservice không liên quan, và không publish application port ra ngoài.
