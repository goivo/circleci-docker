FROM ruby:2.7.8

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update -qq && \
  apt-get install -y --force-yes \
  build-essential \
  libmagic-dev \
  software-properties-common \
  apt-transport-https \
  ffmpeg \
  libgtkextra-dev \
  libgconf2-dev \
  libnss3 \
  libasound2 \
  libxtst-dev \
  libxss1 \
  xvfb && \
  rm -rf /var/lib/apt/lists/*

RUN curl -fsSL -o /usr/local/bin/n https://raw.githubusercontent.com/tj/n/master/bin/n
RUN chmod 0755 /usr/local/bin/n
RUN n install 22 && npm install --global yarn
