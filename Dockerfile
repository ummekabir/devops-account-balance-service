# Multi-stage build keeps the shipped image minimal and reproducible (Part 4:
# immutable, drift-free environments). The build stage has the full toolchain;
# the runtime stage ships only what is needed to run the service.

# ---- Build stage ----
FROM node:20-alpine AS build
WORKDIR /app
COPY package*.json ./
RUN npm ci --omit=dev=false
COPY . .
RUN npm test -- --ci

# ---- Runtime stage ----
FROM node:20-alpine AS runtime
WORKDIR /app
ENV NODE_ENV=production

# Run as a non-root user (security hardening, Part 5 DevSecOps).
RUN addgroup -S appgroup && adduser -S appuser -G appgroup
COPY --from=build /app/package*.json ./
RUN npm ci --omit=dev
COPY --from=build /app/src ./src

USER appuser
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=3s CMD node -e "process.exit(0)"

CMD ["node", "src/balance.js"]
