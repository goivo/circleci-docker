# CI image for goivo/ad-builder, published as ghcr.io/goivo/circleci-docker:<ruby minor>
# by .github/workflows/build.yml (3.4 for feature/new-ui, 3.3 for daily).
#
# Baseline: what ghcr.io/siemko/circleci-docker:3.3 had (build tools, ffmpeg,
# image optimisers, wkhtmltopdf, Node, Yarn, Playwright with Chromium). On top:
# what the specs call out to, as in the app's own Dockerfile: ImageMagick,
# librsvg, libheif, Tesseract, MuPDF's mutool, yt-dlp, LibreOffice Impress and
# Poppler, svgo, and Chromium's Debian 13 libraries and fonts. Several specs
# skip quietly when a tool is missing, so a missing tool hides tests rather
# than failing them.
#
# Keep the versions in step with ad-builder: RUBY_VERSION with .ruby-version,
# BUNDLER_VERSION with "BUNDLED WITH" in Gemfile.lock, YARN_VERSION with
# "packageManager", PLAYWRIGHT_VERSION with package.json, MUPDF_* and
# YT_DLP_VERSION with the app's Dockerfile.
ARG RUBY_VERSION=3.4.13

# MuPDF's mutool, built with colour management as the app's Dockerfile does.
FROM ruby:${RUBY_VERSION} AS mupdf
ARG MUPDF_VERSION=1.28.5
ARG MUPDF_SHA256=98a5c10cda20c3992cdf76ff6b2a1149c32bd79cc796d3f703230b1185b7e934
RUN curl -fsSL -o /tmp/mupdf.tgz "https://casper.mupdf.com/downloads/archive/mupdf-${MUPDF_VERSION}-source.tar.gz" \
  && echo "${MUPDF_SHA256}  /tmp/mupdf.tgz" | sha256sum -c - \
  && tar -xzf /tmp/mupdf.tgz -C /tmp \
  && make -C "/tmp/mupdf-${MUPDF_VERSION}-source" -j"$(nproc)" build=release \
       HAVE_X11=no HAVE_GLUT=no HAVE_CURL=no HAVE_WAYLAND=no prefix=/opt/mupdf install \
  && /opt/mupdf/bin/mutool -v

FROM ruby:${RUBY_VERSION}

ARG BUNDLER_VERSION=4.0.1
ARG NODE_VERSION=24
ARG YARN_VERSION=1.22.19
ARG PLAYWRIGHT_VERSION=1.51.0
ARG YT_DLP_VERSION=2026.10.26

ENV DEBIAN_FRONTEND=noninteractive \
    PLAYWRIGHT_BROWSERS_PATH=/root/.cache/ms-playwright

# Build tools and the libraries native gems compile against (mysql2, rmagick,
# ruby-filemagic, nokogiri) come with the ruby image; these are the rest.
RUN apt-get update -qq \
  && apt-get install -y --no-install-recommends \
       build-essential cmake wget curl apt-transport-https \
       libmagic-dev \
       # media and images
       ffmpeg imagemagick librsvg2-bin libheif1 libheif-dev libde265-0 \
       gifsicle pngquant optipng jpegoptim \
       # OCR, documents
       tesseract-ocr poppler-utils libreoffice-impress \
       # Chromium (Playwright 1.51 predates Debian 13, so list its libraries here)
       xvfb xfonts-scalable \
       libasound2t64 libatk-bridge2.0-0t64 libatk1.0-0t64 libatspi2.0-0t64 \
       libcairo2 libcups2t64 libdbus-1-3 libdrm2 libgbm1 libglib2.0-0t64 \
       libnspr4 libnss3 libpango-1.0-0 libx11-6 libxcb1 libxcomposite1 \
       libxdamage1 libxext6 libxfixes3 libxkbcommon0 libxrandr2 libxrender1 \
       libxss1 libxtst-dev libfontconfig1 libfreetype6 fontconfig \
       # fonts for rendering and document export
       fonts-liberation fonts-dejavu-core fonts-noto-core fonts-noto-color-emoji \
       fonts-crosextra-carlito fonts-crosextra-caladea fonts-unifont \
       fonts-ipafont-gothic fonts-wqy-zenhei fonts-freefont-ttf \
  && rm -rf /var/lib/apt/lists/*

# wkhtmltopdf (daily's PDFs). No trixie build exists; the bookworm one runs.
RUN curl -fsSLO https://github.com/wkhtmltopdf/packaging/releases/download/0.12.6.1-3/wkhtmltox_0.12.6.1-3.bookworm_amd64.deb \
  && apt-get update -qq \
  && apt-get install -y --no-install-recommends ./wkhtmltox_0.12.6.1-3.bookworm_amd64.deb \
  && rm wkhtmltox_0.12.6.1-3.bookworm_amd64.deb \
  && rm -rf /var/lib/apt/lists/*

COPY --from=mupdf /opt/mupdf/bin/mutool /usr/local/bin/mutool

RUN base="https://github.com/yt-dlp/yt-dlp/releases/download/${YT_DLP_VERSION}" \
  && curl -fsSL -o /tmp/yt-dlp_linux "${base}/yt-dlp_linux" \
  && curl -fsSL -o /tmp/yt-dlp.sums "${base}/SHA2-256SUMS" \
  && (cd /tmp && grep " yt-dlp_linux\$" yt-dlp.sums | sha256sum -c -) \
  && install -m 0755 /tmp/yt-dlp_linux /usr/local/bin/yt-dlp \
  && rm -f /tmp/yt-dlp_linux /tmp/yt-dlp.sums

# Node, Yarn, svgo, Playwright with Chromium, Bundler.
RUN curl -fsSL -o /usr/local/bin/n https://raw.githubusercontent.com/tj/n/master/bin/n \
  && chmod 0755 /usr/local/bin/n \
  && n install "${NODE_VERSION}" \
  && npm install --global "yarn@${YARN_VERSION}" svgo "playwright@${PLAYWRIGHT_VERSION}" \
  && playwright install chromium \
  && gem install "bundler:${BUNDLER_VERSION}"

# Fail the build, not a test run, when a tool is missing or cannot start.
RUN ruby -v && bundle -v && node -v && yarn -v && playwright --version \
  && ffmpeg -version | head -1 && ffprobe -version | head -1 && mutool -v \
  && (magick -version || convert -version) | head -1 && rsvg-convert --version && tesseract --version | head -1 \
  && soffice --version && pdftoppm -v && yt-dlp --version && svgo --version \
  && gifsicle --version | head -1 && pngquant --version && optipng -v | head -1 && jpegoptim --version | head -1 \
  && wkhtmltopdf --version && command -v Xvfb \
  && shell="$(find "$PLAYWRIGHT_BROWSERS_PATH" -name chrome -type f | head -1)" && test -n "$shell" \
  && ! ldd "$shell" | grep "not found"
