## やったこと

### 環境構築練習用のために、Ubuntuの環境を用意する
1. dockerのイメージをダウンロードする
   1. docker pull ubuntu:latest
2. コンテナを起動してUbuntuが使えるようになったか確認する
   1. docker run -it --name php-building -p 8000:8000 ubuntu:latest
3. バージョンを確認する
   1. lsb_release -a
   2. >VERSION="26.04.1 LTS (Resolute Raccoon)"

### aptの確認
1. apt確認
   1. . apt update
2. 既存更新
   1. apt upgrade -y
3. インストール済み確認
   1. apt list --installed
4. インストールしとく
   1. apt install -y vim less
