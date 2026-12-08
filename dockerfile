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
