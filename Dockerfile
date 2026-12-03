# syntax=docker/dockerfile:1

# ---- Build Java application ----
FROM eclipse-temurin:25-jdk AS builder

WORKDIR /app

COPY . .

RUN chmod +x gradlew

RUN --mount=type=cache,target=/root/.gradle \
    ./gradlew build --no-daemon

# ---- Main application ----
FROM eclipse-temurin:25-jre-alpine AS rock-core

WORKDIR /app

COPY --from=builder /app/build/libs/rock-core-*.jar /app/rock-core.jar

ENTRYPOINT ["java", "--enable-native-access=ALL-UNNAMED", "-Dorg.jline.utils.Log.level=DEBUG", "-jar", "/app/rock-core.jar"]

# ---- Scheduler ----
FROM eclipse-temurin:25-jre-alpine AS rock-schedule

ARG TARGETARCH
ARG SUPERCRONIC_VERSION=0.2.51

RUN apk add --no-cache ca-certificates curl \
    && case "$TARGETARCH" in \
        amd64) ARCH="amd64" ;; \
        arm64) ARCH="arm64" ;; \
        *) echo "Unsupported architecture: $TARGETARCH" && exit 1 ;; \
    esac \
    && curl -fsSL \
       "https://github.com/aptible/supercronic/releases/download/v${SUPERCRONIC_VERSION}/supercronic-linux-${ARCH}" \
       -o /usr/local/bin/supercronic \
    && chmod +x /usr/local/bin/supercronic \
    && apk del curl

WORKDIR /app

COPY --from=builder /app/build/libs/rock-core-*.jar /app/rock-core.jar

RUN mkdir -p /root/.local/share/rock-core \
    && touch /root/.local/share/rock-core/schedule

ENTRYPOINT ["/usr/local/bin/supercronic"]
CMD ["/root/.local/share/rock-core/schedule"]
