# ---- Build stage ----
FROM node:22-alpine AS build
WORKDIR /app
COPY package.json package-lock.json* ./
RUN npm ci --omit=dev && npm cache clean --force

# ---- Production stage ----
FROM node:22-alpine AS production

# Security: upgrade OS packages to patched versions (e.g. OpenSSL CVE-2025-15467),
# run as non-root user, dumb-init pinned for reproducible builds, and remove
# npm/corepack/yarn — the runtime only needs node, and npm's bundled
# dependencies (tar etc.) are a recurring source of HIGH/CRITICAL CVEs.
RUN apk --no-cache upgrade && \
    addgroup -S appgroup && adduser -S appuser -G appgroup && \
    apk --no-cache add dumb-init=1.2.5-r3 && \
    rm -rf /usr/local/lib/node_modules/npm \
           /usr/local/lib/node_modules/corepack \
           /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/corepack \
           /usr/local/bin/yarn /usr/local/bin/yarnpkg

WORKDIR /app

# Copy only production dependencies from build stage
COPY --from=build /app/node_modules ./node_modules
COPY src/ ./src/

# Security: own files by non-root user
RUN chown -R appuser:appgroup /app

USER appuser

EXPOSE 5000

# Security: use dumb-init for proper signal handling (PID 1 problem)
ENTRYPOINT ["dumb-init", "--"]
CMD ["node", "src/index.js"]
