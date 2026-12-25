# Ghi chú nghiên cứu chính thức — Dockerfile Fundamentals

Ngày tra cứu: 25-12-2026 / 26-12-2026 (theo phiên thực thi).

## Tài liệu chính thức đã đối chiếu

- Dockerfile reference: https://docs.docker.com/reference/dockerfile/
- Docker Buildx build: https://docs.docker.com/reference/cli/docker/buildx/build/
- Docker build context: https://docs.docker.com/build/building/context/
- Eclipse Temurin Docker Official Image: https://hub.docker.com/_/eclipse-temurin
- Spring Boot Gradle executable archive packaging: https://docs.spring.io/spring-boot/gradle-plugin/packaging.html

## Kết luận áp dụng

### FROM

`FROM` khởi tạo build stage và chọn base image. Dockerfile hợp lệ phải bắt đầu bằng `FROM` (ngoại trừ parser directives/comment và `ARG` toàn cục được phép đứng trước). Bài này dùng một stage duy nhất: `eclipse-temurin:17-jre-alpine`.

### WORKDIR

`WORKDIR /app` đặt thư mục làm việc cho các instruction tiếp theo và working directory mặc định khi container chạy. Vì vậy destination tương đối `app.jar` trong `COPY` được đặt tại `/app/app.jar`.

### COPY và build context

`COPY` chỉ truy cập file nằm trong build context. Với `docker build .`, context là thư mục hiện tại sau khi áp dụng `.dockerignore`. Bài này build JAR ở host trước rồi `COPY build/libs/user-service.jar app.jar`; vì thế JAR phải tồn tại trước `docker build` và phải được giữ lại trong context.

`.gitignore` và `.dockerignore` giải quyết hai vấn đề khác nhau: `.gitignore` ngăn Git track artifact build; `.dockerignore` giới hạn file gửi tới Docker builder. Cấu hình bài này loại toàn bộ context rồi whitelist Dockerfile và duy nhất `build/libs/user-service.jar`.

### EXPOSE

`EXPOSE 8080` mô tả cổng TCP mà image dự kiến dùng; nó không publish host port, không mở firewall và không thay đổi `server.port` của Spring Boot. Publish thực tế cần runtime option như `-p`. Bài này không publish port ra host.

Source `user-service` giữ cấu hình upstream đã harden với `server.port: ${SERVER_PORT:8081}`. Do đó `EXPOSE 8080` là metadata bắt buộc của đề và không tự làm ứng dụng nghe ở 8080. Nếu chạy full application theo contract 8080 cần truyền `SERVER_PORT=8080` cùng các dependency/secret runtime hợp lệ; việc đó không cần cho bốn mức xác minh packaging bắt buộc.

### ENTRYPOINT và CMD

`ENTRYPOINT ["java", "-jar", "app.jar"]` dùng JSON exec form, chạy Java trực tiếp thay vì qua shell trung gian; điều này giúp signal từ container runtime được chuyển tới process Java theo cách bình thường. `ENTRYPOINT` phù hợp khi executable là cố định. `CMD` cung cấp command/arguments mặc định và dễ bị đối số của `docker run` thay thế; thường `ENTRYPOINT` giữ executable còn `CMD` cung cấp tham số mặc định có thể override.

### JRE so với JDK

JDK chứa công cụ phát triển/biên dịch như `javac`; JRE chỉ cần runtime để chạy archive đã build. Vì compilation diễn ra ngoài Docker, runtime image không cần JDK. Official Eclipse Temurin cung cấp JRE image cho Java 17 và Alpine variant dùng Alpine Linux/musl để giảm kích thước.

### Spring Boot và Gradle archive

Spring Boot Gradle plugin tạo executable archive bằng task `bootJar`; `build`/`assemble` cũng kéo theo `bootJar`. Executable Boot JAR mặc định chứa application classes ở `BOOT-INF/classes/` và dependencies ở `BOOT-INF/lib/` và có thể chạy bằng `java -jar`. Gradle archive output mặc định nằm dưới `build/libs/`; project này cấu hình `bootJar.archiveFileName = 'user-service.jar'`.
