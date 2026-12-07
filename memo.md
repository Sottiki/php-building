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

### ビルドに必要なものをいれる
1. ビルドに必要なもの
   1. apt install -y build-essential pkg-config libxml2-dev libsqlite3-dev
      1. エラー出たので、apt update実施して再チャレンジでOK
   2. apt install -y wget ca-certificates xz-utils
   3. gcc --version && make --version   # 入ったことを確認
2. phpのソース取得
   1. バージョン固定
      1. V=8.6.0
   2. ソースダウンロード
      1. wget https://www.php.net/distributions/php-$V.tar.xz
   3. # php.net のダウンロードページのものと確認しとく
      1. sha256sum php-$V.tar.xz
   4. 展開
      1. tar xf php-$V.tar.xz
   5. configure と README.md があることを確認
      1. cd php-$V
      2. ll
3. configure
   1. とりあえずconfigure
      1. ./configure --prefix=/opt/php/$V --with-config-file-path=/opt/php/$V/etc
   2. オプションを追加してみる
      1. ./configure --prefix=/opt/php/$V --with-config-file-path=/opt/php/$V/etc --enable-mbstring
      2. onigurumaがないと言われた
      3. apt search oniguruma 
         1. libonig-dev
         2. apt search oniguruma
            1. -> なんかそれっぽいのヒットしなかったのでネットで調べる キーワードとしてはonigらしい
            2. ※そもそもonigurumaはサポート終了してるらしい
         3. apt install -y libonig-dev
      4. configure => OK
   3. 他にも色々追加してみる
      1. ./configure --prefix=/opt/php/$V --with-config-file-path=/opt/php/$V/etc --enable-mbstring --with-openssl --with-zlib --enable-fpm
      2. 前回のconfigを確認するコマンド? cat config.nice
