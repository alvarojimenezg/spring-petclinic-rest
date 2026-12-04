# ---------- Etapa 0: descarga de dependencias Maven ----------
FROM maven:3.9-eclipse-temurin-21 AS deps
WORKDIR /workspace
ENV MAVEN_CONFIG=""

COPY pom.xml mvnw ./
COPY .mvn ./.mvn
RUN chmod +x mvnw && ./mvnw dependency:go-offline -B

# ---------- Etapa 1: tests y reporte JaCoCo ----------
FROM deps AS test
COPY src ./src
RUN ./mvnw test jacoco:report -B

# ---------- Etapa 2: empaquetado del JAR ----------
FROM test AS build
RUN ./mvnw package -DskipTests -B

# ---------- Etapa 3: servidor API en puerto 9966 ----------
FROM eclipse-temurin:21-jre-alpine AS runtime
WORKDIR /app
COPY --from=build /workspace/target/*.jar app.jar
EXPOSE 9966
ENTRYPOINT ["java", "-jar", "app.jar"]