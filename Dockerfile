# ADR-0015: build with a pinned Flutter toolchain, serve static files with nginx.

# --- build -------------------------------------------------------------------
FROM ghcr.io/cirruslabs/flutter:3.44.0 AS build
WORKDIR /app

# Dependencies first: this layer is reused until pubspec changes.
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get

COPY . .
RUN flutter build web --release

# --- runtime -----------------------------------------------------------------
FROM nginx:1.27-alpine
# The official image renders /etc/nginx/templates/*.template with envsubst at start.
COPY nginx/default.conf.template /etc/nginx/templates/default.conf.template
COPY --from=build /app/build/web /usr/share/nginx/html

ENV API_UPSTREAM=http://api:8000
EXPOSE 80
