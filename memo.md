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
         1. なんか8.6のプレフィックスが抜けてた
            1. =>ドッカー抜けたから変数が空になってた
            2. 次やるときは、`echo $V`と`V=8.6.0`を忘れないようにする
4. コンパイするする(make)
   1. make -j"$(nproc)"
      1. -j(整数)：指定した数のコアで並列でコンパイするオプション
      2. nprocは使えるCPUコアの数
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
手作業で行った STEP 2〜10 を Dockerfile に書き換える
基本的に内容は上の直インストール編とおなじ

1.  ベースイメージ
    1.  そのまま
2.  ビルド中に質問で止まらないようにする（ARG DEBIAN_FRONTEND=noninteractive）
    1. 一度 tzdata の質問でビルドが止まったため追加
    2. ENV ではなく ARG にして、ビルド中だけ有効
       1. Tokyoにしたかったが、一旦後回し
3.  必要なパッケージを1つの RUN でインストール
    1. スクリプトの中なので apt ではなく apt-get を使った
    2. configure のオプションと対応する -dev パッケージを明示した（--with-openssl → libssl-dev、--with-zlib → zlib1g-dev）
    3. zlib1g-dev は libxml2-dev の依存で偶然入るが、頼らずに書いた
    4. oniguruma（libonig-dev）は今回は入れなかった
4.  バージョンとハッシュ値をARGにする （PHP_VERSION、PHP_SHA256）
    1. --build-arg で別のバージョンも作れる変えるときはバージョンとハッシュ値を必ずセットで変える
5.  ダウンロード → 検証 → 展開を、別々の RUN で行う
    1. echo "${PHP_SHA256}  ファイル名" | sha256sum -c - で、目で見比べていた確認を自動化した一致しなければビルドが止まる
6.  WORKDIR で展開したフォルダに移動
    1. cd は RUN をまたいで引き継がれないため
7.  configure → make → make install を実行
    1. --prefix と --with-config-file-path に ${PHP_VERSION} を使い、バージョンごとにフォルダを分けた
    2. --disable-mbregex を付けて、メンテナンスが終わった oniguruma に依存しないようにした
    3. make -j$(nproc) で、CPU のコア数ぶん並列にコンパイルした
8.  php.ini をコピー（php.ini-production → php.ini）
    1. 配るイメージなので、手作業のときの開発用ではなく本番用を選んだ
9.  PHP を PATH に追加（ENV PATH=...）
10.  確認用のページと起動方法を用意
    1. EXPOSE 8000 はポートを使うという宣言だけ実際にPCとつなぐのは docker run の -p
    2. CMD は exec 形式（JSON の配列）で書いたdocker stop や Ctrl + C が php に正しく届く
    3. 0.0.0.0 で待ち受けるのは、コンテナの外にあるブラウザから接続するため
11.  ビルドして起動
     1. docker build -t php-lab:8.6.0 .
     2. docker run --rm -p 8000:8000 php-lab:8.6.0
     3. ブラウザで http://localhost:8000 を開き、phpinfo() が表示されることを確認

## やったこと -マルチステージビルド編-
1. マルチステージビルド
   1. 作る場所、動かす場所を分けることでイメージの容量が軽くなる
   2. 完成品だけ持っていくようなイメージ
   3. `AS builder` をつけると最終イメージとは別のステージが定義できる
   4. `COPY --from=builder 元 先` でbuilderステージから別のステージへコピーできる
2. 実行用のライブラリを入れる必要がある
   1. ldd /opt/php/8.6.0/bin/php
   2. dpkg -S /usr/lib/aarch64-linux-gnu/libxml2.so.16
   3. みたいな感じでパッケージを探していく
   4. めんどくさいのでこう
```
ldd /opt/php/8.6.0/bin/php \
  | awk '/=>/ {print $3}' \
  | xargs -n1 realpath \
  | xargs dpkg -S \
  | cut -d: -f1 \
  | sort -u
```
3. 探したやつをインストールするコマンドをかく
4. 他
   1. iniファイルはあらかじめビルダーステージで作成しておくとらく
   2. 変数は頭で定義しておくと、共通で使える
      1. ただし、各ステージで変数を宣言する必要がある
5. テスト
   1. docker build -t php-building:8.6.0-multi .
   2. docker run --rm php-building:8.6.0-multi php --ini
      1. -> php.ini が読み込まれているか
   3. docker run --rm php-building:8.6.0-multi php -m
      1. -> 拡張が1段のときと同じか
   4. docker images php-building
      1. -> 1段のものとサイズを比べる
   5. サイズ結構違った。面白い。
      1. php-building:8.6.0-multi   ed1db8775ebf        562MB          140MB
      2. php-building:latest        bd7c7a88f0c7       2.13GB          495MB    U   

## やったこと　-コンテナの権限編-
### コマンドを試す
いきなりドッカーに書き始めると調べるのとかめんどくさそうなので、コンテナの中で権限、ユーザーを試し運転する
1. php-fpm＋nginxでリクエストを捌けるようにするのが目標
2. とりあえずユーザーを設定するとことから
3. コマンド
   1. whoami && id
      1. root
      2. uid=0(root) gid=0(root) groups=0(root)
      3.危険なので適切なユーザーをデフォルトにしたい 
   2. 他のユーザーとファイルの権限周りを見てみよう
      1. getent passwd | grep www
         1. www-data:x:33:33:www-data:/var/www:/usr/sbin/nologin
         2. これがちょうど良いか？
      2. id www-data
         1. uid=33(www-data) gid=33(www-data) groups=33(www-data)
      3. ls -l /var/www/html && ls -ld /opt/php/8.6.0
         1. total 4
         2. -rw-r--r-- 1 root root 17 Dec  9 14:36 index.php
            1. www-dataは読むことはできる
         3. drwxr-xr-x 1 root root 4096 Dec  9 14:36 /opt/php/8.6.0
            1. www-dataは実行はできる
   3. www-dataで確認してみる
      1. su -s /bin/bash www-data -c "whoami"
         1. www-data
      2. su -s /bin/bash www-data -c "php -v"
         1. bash: line 1: php: command not found
            1. ユーザーが変わって、パスがリセットされてるから
            2. su -s /bin/bash www-data -c 'echo $PATH'
      3. su -s /bin/bash www-data -c "/opt/php/8.6.0/bin/php -v"
         1. フルパスで指定してやればちゃんとバージョンが表示された。権限で設定してある通りのことが確認できた。
      4. su -s /bin/bash www-data -c "/opt/php/8.6.0/bin/php -S 0.0.0.0:8000 -t /var/www/html"
         1. 起動した！
      5. su -s /bin/bash www-data -c "touch /var/www/html/test.txt"
         1. touch: cannot touch '/var/www/html/test.txt': Permission denied
         2. ls -ld /var/www/html 
            1. drwxr-xr-x 2 root root 4096 Dec  9 14:36 /var/www/html
            2. 書込み権限がないので拒否される
   4. 自分でユーザーをつくるなら
      1. groupadd --system app　-> app のグループを作る
         1. cat /etc/group -> 確認
      2. useradd --system --gid app --no-create-home --shell /usr/sbin/nologin app
         1. ユーザーを追加する(システム)
         2. グループはさっき作ったapp
         3. 必要ないのでhomeディレクトリを作成しない
         4. ログインできないようにするために、ログインシェルはnologinを使う
         5. ユーザー名はapp
      3. 確認
         1. cat /etc/passwd
         2. getent passwd app
            1. app:x:999:999::/home/app:/usr/sbin/nologin
               1. homeディレクトリは作らないのに/home/appがあるのは仮置きらしい
         3. id app
            1. uid=999(app) gid=999(app) groups=999(app)
         4. 比較(www-dataとroot)
            1. getent passwd root www-data app
               1. root:x:0:0:root:/root:/bin/bash
               2. www-data:x:33:33:www-data:/var/www:/usr/sbin/nologin
               3. app:x:999:999::/home/app:/usr/sbin/nologin

### Dockerファイルに記述する
1. RUNにIDを999で指定して記載()
   1. groupadd --system --gid 999 app
   2. useradd --system --uid 999 --gid app --no-create-home --shell /usr/sbin/nologin app
   3. 単にwww-dataでも良かったけど、linuxの知識が乏しいことを痛感したので作る方でやる
2. USERを指定する
   1. USER app
   2. タイミングを間違えるとRUNコマンドの実行がUSERになるので注意する
3. 確認 
   1. docker run --rm php-building:8.6.0-multi whoami 
      1. app
   2. docker run --rm php-building:8.6.0-multi id
      1. uid=999(app) gid=999(app) groups=999(app)
   3. 動いているユーザー
      1. phpinfo() -> HOME /home/appになってた
      2. docker ps
      3. docker top {動いているコンテナのid}
         1. uid が999になっている！

## php-fpmとnginxを設定する
1. php-fpmを動かすために設定ファイルを作成する必要があるよ
   1. php.iniみたいな感じ
   2. php-fpm.conf：fpm全体の設定
   3. php-fpm.d/www.conf：web用のファイル(wwwは慣習によるものか)
      1. 設定すれば別にappでもいい。はず。
2. 調べる[コンテナの中]
   1. ls /opt/php/8.6.0/etc
      1. php-fpm.conf.default  php-fpm.d  php.ini
         1. 雛形発見
   2. ls /opt/php/8.6.0/etc/php-fpm.d
      1. www.conf.default
         1. 雛形発見
   3. makeの時点では、hoge.cong.defaultが雛形として作成される
   4. grep -n include php-fpm.conf.default
      1. 142:include=/opt/php/8.6.0/etc/php-fpm.d/*.conf
         1. .confファイル全部読み込むよ
   5. grep -nE '^(user|group|listen) ' php-fpm.d/www.conf.default
      1. 28:user = nobody
      2. 29:group = nobody
      3. 41:listen = 127.0.0.1:9000
         1. ユーザー誰でもない&自分自身からのアクセス
            1. 安全のためにデフォルトだとこの設定？
   6. grep -n '^\[' /opt/php/8.6.0/etc/php-fpm.d/www.conf.default
      1. 4:[www]
         1. www.conf読み込むよってこと
3. 設定ファイルを作成しよう
   1. 今回は、現場の？やり方に則ってファイルをコンテナの外からファイル COPYする方法を採用
      1. ドッカーファイルないで書き換えるでもいいかもだけど、差分が追いづらそうだったりするので却下。どうせなら他でやり慣れてる方がいいのもある
   2. とりあえず、*.defaultをPC側にコピーしとく。
      1. docker create --name tmp php-building:8.6.0-multi 
      2. docker cp tmp:/opt/php/8.6.0/etc ./php-fpm-etc
      3. docker rm tmp
   3. 各ファイル作成の責務
      1. php-fpm.conf
         1. -> dockerfile内で.defaultをcopyする
      2. php-fpm.d/www.conf
         1. -> dockerfile内で.defaultをcopyする
      3. php-fpm.d/zz-app.conf
         1. PC側（php-building/php-fpm/）で自分で作成して、COPYでコンテナに配置する
   4. 上書き用設定ファイルを記述する
      1. [www]の設定
      2. ポートを9000
      3. ユーザーとグループをappにする
   5. php-fpm関連をドッカーファイルに記載する
      1. RUN cp /opt/php/${PHP_VERSION}/etc/php-fpm.conf.default /opt/php/${PHP_VERSION}/etc/php-fpm.conf
      2. RUN cp /opt/php/${PHP_VERSION}/etc/php-fpm.d/www.conf.default /opt/php/${PHP_VERSION}/etc/php-fpm.d/www.conf
         1. これだけだと動かなかったのでphp-fpmのパスをenvに追加
            1. ENV PATH="/opt/php/${PHP_VERSION}/bin:/opt/php/${PHP_VERSION}/sbin:${PATH}"
      3. COPY ./php-fpm/php-fpm.d/zz-app.conf /opt/php/${PHP_VERSION}/etc/php-fpm.d/zz-app.conf
      4. 待ち受けは9000にしたので合わせる
         1. EXPOSE 9000
      5. コマンドをphp-fpmの表側で動くオプションで準備。裏側で動くモードだとドッカーのコンテナが終了しちゃうので
         1. CMD ["php-fpm", "-F"]
      6. phpinfo()を単体で見れなくなったので、
         1. docker run --rm php-building:8.6.0-multi
            1. → "ready to handle connections" と表示されれば起動OK
   6. php-fpm起動してみる
      1. docker run --rm php-building:8.6.0-multi php-fpm -t
         1. [21-Dec-2026 15:52:17] ERROR: failed to open error_log (/opt/php/8.6.0/var/log/php-fpm.log): Permission denied (13)
         2. [21-Dec-2026 15:52:17] ERROR: failed to post process the configuration
         3. [21-Dec-2026 15:52:17] ERROR: FPM initialization failed
            1. 権限ない？？
      2. 色々あるらしいが、[global]でログを「標準エラー出力」に出す方法でやってみる
         1. error_log = /proc/self/fd/2
         2. もう一個の方はコンテナ作成時にappに権限を渡すやり方
   7. 再起動する
      1. docker build -t php-building:8.6.0-multi .  
      2. docker run --rm php-building:8.6.0-multi php-fpm -t
         1. [21-Dec-2026 16:05:22] NOTICE: configuration file /opt/php/8.6.0/etc/php-fpm.conf test is successful
            1. エラー解決した
      3. docker run --rm php-building:8.6.0-multi
         1. [21-Dec-2026 16:09:09] NOTICE: [pool www] 'user' directive is ignored when FPM is not running as root
         2. [21-Dec-2026 16:09:09] NOTICE: [pool www] 'group' directive is ignored when FPM is not running as root
         3. [21-Dec-2026 16:09:09] NOTICE: fpm is running, pid 1
         4. [21-Dec-2026 16:09:09] NOTICE: ready to handle connections
      4. docker run --rm php-building:8.6.0-multi
         1. [21-Dec-2026 16:09:09] NOTICE: [pool www] 'user' directive is ignored when FPM is not running as root
         2. [21-Dec-2026 16:09:09] NOTICE: [pool www] 'group' directive is ignored when FPM is not running as root
         3. [21-Dec-2026 16:09:09] NOTICE: fpm is running, pid 1
         4. [21-Dec-2026 16:09:09] NOTICE: ready to handle connections
            1. 起動できた！
            2. rootじゃなくてappで起動してるから、ignoredのNOTICEが出てるけど特に問題はなし
            3. appだから指定したzz-appで設定したユーザーとグループは上書きできないよって言ってる。今回は元々appなのでこのままでOK
