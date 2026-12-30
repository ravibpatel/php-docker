# Global Arguments
ARG PHP_VERSION=8.4

FROM curlimages/curl:latest AS builder

# Create base image
FROM php:${PHP_VERSION}-cli-alpine

# Copy curl from the official curl image, because git-ftp needs its SFTP support.
# Copy only curl's own library, because replacing all of /usr/lib can break apk.
COPY --from=builder "/usr/lib/libcurl.so.4.8.0" "/usr/lib/libcurl.so.4.8.0"
COPY --from=builder "/usr/bin/curl" "/usr/bin/curl"

RUN apk update && apk add --no-cache \
        freetype-dev \
        icu-data-full \
        icu-dev \
        krb5-libs \
        libjpeg-turbo-dev \
        libpng-dev \
        libssh2 \
        libzip-dev \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j$(nproc) exif gd intl pdo_mysql zip

# Copy artifacts from official composer image
COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

# Install dependencies
RUN apk add \
    --update \
    --no-cache \
    # Deployment
    bash \
    git \
    lftp \
    openssh-client \
    rsync \
    # Front-End tools
    nodejs \
    npm \
    # Additional tools
    zip \
    make

# Clone git-ftp and install
RUN git clone https://github.com/git-ftp/git-ftp.git \
    && cd git-ftp \
    && tag="$(git tag | grep '^[0-9]*\.[0-9]*\.[0-9]*$' | tail -1)" \
    && git checkout "$tag" \
    && make install

CMD ["bash"]
