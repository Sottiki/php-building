# ltsのUbuntu
FROM ubuntu:26.04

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
            libonig-dev \
            libssl-dev

# PHPのバージョンを指定するため変数にしておく
ARG PHP_VERSION=8.6.0
ARG PHP_SHA256=5f84beaa3d763aee1e4feed99bf54ec692c383b322e25626807b589238c3a087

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
                --enable-fpm
RUN make -j$(nproc)
RUN make install

# PHPの設定ファイルをコピーする
RUN mkdir -p /opt/php/${PHP_VERSION}/etc
RUN cp php.ini-production /opt/php/${PHP_VERSION}/etc/php.ini
