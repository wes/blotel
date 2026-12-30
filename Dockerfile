# Build stage: install the Blood toolchain and compile a release binary.
FROM debian:bookworm-slim AS build
RUN apt-get update && apt-get install -y --no-install-recommends \
      curl ca-certificates git clang-16 lld-16 xz-utils \
    && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL https://blood-lang.org/install.sh | sh -s -- --version 0.0.25
ENV PATH="/root/.blood/bin:${PATH}" \
    BLOOD_CC=clang-16 \
    BLOOD_CPU=generic
WORKDIR /src
COPY package.blood package.lock blood-lint.json ./
RUN blood pkg fetch
COPY *.blood ./
RUN blood build blotel.main -o /out/blotel

# Runtime stage: one binary, one data volume, one port.
FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --system --uid 1000 --create-home blotel \
    && mkdir -p /data && chown blotel:blotel /data
COPY --from=build /out/blotel /usr/local/bin/blotel
USER blotel
ENV BLOTEL_DATA_DIR=/data \
    BLOTEL_PORT=4318
EXPOSE 4318
VOLUME /data
CMD ["blotel"]
