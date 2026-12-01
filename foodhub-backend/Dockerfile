FROM eclipse-temurin:21-jdk AS build
WORKDIR /app
COPY .mvn .mvn
COPY mvnw pom.xml ./
RUN sed -i 's/\r$//' mvnw && chmod +x mvnw && ./mvnw -B -q dependency:go-offline
COPY src src
RUN ./mvnw -B -q package -DskipTests

FROM eclipse-temurin:21-jre
WORKDIR /app
RUN useradd --system foodhub
COPY --from=build /app/target/foodhub-backend-*.jar app.jar
USER foodhub
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
