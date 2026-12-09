## やったこと - 直インストール編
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
   1. apt update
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
   2. cd /usr/local/src
      1. V=8.6.0
   3. ソースダウンロード
      1. wget https://www.php.net/distributions/php-$V.tar.xz
   4. # php.net のダウンロードページのものと確認しとく
      1. sha256sum php-$V.tar.xz
   5. 展開
      1. tar xf php-$V.tar.xz
   6. configure と README.md があることを確認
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
         1. libssl-devのインストールが必要
      2. 前回のconfigを確認するコマンド? cat config.nice
         1. なんか8.6のプレフィックスが抜けてた。
            1. =>ドッカー抜けたから変数が空になってた
            2. 次やるときは、`echo $V`と`V=8.6.0`を忘れないようにする
4. コンパイするする(make)
   1. make -j"$(nproc)"
      1. -j(整数)：指定した数のコアで並列でコンパイするオプション
      2. nprocは使えるCPUコアの数。
      3. =>```Build complete.\Don't forget to run 'make test'.```
   2. make test
      1. => OK
   3. find . -name "*.phpt" | wc -l 
      1. 23731件もテストファイルがあった
      2. テスト結果も特に問題はなさそう
      3. php_ini_loaded_file() function [ext/standard/tests/ini_info/php_ini_loaded_file.phpt]
         1. cat ext/standard/tests/ini_info/php_ini_loaded_file.diff
            1. どうやら勝手に作られるiniファイルが原因でテストの期待値と一致しなかったらしい
         2. sapi/cli/php run-tests.php -p sapi/cli/php ext/standard/tests/ini_info/php_ini_loaded_file.phpt だと検証用のiniが生成されないので通ったっぽい
5. インストール(make install)
   1. make install
   2. mkdir -p /opt/php/$V/etc
   3. cp php.ini-development /opt/php/$V/etc/php.ini
6. PATHを通して動作確認
   1. パスを通す
      1. echo "export PATH=/opt/php/$V/bin:\$PATH" >> ~/.bashrc
      2. source ~/.bashrc
   2. php -v
      1. PHP 8.6.0 (cli) OK
   3. php -m
      1. まあ大丈夫そう
   4. php --ini
      1. Loaded Configuration File:"/opt/php/8.6.0/etc/php.ini"
   5. phpinfo()をブラウザで確認してみる
      1. echo '<?php phpinfo();' > /tmp/index.php
      2. php -S 0.0.0.0:8000 -t /tmp

## やったこと -Dockerfile化編-
