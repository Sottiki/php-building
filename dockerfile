ARG PHP_VERSION=8.6.0
ARG PHP_SHA256=5f84beaa3d763aee1e4feed99bf54ec692c383b322e25626807b589238c3a087

# ltsのUbuntu
FROM ubuntu:26.04 AS builder

# 非対話モードでapt-getを実行するための変数を設定
ARG DEBIAN_FRONTEND=noninteractive

# 必要なパッケージをインストール
RUN apt-get update \
    && apt-get upgrade -y \
    && apt-get install -y \
            vim \
            less \
            build-essential \
            pkg-config \
            libxml2-dev \
            libsqlite3-dev \
            wget \
            ca-certificates \
            xz-utils \
            libssl-dev \
            zlib1g-dev

# PHPのバージョンを指定するため変数にしておく
ARG PHP_VERSION
ARG PHP_SHA256

# PHPのソースコードをダウンロードして展開する
WORKDIR /usr/local/src
RUN wget https://www.php.net/distributions/php-${PHP_VERSION}.tar.xz
RUN echo "${PHP_SHA256}  php-${PHP_VERSION}.tar.xz" | sha256sum -c -
RUN tar xf php-${PHP_VERSION}.tar.xz
# 展開したディレクトリに移動
WORKDIR /usr/local/src/php-${PHP_VERSION}
# configureしてmakeする
RUN ./configure --prefix=/opt/php/${PHP_VERSION} --with-config-file-path=/opt/php/${PHP_VERSION}/etc \
                --enable-mbstring \
                --with-openssl \
                --with-zlib \
                --enable-fpm \
                --disable-mbregex
RUN make -j$(nproc)
RUN make install

# PHPの設定ファイルをコピーする
RUN mkdir -p /opt/php/${PHP_VERSION}/etc
RUN cp php.ini-production /opt/php/${PHP_VERSION}/etc/php.ini

# ビルダーイメージから実行環境イメージを作る
FROM ubuntu:26.04
ARG PHP_VERSION

# ビルダーイメージからPHPをコピーする
COPY --from=builder /opt/php/${PHP_VERSION} /opt/php/${PHP_VERSION}

RUN apt-get update \
    && apt-get install -y \
            libsqlite3-0 \
            libssl3t64 \
            libxml2-16 \
            libzstd1 \
            zlib1g \
    && rm -rf /var/lib/apt/lists/*

# PHPのバイナリをPATHに追加する
ENV PATH="/opt/php/${PHP_VERSION}/bin:${PATH}"

# 確認用のページを用意する
RUN mkdir -p /var/www/html \
    && echo '<?php phpinfo();' > /var/www/html/index.php

# ポート8000を公開する
EXPOSE 8000
# PHPの組み込みサーバーを起動する
CMD ["php", "-S", "0.0.0.0:8000", "-t", "/var/www/html"]

# docker run --rm -p 8000:8000 php-buildingで起動すれば、localhost:8000でphpinfo()が確認できる
