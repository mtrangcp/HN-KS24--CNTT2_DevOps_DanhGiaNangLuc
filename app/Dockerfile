FROM gradle:8.10.2-jdk17 AS build
USER root
WORKDIR /workspace
COPY build.gradle settings.gradle ./
COPY src ./src
RUN gradle --no-daemon bootJar

FROM eclipse-temurin:17-jre-alpine
WORKDIR /app
RUN adduser -D -H -u 1001 shoplite
COPY --from=build /workspace/build/libs/shoplite.jar ./shoplite.jar
ARG APP_VERSION=dev
ENV APP_VERSION=${APP_VERSION}
USER 1001
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "shoplite.jar"]
