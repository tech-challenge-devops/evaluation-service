# syntax=docker/dockerfile:1

# ---------- Etapa 1: compilação ----------
# Imagens do espelho público da AWS (mesmo conteúdo do Docker Hub, sem limite de pull anônimo).
FROM public.ecr.aws/docker/library/golang:1.24-alpine AS build
WORKDIR /src

# Dependências primeiro, para aproveitar o cache de camadas.
COPY go.mod go.sum ./
RUN go mod download

COPY *.go ./
RUN CGO_ENABLED=0 GOOS=linux go build -trimpath -ldflags="-s -w" -o /out/evaluation-service .

# ---------- Etapa 2: execução ----------
FROM public.ecr.aws/docker/library/alpine:3.20
RUN apk add --no-cache ca-certificates \
 && adduser -D -H -u 10001 app
WORKDIR /app
COPY --from=build /out/evaluation-service /usr/local/bin/evaluation-service

ENV PORT=8004
EXPOSE 8004
USER 10001
HEALTHCHECK --interval=15s --timeout=3s --start-period=10s --retries=3 \
  CMD wget -qO- "http://127.0.0.1:${PORT}/health" >/dev/null || exit 1
ENTRYPOINT ["evaluation-service"]
