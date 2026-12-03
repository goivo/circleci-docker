# CI image for goivo/ad-builder. One tag per Ruby version the app's branches
# use (built by .github/workflows/build.yml), e.g. 3.3 for daily, 3.4 for
# feature/new-ui. Keep it in step with each branch's .ruby-version.
ARG RUBY_VERSION=3.3.10
FROM ruby:${RUBY_VERSION}

# The Bundler the app's Gemfile.lock was generated with ("BUNDLED WITH").
ARG BUNDLER_VERSION=4.0.1

ENV DEBIAN_FRONTEND=noninteractive \
    PLAYWRIGHT_BROWSERS_PATH=/root/.cache/ms-playwright

RUN apt-get update -qq && \
    apt-get install -y --no-install-recommends \
      build-essential \
      libmagic-dev \
      apt-transport-https \
      ffmpeg \
      libnss3 \
      libasound2 \
      libxtst-dev \
      libxss1 \
      xvfb \
      gifsicle \
      pngquant \
      optipng \
      jpegoptim \
      cmake \
      wget \
      curl \
      fontconfig \
      libfontconfig1 \
      libfreetype6 \
      libx11-6 \
      libxext6 \
      libxrender1 \
      # Playwright browser deps
      libatk1.0-0 \
      libatk-bridge2.0-0 \
      libcups2 \
      libdrm2 \
      libxkbcommon0 \
      libxcomposite1 \
      libxdamage1 \
      libxfixes3 \
      libxrandr2 \
      libgbm1 \
      libpango-1.0-0 \
      libcairo2 \
      libatspi2.0-0 \
    && rm -rf /var/lib/apt/lists/*

# Install wkhtmltopdf from official release
RUN wget -q https://github.com/wkhtmltopdf/packaging/releases/download/0.12.6.1-3/wkhtmltox_0.12.6.1-3.bookworm_amd64.deb && \
    apt-get update -qq && \
    apt-get install -y --no-install-recommends ./wkhtmltox_0.12.6.1-3.bookworm_amd64.deb && \
    rm wkhtmltox_0.12.6.1-3.bookworm_amd64.deb && \
    rm -rf /var/lib/apt/lists/*

# Install Node.js 22, yarn, playwright with browsers, bundler
RUN curl -fsSL -o /usr/local/bin/n https://raw.githubusercontent.com/tj/n/master/bin/n && \
    chmod 0755 /usr/local/bin/n && \
    n install 22 && \
    npm install --global yarn playwright@1.51.0 && \
    npx playwright install chromium && \
    gem install bundler:${BUNDLER_VERSION}
