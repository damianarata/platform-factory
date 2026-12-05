FROM eclipse-temurin:21-jre-noble

WORKDIR /app
RUN groupadd --system app && useradd --system --gid app --uid 10001 app
COPY build/libs/*.jar /app/app.jar

USER 10001
EXPOSE 8080
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75", "-jar", "/app/app.jar"]
