# Stage 1: Build da aplicação com Maven e Java 21
FROM maven:3.9.9-eclipse-temurin-21 AS build
WORKDIR /app

# Cache de dependências Maven (sem mascarar falhas de rede/resolução)
COPY pom.xml .
RUN mvn dependency:go-offline -B -ntp

# Compilar e empacotar a aplicação
COPY src ./src
RUN mvn clean package -DskipTests -B -ntp

# Stage 2: Imagem final enxuta para produção
FROM eclipse-temurin:21-jre-alpine
WORKDIR /app

# Criar usuário sem privilégios de root para segurança
RUN addgroup -S appgroup && adduser -S appuser -G appgroup
USER appuser:appgroup

COPY --from=build --chown=appuser:appgroup /app/target/gerenciador-financeiro-*.jar app.jar

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=45s --retries=3 \
  CMD wget -q --spider http://localhost:8080/actuator/health || exit 1

ENTRYPOINT ["java", "-XX:+UseContainerSupport", "-XX:MaxRAMPercentage=75.0", "-jar", "app.jar"]
