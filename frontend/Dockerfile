# ---- Build stage ----
FROM node:26-alpine AS build
WORKDIR /app
COPY package.json package-lock.json* ./
RUN npm ci && npm cache clean --force
COPY . .
RUN npm run build

# ---- Production stage ----
FROM nginx:1.30-alpine AS production

# Security: upgrade OS packages to patched versions (e.g. OpenSSL
# CVE-2025-15467) and remove default nginx config. Note: apk upgrade
# cannot cross the base image's pinned nginx package version, so the
# nginx base tag itself must be bumped for nginx CVEs (1.28.3-r1 had
# 14 HIGH/CRITICAL findings fixed in later releases).
RUN apk --no-cache upgrade && \
    rm -rf /etc/nginx/conf.d/default.conf /usr/share/nginx/html/*

# Copy custom nginx config
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Copy built frontend from build stage
COPY --from=build /app/dist /usr/share/nginx/html

# Security: run nginx as non-root
RUN chown -R nginx:nginx /usr/share/nginx/html && \
    chown -R nginx:nginx /var/cache/nginx && \
    chown -R nginx:nginx /var/log/nginx && \
    touch /var/run/nginx.pid && \
    chown -R nginx:nginx /var/run/nginx.pid

USER nginx

EXPOSE 8080

CMD ["nginx", "-g", "daemon off;"]
