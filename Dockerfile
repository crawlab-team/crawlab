FROM golang:1.18.10-buster AS backend-build
WORKDIR /src/backend
COPY backend/ ./
COPY .private-community/v0.6.3/core.patch /tmp/core.patch
RUN set -eux; \
    module=github.com/crawlab-team/crawlab-core; \
    version=v0.6.3-0.20230726071808-25ed70356f13; \
    go mod download "$module@$version"; \
    cp -R "$(go env GOMODCACHE)/$module@$version" /src/core; \
    chmod -R u+w /src/core; \
    git -C /src/core apply --check /tmp/core.patch; \
    git -C /src/core apply /tmp/core.patch; \
    go mod edit -replace "$module=/src/core"
RUN GOGC=50 go test -p 2 github.com/crawlab-team/crawlab-core/controllers -run '^TestGit' -v
RUN GOGC=50 go build -p 2 -o /out/crawlab .

# Carry the published 0.6.3 UI assets and runtime into the candidate image.
FROM crawlabteam/crawlab@sha256:9dbe97240ba2670ce49fd1be5d557b59653e602d8fa29a71c9e05b26c557193b AS released-runtime
FROM released-runtime
COPY --from=backend-build /out/crawlab /opt/bin/crawlab
COPY --from=backend-build /out/crawlab /usr/local/bin/crawlab-server
