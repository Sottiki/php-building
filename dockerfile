# ltsのUbuntu
FROM ubuntu:26.04

# 必要なパッケージをインストール
RUN apt update && apt upgrade -y
RUN apt install -y vim\
                    less\
                    build-essential\
                    pkg-config\
                    libxml2-dev\
                    libsqlite3-dev\
                    wget\
                    ca-certificates\
                    xz-utils

# PHPのバージョンを指定するため変数にしておく
ARG PHP_VERSION=8.6.0

# PHPのソースコードをダウンロードして展開する
WORKDIR /usr/local/src
RUN wget https://www.php.net/distributions/php-${PHP_VERSION}.tar.xz
RUN tar xf php-${PHP_VERSION}.tar.xz
