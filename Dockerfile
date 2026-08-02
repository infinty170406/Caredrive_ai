# Multi-stage Dockerfile pour héberger les microservices CareDrive-AI sur Render (Dossier backend)
FROM maven:3.9.6-eclipse-temurin-17 AS builder
WORKDIR /app

# Copie des fichiers pom.xml et code source backend
COPY pom.xml .
COPY . .

ARG SERVICE_NAME=identity-service
RUN mvn clean package -DskipTests -pl ${SERVICE_NAME} -am

FROM eclipse-temurin:17-jre-alpine
WORKDIR /app
ARG SERVICE_NAME=identity-service
COPY --from=builder /app/${SERVICE_NAME}/target/*.jar app.jar

ENV PORT=8080
EXPOSE 8080

CMD ["sh", "-c", "java -Dserver.port=$PORT -jar app.jar"]
