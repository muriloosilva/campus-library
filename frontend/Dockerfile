# Build the web app with Flutter; ship only the static files on Nginx.
FROM ghcr.io/cirruslabs/flutter:3.32.8 AS build
WORKDIR /app
COPY . .
# API address, set at build time.
ARG API_URL
RUN flutter pub get && flutter build web --dart-define=API_URL=$API_URL

FROM nginx:alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/build/web /usr/share/nginx/html
EXPOSE 80
