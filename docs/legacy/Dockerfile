# 1. Select a lightweight Java 17 runtime image
____ eclipse-temurin:17-jre-alpine

# 2. Set the container working directory
____ /app

# 3. Copy the Gradle-generated JAR into the container
____ build/libs/payment-service-1.0.0.jar app.jar

# 4. Declare application port 8080
____ 8080

# 5. Start the Spring Boot application
____ ["java", "-jar", "app.jar"]
