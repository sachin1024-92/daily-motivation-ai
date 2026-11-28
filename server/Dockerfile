# Coach proxy server image.
#   docker build -t coach-server server
#   docker run --rm -p 8080:8080 -e XAI_API_KEY coach-server

# Build stage: resolve packages and compile to a native executable.
FROM dart:stable AS build
WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN dart pub get
COPY bin ./bin
COPY lib ./lib
RUN dart pub get --offline \
 && dart compile exe bin/server.dart -o /app/coach_server

# Runtime stage: only the executable plus the few system libraries and
# config files (CA certificates, nsswitch) that the dart image collects
# in /runtime/ for AOT-compiled programs. No shell, no package manager.
FROM scratch
COPY --from=build /runtime/ /
COPY --from=build /app/coach_server /app/coach_server
# Run unprivileged. scratch has no /etc/passwd, so use a numeric id.
USER 65532:65532
EXPOSE 8080
ENTRYPOINT ["/app/coach_server"]
