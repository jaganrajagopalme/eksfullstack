# ─── Stage 1: Install Dependencies ───────────────────────────────────────────
FROM node:20-alpine AS deps

WORKDIR /app
COPY package*.json ./
RUN npm ci --only=production --silent

# ─── Stage 2: Build (if using TypeScript) ─────────────────────────────────────
FROM node:20-alpine AS builder

WORKDIR /app
COPY package*.json ./
RUN npm ci --silent
COPY . .
RUN npm run build 2>/dev/null || true   # skips if no build script

# ─── Stage 3: Production Image ────────────────────────────────────────────────
FROM node:20-alpine AS production

# Add curl for health checks
RUN apk add --no-cache curl

WORKDIR /app

# Non-root user
RUN addgroup -g 1001 -S appgroup && \
    adduser  -u 1001 -S appuser  -G appgroup

# Copy production node_modules
COPY --from=deps    /app/node_modules ./node_modules
# Copy built app (or source if no build step)
COPY --from=builder /app/dist         ./dist  2>/dev/null || true
COPY --from=builder /app/src          ./src   2>/dev/null || true
COPY --from=builder /app/package*.json ./

RUN chown -R appuser:appgroup /app
USER appuser

EXPOSE 3000

ENV NODE_ENV=production

HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
  CMD curl -f http://localhost:3000/health || exit 1

CMD ["node", "dist/index.js"]
