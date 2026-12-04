# syntax=docker/dockerfile:1

# ---------- Etapa 1: compilación ----------
FROM eclipse-temurin:21-jdk AS build
WORKDIR /workspace

COPY mvnw pom.xml ./
COPY .mvn .mvn
COPY src src

# El repositorio de Maven se guarda en una caché de BuildKit entre builds
RUN --mount=type=cache,target=/root/.m2 \
    chmod +x mvnw \
 && ./mvnw -B package -DskipTests -Djacoco.skip=true \
 && cp target/spring-petclinic-rest-*.jar app.jar \
 && java -Djarmode=tools -jar app.jar extract --layers --launcher --destination extracted

# ---------- Etapa 2: imagen de ejecución ----------
FROM eclipse-temurin:21-jre
WORKDIR /app

# curl para el healthcheck y usuario sin privilegios
RUN apt-get update \
 && apt-get install -y --no-install-recommends curl \
 && rm -rf /var/lib/apt/lists/* \
 && groupadd --system spring && useradd --system --gid spring --no-create-home spring

# Capas del jar ordenadas de menos a más cambiantes (mejor uso de la caché)
COPY --from=build /workspace/extracted/dependencies/ ./
COPY --from=build /workspace/extracted/spring-boot-loader/ ./
COPY --from=build /workspace/extracted/snapshot-dependencies/ ./
COPY --from=build /workspace/extracted/application/ ./

USER spring

ENV JAVA_OPTS="-XX:MaxRAMPercentage=75.0" \
    SPRING_DOCKER_COMPOSE_ENABLED=false

EXPOSE 9966

ENTRYPOINT ["sh", "-c", "exec java $JAVA_OPTS org.springframework.boot.loader.launch.JarLauncher"]
