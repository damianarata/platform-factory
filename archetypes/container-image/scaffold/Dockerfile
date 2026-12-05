FROM alpine:3.20

RUN apk add --no-cache ca-certificates tzdata \
    && addgroup -S app \
    && adduser -S -G app -u 10001 app

USER 10001
CMD ["sh", "-c", "echo ready"]
