> Forge 切替時の接続、Bedrock 停止、バックアップと Paper 復旧は [Forge 運用](../minecraft/README.md#forge-1201-切替) を参照してください。以下の Paper / Bedrock の説明は復旧時の旧構成を含みます。

# Docker Swarm production deployment

この構成は次の3スタックをデプロイします。

- `app`: Discord Bot、Velocity、Paper
- `system`: MariaDB、Fluent Bit、mc-monitor、cAdvisor、nginx
- `infra`: Portainer Server/Agent、Cloudflare Tunnel

外部へpublishするサービスは`system_nginx`だけです。PortainerはCloudflare
Tunnel経由、MariaDB・監視エンドポイント・Minecraftバックエンドは暗号化
overlay network内だけで通信します。

UbuntuにはDocker Engine 25以降とCompose pluginを導入してください。cAdvisorの
現行版は古いDocker Engineをサポートしません。MinecraftバックエンドはVelocity
modern forwardingを利用するためPaper 26.2（Java 25）を既定にしています。

採用バージョンと確認先は[versions.md](versions.md)を参照してください。
Minecraftの移行・専用DB作成・対応版待機・実機確認は
[Minecraft運用](../minecraft/README.md)に記載しています。
初回はsystemを先に更新してLuckPerms DBを準備してからappを更新してください。

## 1. Swarmノード

Swarmのmanagerは障害許容が必要なら奇数台（通常3台）にします。複数VPS間の
Swarm制御・データ通信はWireGuardなどのprivate interfaceへ固定してください。

```bash
docker swarm init \
  --advertise-addr <WG_MANAGER_IP> \
  --data-path-addr <WG_MANAGER_IP>
```

join時も`--advertise-addr <WG_NODE_IP> --data-path-addr <WG_NODE_IP>`を指定します。
ノード間ではprivate interfaceに限り、manager向け`2377/tcp`、全ノード間の
`7946/tcp`、`7946/udp`、`4789/udp`を許可します。

配置先を明示します。`<NODE>`は`docker node ls`に表示される名前です。

```bash
docker node update --label-add edge=true <EDGE_NODE_1>
docker node update --label-add edge=true <EDGE_NODE_2>
docker node update --label-add cloudflare-tunnel=true <EDGE_NODE_1>
docker node update --label-add cloudflare-tunnel=true <EDGE_NODE_2>
docker node update --label-add portainer-data=true <MANAGER_NODE>
docker node update --label-add database-data=true <DATABASE_NODE>
docker node update --label-add minecraft-data=true <MINECRAFT_NODE>
```

nginxとcloudflaredは該当ラベルの全ノードで動作します。Portainer、MariaDB、
Minecraftはローカルvolumeを使うためラベルで1ノードへ固定しています。これらを
自動フェイルオーバーさせるには、別途レプリケーション対応ストレージ、DB
レプリケーション、バックアップと復旧手順が必要です。

## 2. Swarm secrets

manager上で一度だけ作成します。値をコマンドライン引数へ直接書かないでください。

```bash
openssl rand -base64 48 | docker secret create mariadb_root_password -
openssl rand -base64 48 | docker secret create mariadb_app_password -
openssl rand -base64 48 | docker secret create luckperms_db_password -
openssl rand -hex 32 | docker secret create forwarding_secret -
# Existing Floodgate private key; do not generate a replacement key here.
docker secret create floodgate_key /secure/path/floodgate-key.pem
openssl rand -base64 32 | docker secret create rcon_password -
openssl rand -base64 32 | docker secret create minecraft_proxy_rcon_password -
docker secret create cloudflare_tunnel_token /secure/path/cloudflare-tunnel-token
```

`floodgate_key`には、現在Velocity側Floodgateが使用している`key.pem`を指定します。Velocity/Paperで同一鍵を使用するため、新しいランダム値を生成しないでください。鍵ファイルはrepositoryへ保存しません。

`minecraft_proxy_rcon_password`はVelocity Proxy専用であり、Paperの
`rcon_password`と共有しません。Proxy RCONはコンテナ内のTCP 25575だけで有効化し、
ホスト、Swarm ingress、nginxへは公開しません。Proxy起動後はホストから次のように
管理コマンドを実行できます。

```bash
docker exec <minecraft-proxy-container> rcon-cli "geyser dump"
```

`cloudflare_tunnel_token`はremote-managed Tunnelのtokenです。Cloudflare
DashboardでPortainer用Public Hostnameを作り、originを
`https://portainer-host:9443`にします。Portainerの自己署名証明書を使う場合は
origin側だけ`noTLSVerify`を有効にし、Public HostnameにはCloudflare Accessの
認証ポリシーを必ず設定します。Portainerの`9443`と`8000`はホストにpublish
されません。

## 3. TLS証明書

証明書はCloudflare DNS-01でmanager上のCertbotコンテナが取得します。Certbotへ
Docker socketを渡さず、ホスト側スクリプトだけがversion付きSwarm secretを作成し、
nginxを1タスクずつ更新します。

Cloudflare API tokenは対象zoneに限定し、権限は`Zone:DNS:Edit`と読み取りに必要な
最小権限だけにします。Tunnel tokenとは別のtokenです。

```bash
sudo install -d -m 0700 /etc/swarm /var/lib/swarm-certbot
sudo install -m 0600 /secure/path/cloudflare-dns-token \
  /etc/swarm/cloudflare-dns-token
sudoedit /etc/swarm/certbot.env
```

`/etc/swarm/certbot.env`の例:

```dotenv
CERTBOT_EMAIL=admin@example.com
CERTBOT_CERT_NAME=feato.jp
CERTBOT_DOMAINS=feato.jp,*.feato.jp
CLOUDFLARE_API_TOKEN_FILE=/etc/swarm/cloudflare-dns-token
CERTBOT_STATE_DIR=/var/lib/swarm-certbot
TLS_STATE_FILE=/var/lib/swarm-certbot/swarm-secrets.env
TLS_SECRET_PREFIX=feato_tls
NGINX_SERVICE=system_nginx
```

systemd unitの`ExecStart`にあるrepository pathが実際の配置先と異なる場合は先に
修正してください。

```bash
sudo cp deploys/system/systemd/swarm-certbot-renew.* /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl start swarm-certbot-renew.service
sudo systemctl enable --now swarm-certbot-renew.timer
```

初回実行で`/var/lib/swarm-certbot/swarm-secrets.env`に現在のTLS secret名が保存
されます。timerは毎日確認しますが、証明書内容が変わらなければnginx更新も新規
secret作成もしません。旧secretはロールバック用に自動削除しません。

## 4. 環境変数とデプロイ

既存の`.env`をmanagerだけに配置し、最低でもスクリプトが検査する
変数を設定します。repositoryの絶対パスは全ての`minecraft-data`ノードで同じに
してください。外部アセットを別の場所へ置く場合は`MINECRAFT_ASSET_ROOT`を設定
します。

```bash
# 既定では公式GraalVMイメージを使用（自前ビルド不要）
sudo -E TLS_STATE_FILE=/var/lib/swarm-certbot/swarm-secrets.env \
  ./script/deploy_swarm.sh
```

スクリプトは4つの暗号化overlay networkを必要時に作成し、`infra`、`app`、
`system`の順で更新します。初回構築時は、上記のとおりLuckPerms DBを準備してから
`app`を更新してください。

### SFSのDBマイグレーションと正式版固定

SFSのmainタグから正式Bot・Migrationイメージを自動解決します。通常はイメージ指定とバックアップ保存先の.env設定は不要です。
[専用運用手順](sfs-migration.md)に従ってDBを準備してください。
通常のdeploy_swarm.shはStack更新前にスキーマのplanを実行し、差分があれば
Bot停止・バックアップ・全生成DDLの自動apply・verifyを行います。失敗時は停止します。
導入前にSFS側の正式公開、DB権限、Secretを揃える必要があります。
初回のMariaDB準備は先行して行います。Portainerの直接更新ではこのゲートは実行されません。

### メトリクス使用量

Grafana Cloudのactive seriesとDPMを抑えるため、Fluent Bitのメトリクス取得間隔は
既定で2分です。変更する場合は`.env`の`METRICS_SCRAPE_INTERVAL`を指定します。
cAdvisorはコンテナのCPU、メモリ、ネットワーク、OOMに限定し、node exporterも
基本的なホストメトリクスだけを収集します。

Grafana Exploreでは次のInstant queryで系列数の多いメトリクスを確認できます。

```promql
topk(20, count by (__name__) ({__name__=~".+"}))
```

ホストメトリクスは独立したnode_exporterサービスではなく、各ノードのFluent Bitの
`node_exporter_metrics`入力からGrafana Cloudへremote writeします。
`monitor="node"`、`job="node-exporter"`、`instance="<Swarmノード名>"`を付けます。
ノード名はComposeの`HOST_NODE_NAME: "{{.Node.Hostname}}"`をSwarmが展開し、
Fluent Bitの出力で付与します。コンテナ再作成でも同じノードの系列を維持します。

デプロイ後は2分の収集間隔を数回待ち、Exploreで次を確認してください。

```promql
count by (job, instance) (node_memory_MemTotal_bytes{monitor="node"})
node_memory_MemAvailable_bytes{monitor="node"}
rate(node_cpu_seconds_total{monitor="node",mode="idle"}[10m])
node_filesystem_avail_bytes{monitor="node",mountpoint="/"}
```

系列があってパネルだけ空の場合は、ダッシュボードのjob選択を`node-exporter`、
instance選択を対象ノード名へ合わせます。既存のコンテナ名の系列は過去データとして残ります。
系列自体がなければ`docker service logs --since 10m system_fluent-bit`で
node入力の初期化・収集エラーとremote writeの接続エラー・HTTP応答を確認します。
ログを共有する前に秘密値を除いてください。ローカル検証だけではCloud側の
認証・受信や既存ダッシュボードの全パネルの動作を確認したことにはなりません。

### Minecraftのメモリ予算

Paperの最大ヒープを6Gから8Gへ、コンテナ上限を7Gから9Gへ増やしています。
初期ヒープは1G、Velocityはヒープ1G・コンテナ上限2Gです。
最大ヒープは常時使用量ではなく上限です。Paperのヒープ外領域用に1Gを残し、
両サービスの更新は`stop-first`で旧・新タスクの同時実行を避けます。

ホスト11.7GB・実測最大5.58GBに2GBを足す単純計算では約4.1GBの余裕がありますが、
今後の負荷やヒープ外使用量を保証する値ではありません。全サービスのコンテナ上限を
同時に使えばホスト容量を超え得るため、デプロイ前・起動中・起動後にホストの
利用可能メモリ、コンテナ使用量、OOMの有無を確認してください。
PaperのJVM引数が`-Xms1G`・`-Xmx8G`、コンテナ上限が9GiBになったことも確認します。
余裕が不足する場合はPaperの`MEMORY`と`MAX_MEMORY`を6G、コンテナ上限を7Gへ戻して
再デプロイします。Volumeのデータはこの設定変更の対象ではありません。

## 5. DNSとファイアウォール

- `api.feato.jp`と`dynmap.feato.jp`（squaremap。互換性のため既存ホスト名を維持）はCloudflare Proxyを有効化
- Minecraft Java/Bedrock用の`minecraft.feato.jp`はDNS Only
- `minecraft.feato.jp`はedgeノードIPへ向け、必要ならJava用SRVも設定

Cloudflare通常ProxyはMinecraft TCP/UDPを中継しません（Spectrumを契約する場合を
除く）ので、ゲーム用hostnameをWeb用hostnameと分けます。

nginxのpublishはSwarm routing meshではなく`mode: host`です。そのため
`edge=true`でnginxタスクが動くノードだけが次をlistenします。

- `80/tcp`、`443/tcp`
- `25565/tcp`
- `19132/tcp`
- `19132/udp`

UFWだけではDockerのpublish規則を十分に制御できないため、この構成でも
`ufw-docker`または同等の`DOCKER-USER`ルールが必要です。80/443は可能なら
Cloudflareの公開IP rangeだけを許可し、Minecraftポートは利用方針に沿って制限
してください。`ports:`を持たない他サービスのために追加の許可規則を作る必要は
ありません。Xserver側のパケットフィルターも同じallowlistに揃えます。

## 6. 確認

```bash
docker stack services app
docker stack services system
docker stack services infra
docker service ps system_nginx
docker service logs --since 10m system_nginx
docker service logs --since 10m infra_cloudflared
systemctl list-timers swarm-certbot-renew.timer
```

2台以上のedgeノードで、片方を`docker node update --availability drain <NODE>`に
してもHTTPSが応答することを本番公開前に確認してください。

### Forge JVM 監視

Forge の Agent と既存 global `system_fluent-bit` は暗号化外部 overlay `forge-jvm-monitoring-network` を共有する。`deploy_swarm.sh` は stack より先にネットワークを作成し、`minecraft-data=true` のノードから JVM 収集ノードを一つ選ぶ。1台の場合は自動選択し、複数の場合は `FORGE_JVM_SCRAPE_NODE_ID` に完全な node ID を指定する。Swarm templated config を `CONFIG_VERSION` で管理し、選択ノードの Fluent Bit だけが JVM を Scrape する。他ノードも従来の収集を継続する。新規ネットワークは attachable にしない。既存の同名ネットワークがある場合、スクリプトは設定を変更しないため、事前に overlay・暗号化・接続先を確認する。9404 は host/ingress に公開しない。Forge は Fluent Bit の DNS と経路から専用ネットワークの IP を特定して bind する。特定できない場合は JMX Agent を無効にして起動を続行し、引数を安全に修正できない場合は起動を中止する。手順、Grafana 確認、容量とロールバックは [Forge 性能運用](../minecraft/forge/PERFORMANCE.md#forge-jvm-監視) を参照。隔離単一ノード Swarm の仮サーバーでは overlay DNS とネットワーク別到達性を確認した。実 Forge、複数ノード、Grafana Cloud 受信は未確認。


### DockerコンテナイベントのDiscord通知

各ノードの既存global Fluent Bit 5.2.0が `docker_events` でローカルのDocker Engineに接続し、
コンテナイベントの通知は重要度にかかわらず既存の `ERROR_WEBHOOK_URL` に統一します。
Minecraftログの通常通知は引き続き `NOTIFY_WEBHOOK_URL`、エラー通知は `ERROR_WEBHOOK_URL` を使用します。
追加コンテナ、公開ポート、Webhook、Volumeは不要です。
`/host/root/run/docker.sock` は既存のホストルートmount経由で参照します。
全ノードで当該パスのsocketが見え、Fluent Bitの実行ユーザーが接続可能であることを
本番デプロイ前に確認してください。接続できない場合は入力初期化が失敗し既存ログ収集にも
影響し得るため、適用しないでください。rootのread-only mountはDocker APIの書込み権限を
制限しません。今回新規socket mountは追加していませんが、既存権限のリスクは残ります。

通知はサービス名（非Swarmはコンテナ名）、ノード名、コンテナID先頭12桁、イベント時刻（JST）、
APP_MODEを共通表示します。終了はexitCodeと直前5分のOOM・killシグナル、観測したhealth状態を
組み合わせます。Exit 137だけではOOMと断定しません。SIGTERM/SIGKILLの順は停止タイムアウトの
可能性であり、管理者操作・更新・再配置を厳密に区別するものではありません。OOM発生そのものと
終了は別イベントなので、即時OOM通知と終了理由付き通知の双方が届くことがあります。
healthy（初回を含む）・unhealthyの状態変化も通知します。

再起動ループは同一ノード内でサービスID＋スロット（GlobalはノードID相当）、または
非Swarm・識別不能時はコンテナID単位で、直近5分の異常終了3回かつその間にstartを観測した
場合に検知します。検知後は通常のstartと異常終了の個別通知を抑え、異常終了イベントを
受けた時点で前回のループ通知から5分以上なら継続通知します。OOM、OOM後の終了、
health状態変化は個別通知を維持します。正常終了や異常終了が5分以上途絶えた後の
次のイベントでループ状態を解除しますが、復旧通知・定期タイマー・タスク稼働確認は行いません。
ノードをまたぐ再配置、Fluent Bit再起動、イベント欠落、コンテナ生成前のタスク失敗、正常終了の
再起動ループはこの判定では保証しません。状態はメモリ内で各2048件・非活動24時間を上限とします。

5.2.0のdocker_eventsは任意サイズのsocket readを1レコードとして出力するため、
生の受信データをLuaで改行単位に復元し、JSON parserを後段に置きます。最大1 MiBを
超える未完行は破棄します。プラグインは接続直後の受信データを破棄する実装で、
再接続時のイベント再生や完全な取りこぼし防止はできません。再接続は5秒間隔で
最大720回（約1時間）、入力・rewrite emitterはfilesystem bufferingを使います。
HTTP出力は既存の5回retryとTLS検証を維持します。Lokiへの新規イベント保存は今回行いません。
監視ノードやDocker daemon自体の停止は既存Grafana Cloudで補完してください。

適用前の検証:
- `lua fluentbit/test-docker-events.lua` で分類・分割・通知・ループのfixtureを確認。
- 対象イメージで設定のdry-run、実際のsocket接続と連続イベントの収集を検証する。
- 隔離環境で正常終了、非0終了、SIGTERM、OOM、health状態変化、異なるレプリカ、
  Swarmタスクの再作成を試し、通知先・識別情報・3回閾値・通知抑制を確認する。
- 既存Minecraftログ通知とGrafanaへのログ・メトリクス送信が継続することを確認する。
- 適用後は `docker service logs --since 10m system_fluent-bit` で入力初期化・再接続・HTTP出力
  エラーを確認する。Webhookの秘密値を共有しない。問題時は変更前のConfig/Composeへ戻す。

静的な設定・Lua実装とfixtureの追加であり、実際のSwarm・Discordへの通知は未検証です。
