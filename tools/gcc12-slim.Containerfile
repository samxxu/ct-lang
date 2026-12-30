# ct/gcc12-slim: dialect-equivalent replacement for gcc:12 (D-125 §2)
# Base debian:12-slim (bookworm) + apt gcc-12 = same base distro, glibc and
# GCC 12.2 as the docker.io/library/gcc:12 image, ~70% smaller.
FROM docker.io/library/debian:12-slim
RUN apt-get update \
 && apt-get install -y --no-install-recommends gcc-12 libc6-dev dash make \
 && rm -rf /var/lib/apt/lists/* \
 && ln -sf /usr/bin/gcc-12 /usr/bin/gcc \
 && gcc --version | head -1
