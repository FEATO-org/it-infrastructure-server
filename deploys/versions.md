# Swarm コンテナイメージ更新（2026-11-25）

事前調査基準は 2026-11-25 22:44 JST（13:44 UTC）。同日23時台の実装時も公式情報を再照合した。表の時刻は2026年の UTC。正式リリースと対象 Digest のレジストリ公開がともに120時間以上前であることを確認した。基準時点で最も新しい採用イメージの公開から約155時間53分が経過していた。Docker Hub は `tag_last_pushed`、GHCR は対象パッケージの公開日時を使用した。全採用イメージの公式 Index は `linux/amd64` と `linux/arm64` を含む。

| 公式イメージとタグ | 更新前 → 更新後 | 正式リリース UTC | イメージ公開 UTC | Image Index Digest |
| --- | --- | --- | --- | --- |
| [portainer/portainer-ee:2.45.4](https://hub.docker.com/r/portainer/portainer-ee/tags?name=2.45.4) | 2.45.1 → 2.45.4 LTS | [11-18 20:13:36](https://github.com/portainer/portainer/releases/tag/2.45.4) | 11-18 20:20:33 | `sha256:273e2d4ca3394c20cc6b2e2f3696ebe7dd4f6bb98e7fc15f1d8ba90d8476dae4` |
| [portainer/agent:2.45.4](https://hub.docker.com/r/portainer/agent/tags?name=2.45.4) | 2.45.1 → 2.45.4 LTS | [11-18 20:13:36](https://github.com/portainer/portainer/releases/tag/2.45.4) | 11-18 20:20:21 | `sha256:481254e877ca278b8d6e4ffd37e352ee221fbf712dfb4635edf93c6378ae8c35` |
| [cloudflare/cloudflared:2026.11.1](https://hub.docker.com/r/cloudflare/cloudflared/tags?name=2026.11.1) | 2026.9.1 → 2026.11.1 | [11-17 15:11:01](https://github.com/cloudflare/cloudflared/releases/tag/2026.11.1) | 11-17 15:20:48 | `sha256:e613aadbc2d9511785d2e67a86b0c8ac18dd63a3f9af0d06faf04cbfdcb35f2d` |
| `cr.fluentbit.io/fluent/fluent-bit:5.2.0` | 5.1.2 → 5.2.0 | [11-09 04:04:12](https://github.com/fluent/fluent-bit/releases/tag/v5.2.0) | [11-17 18:54:10](https://hub.docker.com/r/fluent/fluent-bit/tags?name=5.2.0) | `sha256:e2718c47aaab7d99587fdffe78818549bdd09dee5e30a9199d2ff3da6e2c7628` |
| [ghcr.io/google/cadvisor:v0.61.1](https://github.com/orgs/google/packages/container/cadvisor/1592560693?tag=v0.61.1) | v0.60.5 → v0.61.1 | [11-18 20:46:56](https://github.com/google/cadvisor/releases/tag/v0.61.1) | 11-18 21:00:51 | `sha256:4929b70e82079d001d0028b85d6a4dd25ad4666b719455c9542b983489963916` |
| [nginx:1.30.7](https://hub.docker.com/_/nginx/tags?name=1.30.7) | 1.30.5 → 1.30.7 Stable | [11-18 15:56:40](https://github.com/nginx/nginx/releases/tag/release-1.30.7) | 11-19 01:50:51 | `sha256:7fad6c0dff97965adbddf28027d934b111fc0221a554315dc274712f3fba24d3` |
| [certbot/dns-cloudflare:v5.10.0](https://hub.docker.com/r/certbot/dns-cloudflare/tags?name=v5.10.0) | v5.8.0 → v5.10.0 | [11-10 23:27:52](https://github.com/certbot/certbot/releases/tag/v5.10.0) | 11-10 23:04:14 | `sha256:6d5e1e84f687ce81786c97cbeccb9dda94d86bbb29a81dbb85527bd68008d77d` |
| [itzg/mc-monitor:0.18.1](https://hub.docker.com/r/itzg/mc-monitor/tags?name=0.18.1) | 0.17.1 → 0.18.1 | [09-19 12:48:56](https://github.com/itzg/mc-monitor/releases/tag/0.18.1) | 09-19 12:50:14 | `sha256:6e38245c074f5d15e28131657f48b41eaaac08d18a24131c545cc607345f92bb` |

cloudflared 2026.11.2（リリース 11-23 13:10:20、イメージ 11-23 13:18:34）、Fluent Bit 5.2.1（11-25 02:19:15、11-24 17:26:04）、nginx 1.30.8（11-23 15:37:37、11-25 10:50:46）は120時間未満のため直前の安定版を採用した。Fluent Bit は Docker Hub と公式 `cr.fluentbit.io` で同一 Digest を確認した。上流が同一バージョンのイメージを再ビルドするため、検証した Index を Compose に固定した。

## 互換性と適用・復旧

- **Portainer** は Server EE と Agent を同一の LTS 版に揃える。2.45.4 はアクセス権のないネットワークへの接続、他環境のスタック情報の列挙、`use_api_socket` による制限回避、GitOps 接続テスト権限を修正する。非管理者による共有ネットワークを使うスタックの手動・自動更新と GitOps 接続テストは、必要な権限を事前に確認する。kubectl shell の新規イメージから `curl` が削除された。既存の Swarm Agent 接続方式、ライセンスと Tunnel 経路は既存構成を使用する。公式検証表は Docker Engine 28.5.1 / 29.10.0。適用前に対象ノードの実版を照合し、`portainer_data` をバックアップする。起動時に DB 更新があり得る。復旧時は Server と Agent をともに 2.45.1 へ戻し、必要に応じ更新前の DB または Volume を復元する。[対応表](https://docs.portainer.io/start/requirements-and-prerequisites) · [Swarm 更新](https://docs.portainer.io/start/upgrade/swarm) · [DB 復旧](https://docs.portainer.io/faqs/upgrading/how-can-i-roll-back-to-a-previous-version-of-portainer)
- **cloudflared** は Access のパス照合とメトリクスのデバッグエンドポイントを強化し、HTTP/2 の同時ストリームの回帰を修正した。2026.11.1 の HTTP/2 フォールバック修正は Quick Tunnel 向け。TCP のみの経路で QUIC を試行し続ける 2026.11.0 の報告があるため、既存の自動選択で各 Tunnel タスクの QUIC/HTTP/2 登録と Access 経由の到達を確認する。タスク配置、Token Secret、Public Hostname と Access の設定は既存のものを使う。永続 Volume はない。障害時は同じ Secret で 2026.9.1 に戻す。2026.11.2 の `x/net` と `x/crypto` 更新は今回の版に含まれない。[変更履歴](https://github.com/cloudflare/cloudflared/blob/2026.11.1/RELEASE_NOTES) · [TCP のみの経路の報告](https://github.com/cloudflare/cloudflared/issues/1798) · [2026.11.2 の変更履歴](https://github.com/cloudflare/cloudflared/blob/2026.11.2/RELEASE_NOTES)
- **Fluent Bit** 5.2.0 は Tail の復旧、ファイルバッファと出力の再試行・待機、HTTP/TLS 処理を改善する。既存 Classic 設定、Docker Parser、Discord Lua、3つの Prometheus scrape（選択ノードの Forge JVM を含む）、Node Exporter、Remote Write の指定を維持する。上流の Forward 出力と Prometheus Remote Write **入力**のアドバイザリに該当するプラグインは現行パイプラインで使っていない。適用前に各ノードの `fluent_bit_state` を一貫した状態で退避する。旧版と新しいチャンクの相互互換性は未確認。障害時は 5.1.2 に戻し、必要に応じ更新前の状態を復元する。復元区間の欠落・重複と送信先の系列数を確認する。[5.2.0 リリースノート](https://fluentbit.io/announcements/v5.2.0/) · [セキュリティ情報](https://github.com/fluent/fluent-bit/security)
- **cAdvisor** は cgroups ライブラリ更新とキャッシュ・メモリ統計の変更を含む。公式差分で Docker クライアント実装と Prometheus エクスポーターの名前・ラベル定義に変更は見つからなかった。既存の Docker 限定フラグ、CPU/メモリ/ネットワーク/OOM の範囲、マウント・権限を使用する。適用前に Docker Engine 25 以降という運用前提と各ノードの cgroups/ストレージドライバーを照合し、適用直後に Fluent Bit 側で4分類の実系列を確認する。永続データの書き込みは設定していない。障害時は v0.60.5 に戻す。[公式差分](https://github.com/google/cadvisor/compare/v0.60.5...v0.61.1)
- **nginx** 1.30.6/1.30.7 は resolver、HTTP/2、HTTP/3、TLS 1.3 などの脆弱性を修正する。1.30.8 で修正された CVE-2026-132779 はバイナリに残る。成立条件の `ssl_early_data` は追跡設定に指定がなく公式既定値は `off` のため、現行設定では該当機能が無効。HTTP/TLS、Docker DNS（`127.0.0.11`）と stream の Java TCP、Bedrock 用 TCP/UDP 定義は既存のものを使う。現行 Swarm は Bedrock のポートを公開していない。TLS Secret と永続データに移行処理はない。障害時はイメージを 1.30.5 に戻せるが、その版の修正済み CVE が再び残る。[上流セキュリティ情報](https://nginx.org/en/security_advisories.html) · [TLS early data の既定値](https://nginx.org/en/docs/http/ngx_http_ssl_module.html#ssl_early_data)
- **Certbot** 5.10.0 は無効な ARI 更新ウィンドウを拒否し、別経路の webroot の競合を修正する。Cloudflare DNS-01 プラグインと API Token の指定方式、`CERTBOT_IMAGE` の上書き、既存証明書を使用する `--keep-until-expiring`、Secret 切替、daily systemd timer を維持する。適用前に `/var/lib/swarm-certbot` を退避する。障害時は `CERTBOT_IMAGE=certbot/dns-cloudflare:v5.8.0` に戻し、必要に応じ状態ファイルと保存済み TLS Secret の組を復元する。[DNS Cloudflare 公式ドキュメント](https://certbot-dns-cloudflare.readthedocs.io/en/stable/) · [TLS 運用](README.md#3-tls証明書)
- **Minecraft Monitor** は 0.x 系列の最新 0.18.1。1.21.0 は別メジャーのため今回の対象外。0.18.0 の NetherNet 対応は既存 Java 監視を維持したまま未使用。0.18.1 は Prometheus exporter の SIGTERM 停止を改善する。永続 Volume はない。障害時は 0.17.1 に戻す。[0.18.0 リリース](https://github.com/itzg/mc-monitor/releases/tag/0.18.0) · [1.21.0 リリース](https://github.com/itzg/mc-monitor/releases/tag/1.21.0)

## 据え置き・保留

- **MariaDB 13.0.2** を継続。13.1.2 は異なるリリース系列で、正式リリースの 11-21 17:19:10 UTC から120時間未満。公式 Docker Hub の `13.1.2` は確認時点で取得先が 404。13.1.1 は RC。DB 移行と永続形式は系列移行を行う際の検証対象とする。[13.1.2](https://github.com/MariaDB/server/releases/tag/mariadb-13.1.2) · [公式イメージ](https://hub.docker.com/_/mariadb/tags?name=13.1)
- **SFS Discord Server** は従来どおり `main` タグから最新版を取得し、デプロイスクリプト内で正式CalVerとBot/Migrationのdigestを自動解決・固定する。両イメージ指定は任意。正式公開版・digestはSFS側PR #57のリリース後に確定する。詳細は [SFS DB移行](sfs-migration.md)。
- **Minecraft Proxy / Paper / Forge** は CVE-2026-114938 の修正済み Java とイメージの120時間条件を同時に満たす候補がないため保留。Velocity 4.3.1 build 45、Paper 26.2 と `replicas: 0`、Forge 1.20.1 / 47.4.28、Plugin・Mod・JVM と接続設定は現行を使用する。Java の確認結果を以下に記録する。[Adoptium の修正案内](https://adoptium.net/news/2026/11/temurin-november-2026-cspu-java4shell/) · [Oracle のアドバイザリ](https://www.oracle.com/security-alerts/cspunov2026.html#AppendixJAVA) · [Oracle GraalVM 25 の更新情報](https://docs.oracle.com/en/graalvm/jdk/25/docs/release-notes/)

| 対象 | 120時間経過済みの検証候補と Java 実測 | 新しい候補と判断 |
| --- | --- | --- |
| Proxy `itzg/mc-proxy:java25` | `2026.11.1-java25`、Eclipse Temurin HotSpot `25.0.5+8-LTS`、修正前 | `2026.11.2-java25` は Temurin `25.0.5.1+2-LTS`。イメージ公開 11-22 20:31:29 UTC、120時間未満 |
| Paper `itzg/minecraft-server:java25-graalvm` | `2026.11.0-java25-graalvm`、Oracle GraalVM `25.0.5.0.3+1-LTS-jvmci-b01`、修正前 | `2026.11.1-java25-graalvm` は Oracle GraalVM `25.0.5.1+4-LTS-jvmci-b01`。公開 11-23 14:17:38 UTC、120時間未満 |
| Forge `itzg/minecraft-server:java17`（既存 Digest 固定） | `2026.11.0-java17`、Eclipse Temurin HotSpot `17.0.15+6`。現行 Digest の arm64 も同じ修正前ビルド | `2026.11.1-java17` も Temurin `17.0.15+6` のまま。公開 11-23 14:11:09 UTC、120時間未満。Adoptium の修正版は `17.0.21.1+2` |

可変タグの Proxy / Paper は本番実行中の Digest と Java が未確認。公式レジストリで確認時にタグが指していた Index から実体を取得し、以下を確認した。どちらの Index も公開から120時間未満。Forge では修正前のランタイムが固定されている。修正版の公開から120時間経過後に、固定する候補の Java を再確認する。[Proxy リリース](https://github.com/itzg/docker-mc-proxy/releases) · [Server リリース](https://github.com/itzg/docker-minecraft-server/releases)

| 現行の可変タグ | 確認時のレジストリ公開 UTC | 確認時の Index Digest | 取得したイメージの Java |
| --- | --- | --- | --- |
| `itzg/mc-proxy:java25` | 11-24 20:08:04 | `sha256:21afbfa8d23e88ec92d78c9ab02011d78608c17decde1528eaba576e0ce73f5c` | Temurin `25.0.5.1+2-LTS` |
| `itzg/minecraft-server:java25-graalvm` | 11-21 14:22:00 | `sha256:ef78050eb75dd8cb038a56211098ef109890a099bce4152878d4bea15e95a555` | Oracle GraalVM `25.0.5.1+4.1`（JDK build `25.0.5.1+4-LTS-jvmci-b01`） |

## 検証結果

- Docker Desktop 29.9.3、Linux/amd64 コンテナで、採用8イメージの実体を取得。cAdvisor は Docker Desktop からの直接 pull が拒否されたため、公式 GHCR API で amd64 の全 blob を取得し、Index・Manifest・blob の SHA-256 を照合して隔離 Docker に読み込んだ。残る7イメージは Docker pull の Digest を公式 Index と照合した。
- Portainer EE 2.45.4 の新規一時データでの起動と終了コード 0、Agent の CLI、cloudflared 2026.11.1 のバージョンと `--token-file`、cAdvisor v0.61.1 のバージョンと既存 CLI フラグ、Certbot 5.10.0 と DNS Cloudflare プラグインの登録を確認した。Monitor 0.18.1 は隔離環境で Java 対象の `minecraft_status_healthy` 出力と終了コード 0 を確認した。
- nginx は一時自己署名証明書と追跡設定で `nginx -t`、stream/TLS モジュール、HTTP health、HTTPS 応答と終了コード 0 を確認。内部 Docker ネットワーク上の模擬バックエンドで DNS、HTTPS リバースプロキシ、Java TCP、Bedrock TCP/UDP、NetherNet UDP の双方向転送を確認した。Fluent Bit は追跡設定、Parser、Lua、レンダリング相当の Forge JVM include を使用し、`--dry-run` と空の一時状態での起動・停止を確認。Node Exporter の procfs/sysfs パスと Remote Write worker の初期化を確認した。
- 人工ログと一時 SQLite DB で Fluent Bit 5.1.2 → 5.2.0 → 5.1.2 の各切り替え後に Docker Tail の offset が引き継がれ、新規行の末尾まで進むことを確認した。実データのファイルバッファ再送と互換性は未確認。
- Compose 3スタックの `docker compose config --quiet` と `docker stack config`、`bash -n`、`git diff --check`、パッチノート検証と関連既存テスト51件が通過した。
- 本番の Engine・CPU、複数ノード Swarm の更新、Portainer 既存 DB/ライセンス移行と Agent 接続、実 Tunnel、cAdvisor の実 Docker コンテナ系列、Fluent Bit の本番状態と外部送信、実証明書の更新・Secret 切替、Minecraft のクライアント接続は未確認。本番適用前に対象ノードの CPU・Engine と旧版 Digest を控え、上記の状態退避と各サービスの確認を行う。cAdvisor は対象ノードから公式 GHCR を pull できることも事前に確認する。今回の作業は本番環境に接続していない。

> Forge の既存変更: SuperbWarfare Addon 1.0.1 (1580826:8793995) を共通 manifest から削除し、SBW 0.8.9.2 の新規ワールド向け地形破壊設定を追加。既存 Volume の手動適用、復旧と未検証事項は [手順](../minecraft/forge/modpack/README.md#superbwarfare-addon-削除と地形破壊設定) を参照。起動・ゲーム内動作・本番動作は未確認。

> 2026-12-02: Forge 1.20.1 の共通 manifest に Create: Power Loader 2.0.3 ([936020:6549987](https://www.curseforge.com/minecraft/mc-mods/create-power-loader/files/6549987)) を追加。クライアントにも同じ固定版が必要。必須依存は現行の Minecraft 1.20.1、Forge 47.4.28、Create 6.0.8 で充足することを公式 CDN の JAR で静的確認した。常時ロードするチャンクや稼働設備が増えるとサーバー負荷が上がり得る。Auto CurseForge 取得・起動・接続・ゲーム内・本番動作と負荷は未確認。[Modpack の導入情報](../minecraft/forge/modpack/README.md#create-power-loader-203) を参照。

> 2026-11-27: Forge 共通 manifest に Compact Machines 6.0.3 ([224218:6000230](https://www.curseforge.com/minecraft/mc-mods/compact-machines/files/6000230)) と Compact Expansion 1.3.2 ([895781:9122087](https://www.curseforge.com/minecraft/mc-mods/compact-expansion/files/9122087)) を追加。公式 CDN の JAR と依存範囲を確認。Auto CurseForge 取得・起動・接続・ゲーム内・本番動作は未確認。[適用・負荷・復旧手順](../minecraft/forge/modpack/README.md#2026-11-27-compact-machinescompact-expansion) を参照。

> 2026-11-25: Forge 共通 manifest に Botany Pots Ore Planting 15.40.0 (872868:7755193)、Bookshelf 20.2.15 (228525:7612389)、Botany Pots 13.0.43 (353928:7612402)、Energy Meter 1.0.1 (532169:7676339) を追加。Minecraft 1.20.1 / Forge 対応表記、公式 CDN からの取得と JAR の必須依存範囲を確認。ARM64 の限定的な隔離新規ワールドで起動したが、他 Mod のエラーも記録した。取得元、依存、検証・復旧条件は [Modpack](../minecraft/forge/modpack/README.md#2026-11-25-botany-pots-系と-energy-meter-の追加) を参照。ゲーム内動作・接続・本番動作は未確認。


> 2026-11-19 時点の履歴: SBW 0.8.9.2 (1218165:9019882)、SuperbWarfare Addon 1.0.1 (1580826:8793995)、TaCZ 1.2.0-hotfix (1028108:9623132) を manifest に固定。Frontline 2.0.0 (Modrinth `skviTkFg`) と CCRP 1.1.7_hotfix4 (CurseForge 1079169:9629324、Forge 1.20.1) は `content.lock` に固定。Frontline の配布メタデータの不一致、CCRP の内部版表記、適用・復旧と未検証事項は [手順](../minecraft/forge/modpack/README.md#2026-11-19-sbw-tacz-更新と-ccrp-追加) を参照。起動・本番動作は未確認。以下の過去版の記録は履歴。

# Velocity 4.3.1 build 45 更新（2026-11-14）

Proxyを4.2.0 build 30から、[PaperMC公式配布](https://papermc.io/downloads/velocity)の4.3.1 build 45 stable releaseへ固定更新する。Proxyのバージョン更新が目的。公式FAQでは[4.0以降はJava 25以上](https://docs.papermc.io/velocity/faq/)が必要で、既存のJava 25を維持する。公式配布JARのSHA-256は `0844bcabdcdb4f5b875906fd4c3365bc1bb76918e42bc595ed88ad195258dd75`。config、JVM設定、Plugin指定、Secret、Volumeは変更しない。

- [Velocity公式互換性資料](https://docs.papermc.io/velocity/server-compatibility/)はForge 1.13–1.20.1にAmbassadorを案内し、Modern ForwardingにはProxy Compatible Forge等を要求する。[Ambassador 1.4.5](https://modrinth.com/plugin/ambassador/version/1.4.5)と[Proxy Compatible Forge](https://github.com/adde0109/Proxy-Compatible-Forge)の説明もこの構成を示す。ただしForge 47.4.28、Ambassador 1.4.5、Proxy Compatible Forge 1.3.1とVelocity 4.3.1の組み合わせのハンドシェイクと転送成功は未検証。
- LuckPerms 5.5.71は[Velocity版](https://modrinth.com/plugin/luckperms/version/tamnmXad)。Floodgateは既存latest取得指定で固定版ではない。[itzgの起動スクリプト](https://github.com/itzg/docker-mc-proxy/blob/main/scripts/run-bungeecord.sh)はVelocityのRCONにVelocirconを取得する。各PluginのVelocity 4.3.1での本番互換性は保証できない。
- 隔離macOS ARM64、Java 25.0.4で公式JARのSHA-256を照合し、既存JVMフラグと1Gヒープで起動・localhost待受・正常停止を確認。Ambassador 1.4.5、Floodgate 2.2.5-SNAPSHOT build 141をロード、LuckPerms 5.5.71は一時H2設定で有効化した。Ambassadorのchannel initializer置換警告あり。これは本番LinuxイメージやMariaDB接続の確認ではない。Geyser、Velocircon、実際のRCON認証、Forge backend、実クライアント、UUID・player情報転送、Modハンドシェイク、切断・再接続は未確認。
- 本番適用前に専用Secretと独立Volumeの隔離環境で既存構成・Plugin全体、RCON認証、Forgeクライアントのログイン・UUID・情報転送・Modハンドシェイク・再接続を確認し、エラーがあれば原因を調べる。版変更やJVMフラグ追加は別途判断する。適用時は既存の転送Secret、Floodgate鍵とDBへの接続を確認する。

## ロールバック

適用前にProxyを正常停止できる保守時間を確保し、`minecraft_proxy_data`（`/server` 全体。`velocity.toml`、Plugin JAR・設定・データ、`disabled-plugins`、RCON設定を含む）を一貫した状態で安全な保存先へバックアップする。Git管理の `/config` と `/plugins` の配布元・適用revisionも保存し、forwarding、Floodgate、RCON、LuckPermsの既存Secretと必要なDBバックアップを安全に保全する。秘密値やバックアップはGitへ入れない。新旧版の永続データ形式互換性は未確認。

障害時はProxyを停止し、更新後Volumeを調査用に別途保全する。Composeの `VELOCITY_VERSION` / `VELOCITY_BUILD_ID` を `4.2.0` / `30` に戻し、必要に応じ更新前の `/server` バックアップと配布設定revisionを復元する。既存Secret・鍵は再生成せず同じものを使用し、設定同期で上書きされる配布元も復元対象に含める。旧版JARの取得可能性と設定・Plugin・RCON認証・Forge接続・UUID転送を確認してから復旧完了とする。番号の変更だけではVolume内の変更を戻せない。Paper復帰は別手順を使用する。

### Forge データパック: Youkai's Homecoming × Botany Pots Compatibility

- 版番号の記載なし。配布名 `yh_botanypots_compat_1.20.1.zip`、4,323 bytes。[取得 URL](https://storage.feato.jp/index.php/s/GLHcY9pAygoRZbd/download) は HTTPS 303 後に ZIP を返す。取得物 SHA-256 `23cdc91067799c5ab854a3f2973d25e48964018c496bffb14bf974789d0a6547`（独立した配布元ハッシュとの照合ではない）。
- `pack.mcmeta` は Minecraft 1.20.1 向け format 15、namespace `yh_botanypots`。9 crop レシピのみで loot、function、tag、advancement、worldgen、dimension は含まない。tick/load function はない。必須参照は Botany Pots、Bookshelf、Youkai's Homecoming。Bookshelf と Botany Pots は既存 manifest に収録され、従来 modlist に Youkai's Homecoming の記載がある。個別 registry ID・読み込みの成功は未確認。
- `/data/<level-name>/datapacks/feato-yh-botanypots-compat.zip` へ同期。ZIP 整合性、全 JSON 構文、パス・symlink・展開サイズを静的確認。Forge 読み込み、既存ワールド自動有効化、ゲーム内動作、クライアント、GitHub Actions・本番コンテナからの取得は未確認。[導入・更新・無効化・復旧](../minecraft/forge/modpack/README.md#youkais-homecoming--botany-pots-データパック) を参照。

# Forge 1.20.1 切替の取得元

Ammo Box 追加前の68件版: Bad Mobs を含む58件に追加 Mod 10件を固定し、SBW を [0.8.9 final](https://www.curseforge.com/minecraft/mc-mods/superb-warfare/files/8104849) に変更し、[Frontline 1.2.1](https://www.curseforge.com/minecraft/mc-mods/frontline-combat-pack/files/8650627) を追加、Invasion と Zoe Isn't Cyberpunk を削除する。Zoe 削除後の起動・既存ワールド互換性は未検証。JAR 依存は照合済み。隔離起動・再起動は完了したが Frontline の Mixin が失敗し、接続・実動作は未確認。[適用・復旧](../minecraft/forge/modpack/README.md#sbw-の版変更と-frontline-の追加invasion-の削除) を参照。[追加 Mod の調査](../minecraft/forge/modpack/ADDITIONAL_MODS.md) を参照。追加構成の起動・既存ワールド互換性は未確認。従来57件版は提供58件版から LesRaisins Tactical Equipements (1273094 / 8652673) を除き、Superb Warfare (1218165 / 9019882) と Gucci & Vuitton Attachments (1103436 / 6062098) を復活。[manifest](../minecraft/forge/modpack/manifest.json) と [復活手順](../minecraft/forge/modpack/README.md#gucci--vuittonとsuperb-warfareの復活) を参照。従来57件版では Forge 47.4.28 / Java 17、x86_64エミュレーションの隔離環境でArcanaを含む起動を確認。実ワールド・クライアント接続は未確認。ARM64ではArcanaネイティブライブラリのGLIBC不足で起動失敗。

| 対象 | 固定版 / 取得元 | 検証状況 |
| --- | --- | --- |
| itzg/minecraft-server | `java17` / digest `sha256:632741e7e7fce0fa2730c428ffdd8f6fb346355d2568548d56b5a313020e1287` / [公式](https://docker-minecraft-server.readthedocs.io/) | 隔離起動試験に使用 |
| Minecraft / Forge | 1.20.1 / 47.4.28、提供 manifest と [Auto CurseForge](https://docker-minecraft-server.readthedocs.io/en/latest/types-and-platforms/mod-platforms/auto-curseforge/) | 隔離 Forge で起動、Mod エラーあり |
| Creating Space: Unofficial Expansion | 1.0.2 Hotfix / [FEATO Storage](https://storage.feato.jp/index.php/s/S8iQKHQfwBsdYwB/download) | Forge 1.20.1、Forge 47.3+。提供 JAR の ZIP 整合性・Mod ID `creatingspace`・内部版 1.0.2・Dimension 定義23件を確認。旧 CurseForge 1815597:9941379 を manifest から除外し `content.lock` で SHA-256 `2ec1064e28876160633bf932626fdce38619d0eca52014982cb11451511ac6c7` を固定。共有 URL の取得と同一性、起動・接続・不具合修正・既存ワールド互換性は未検証 |
| Astrocraft: Unofficial Expansion | 1.0.1 Release / [1815635:9941406](https://www.curseforge.com/minecraft/mc-mods/astrocraft-unofficial-expansion-and-creating-space/files/9941406) | Fabric 1.20.1 のクライアント専用。Connector 経由、Forgified Fabric API と既存 Cloth Config 11.1.136 を使用。CDN 取得と専用サーバーでの除外を確認、クライアント起動・描画は未確認 |
| Sinytra Connector | 1.0.0-beta.49+1.20.1 Beta / [890127:8367974](https://www.curseforge.com/minecraft/mc-mods/sinytra-connector/files/8367974) | Forge 1.20.1。公式 CDN と隔離 Auto CurseForge で取得済み、起動・Mixin 互換性は未確認 |
| Forgified Fabric API | 0.92.6+1.11.15+1.20.1 Release / [889079:8641553](https://www.curseforge.com/minecraft/mc-mods/forgified-fabric-api/files/8641553) | Forge 1.20.1。公式 CDN と隔離 Auto CurseForge で取得済み、起動・Mixin 互換性は未確認 |
| ShinColle-kai | 1.1.0（1683061:9591104）→ 1.3.0 Release / [1683061:10029875](https://www.curseforge.com/minecraft/mc-mods/shincolle-kai/files/10029875) | Forge 1.20.1、GeckoLib 4.8.4 同梱。公式 CDN と隔離 Auto CurseForge で取得済み、起動・接続・既存艦隊の保存互換性は未確認 |
| Ambassador | 1.4.5 / [固定ファイル](https://cdn.modrinth.com/data/cOj6YqJM/versions/YeQbhgna/Ambassador-Velocity-1.4.5-all.jar) | Velocity 4.3.1 build 45で隔離ロード確認、Forge接続未検証 |
| Proxy Compatible Forge | 1.3.1 / [固定ファイル](https://cdn.modrinth.com/data/vDyrHl8l/versions/qiZ49HIW/proxy-compatible-forge-1.3.1.jar) | Forge 初期化確認、Forwarding 接続未検証 |
| Bad Mobs | 19.0.4 / [CurseForge 233258:5086469](https://www.curseforge.com/minecraft/mc-mods/bad-mobs/files/5086469) | Forge 1.20.1、JARの必須依存は Forge 47 以降。Cecaeliaのスポーンを制限。JAR取得・メタデータ確認済み、サーバーでの取得・起動・ゲーム内動作未確認 |
| Chunky | 1.3.146 / [CurseForge 485681:5320028](https://www.curseforge.com/minecraft/mc-mods/chunky-pregenerator-forge/files/5320028) | Forge 1.20.1 対応表記、サーバーへの取得・起動・接続未確認 |
| Radium Re-Reforged | 0.15.0 / [CurseForge 1649038:9434151](https://www.curseforge.com/minecraft/mc-mods/radium-re-reforged/files/9434151) | Forge 1.20.1、JAR の mod ID は radium。サーバーでの取得・起動・互換性未確認 |
| AegisNetworking | 0.1.2 / [CurseForge 1773519:9380443](https://www.curseforge.com/minecraft/mc-mods/aegisnetworking/files/9380443) | Forge 1.20.1、JAR の表示名・mod ID は RatNetworking / ratnetworking。サーバーでの取得・起動・接続未確認 |
| AllTheLeaks | 1.1.6 / [CurseForge 1091339:9640602](https://www.curseforge.com/minecraft/mc-mods/alltheleaks/files/9640602) | Forge 1.20.1、Forge 47.2.0 以降。サーバーでの取得・起動・互換性未確認 |
| LMFT (Load My F***ing Tags) | 1.0.4 / [CurseForge 656346:4892299](https://www.curseforge.com/minecraft/mc-mods/lmft/files/4892299) | Forge 1.20.1、Forge 47.2.6 以降。サーバー側のみ追加し、不正なタグ参照によるタグ全体の読み込み失敗を緩和する。公式配布情報を確認、JAR取得・起動・Mixin互換性・接続・タグ復旧は未検証 |
| Classics Reborn | 1.1.4 / [1079169:9629350](https://www.curseforge.com/minecraft/customization/tacz-classics-reborn/files/9629350) | 同期対象から退避。未収録の CCRP 弾薬参照による起動停止を隔離環境で再現 |
| RABasya Firepower Pack | 1.1.2 / [1126780:9454179](https://www.curseforge.com/minecraft/customization/tacz-rabasya-firepower-pack/files/9454179) | 1.20.1 向け TaCZ ZIP、`/data/tacz/`。SHA-256 一致、Classics 無効・Arcana 有効の隔離環境で起動確認。本番・ゲーム内動作未確認 |
| Curios For Ammo Box | 1.2.2 / [1339813:9527336](https://www.curseforge.com/minecraft/mc-mods/curios-for-ammo-box/files/9527336) | Forge 1.20.1、共通 manifest。TaCZ 1.2.0+ と Curios が必要。公式 CDN で JAR 取得・依存確認済み、隔離環境で Auto CurseForge 取得確認、起動・接続未検証 |

Mod の固定 ID と配布元一覧、除外と更新は [Modpack](../minecraft/forge/modpack/README.md) を参照。本番での起動・接続は未確認。

# バージョン確認（2026-09-22）

## Ultimate Sleep 1.3.1（26.x Plugin）

[公式Modrinth metadata](https://api.modrinth.com/v2/version/nfpVqUns)はstable release、Paper / Bukkit / Spigot / FoliaとMinecraft 26.2を列挙する。固定取得先は[ultimate-sleep-1.3.1+26.x-plugin.jar](https://cdn.modrinth.com/data/M1lrtuN1/versions/nfpVqUns/ultimate-sleep-1.3.1%2B26.x-plugin.jar)、version IDは `nfpVqUns`。取得JARのSHA-512はmetadataと一致: `41b463eff7ad1dc290404b91203f8bc726942c2ed17aac5a21cdb755c8f870b0f1077c23981f2d4364438f15aedfb93f58562ed65c13f99658dad31cd58622d1`。

同梱configを基準に設定し、`plugins.txt` と既存同期を使用する。JAR整理対象は `ultimate-sleep-*.jar`。公式ソースとJARの処理を静的確認し、隔離Paper 26.2 build 126 / Java 25でenable、設定読込、20→101→正常停止後20を確認した。実プレイヤー・既存Plugin併用・本番の確認状況と、暫定20%の実測、101復元の必須手順は[運用手順](../minecraft/java/plugins/UltimateSleep/README.md)を参照。

## ViaVersion 5.12.1追加（2026-10-16）

### 変更理由

統合版の接続で `lobby に接続できません: Outdated server! I'm still on 26.2` が発生しています。Geyserが中継する26.3 Java protocolとPaper 26.2間の変換をPaper側で行うため、ViaVersionを導入します。

### 変更内容

- ViaVersion 5.12.1 stable releaseをPaper側だけに追加しました。固定URL: https://github.com/ViaVersion/ViaVersion/releases/download/5.12.1/ViaVersion-5.12.1.jar
- SHA-256: `b8033807e7182c35003a45962352dd642c1e91880ca281da3a43cb6f481a95a2`（[GitHub公式Release asset metadata](https://github.com/ViaVersion/ViaVersion/releases/expanded_assets/5.12.1)）。実行環境のネットワーク制限によりこの作業ではJARを取得できず、ローカル実体との照合は未実施。
- 公式Hangar metadataはPaper 1.8–26.3、Velocity 3.4–4.2.1を対応platformとして示し、必須依存なしとしています。今回Velocity側には配置しません。Paper 26.2は対応範囲内です。ViaVersion公式Java要件はJava 17以上なのでJava 25は要件を満たします。
- 公式5.12.0 Release notesは26.3クライアント対応を示し、5.12.1 Release notesは26.2→26.3のentity movement interpolation、brewing stand slot、custom registry等の変換修正を記載しています。
- Paper build 126 / Java 25での起動試験、Geyser/Floodgateを含む接続試験、既存全Pluginとの組み合わせは未実施です。Java 26.2 / 26.3、統合版、Lobby・server移動・Floodgate・インベントリと基本操作をデプロイ後に確認してください。カスタムアイテム、Gun Core / Modern Guns、リソースパックの変換品質も接続成功とは分けて未確認です。
- 永続Plugin Volumeの既存`ViaVersion-*.jar`による重複を避けるため、既存の`REMOVE_OLD_MODS_INCLUDE`で現行PLUGINS_FILE取得前に削除する対象へ追加しました。起動時の別取得機構やVelocity版は追加しません。

公式資料: [5.12.1 Release](https://github.com/ViaVersion/ViaVersion/releases/tag/5.12.1)、[Hangar 5.12.1 metadata](https://hangar.papermc.io/ViaVersion/ViaVersion/versions/5.12.1)、[5.12.0の26.3対応Release notes](https://github.com/ViaVersion/ViaVersion/releases/tag/5.12.0)、[Java要件](https://github.com/ViaVersion/ViaVersion/wiki/Java-Requirements)、[GeyserのVelocity向け設定](https://geysermc.org/wiki/geyser/setup/)。Geyserの公式手順は、Velocity上のGeyserを使う場合、backendが26.3でなければbackendへViaVersionを入れるよう案内しています。

## 生活・建築改善（2026-10-14）

Paper **26.2 build 126 / Java 25**、CraftBook **3.10.13** を維持します。
指定されたModrinth **version ID** でAPIを取得し、primary JARのSHA-512をダウンロード実体と照合しました。
3版とも配布metadataはPaper / 26.2を列挙し、必須dependencyはありません。
GSitの保護Plugin類とEasyArmorStandsの連携Plugin類は任意依存です。
CraftBookは既存FAWE 2.16.0のWorldEdit提供を利用します。

| Plugin | 固定版 / version ID | ファイル・配布URL | SHA-512 |
| --- | --- | --- | --- |
| GSit | 3.7.0 / `gnY5Flgo` | [GSit-3.7.0.jar](https://cdn.modrinth.com/data/GOHbQGyX/versions/gnY5Flgo/GSit-3.7.0.jar) | `7813fe99d2fde47e3a40538c09b87b88b6101c27fb4f3305e0fd9bf806809c37e4e67c726f96596caca79785cdd7aa8d8ae724b211535775db21e602f57993d5` |
| Craftable Invisible Frames | 2.4.1 / `snCgr9QJ` | [craftableinvframes-2.4.1.jar](https://cdn.modrinth.com/data/wtE6hwEA/versions/snCgr9QJ/craftableinvframes-2.4.1.jar) | `312bd726c72b3dc7e8464f221e4a1c4e28490d37248e8daffac43e77561a6d6c2d6c3eafc94c92766162b4c74e415a4f79eb7896fb1e3a78a6200ad6d2fb5dba` |
| EasyArmorStands | 3.3.0 / `CdGnJlay` | [EasyArmorStands-3.3.0.jar](https://cdn.modrinth.com/data/8DDI76SG/versions/CdGnJlay/EasyArmorStands-3.3.0.jar) | `e07e42a8247e639920f7f98bd6589c39c7da347328093fb3aab1569abed3580993897e9d4218693a13d5174dab2934552ad8808733f91d508aa5055c4f1ebc81` |

API: [GSit](https://api.modrinth.com/v2/version/gnY5Flgo)、[Craftable Invisible Frames](https://api.modrinth.com/v2/version/snCgr9QJ)、[EasyArmorStands](https://api.modrinth.com/v2/version/CdGnJlay)。
新規設定seedは取得・照合した各JAR同梱の公式configです。GSit / EasyArmorStandsは
`/extras` のseedを未存在時だけ `/data/plugins/<Plugin>/config.yml` に配置し、指定キーだけをpatchします。
Craftable Invisible Framesは設定・レシピ・アイテム識別を変更せず、Plugin自身に初期生成させます。
CraftBookのChairsと他Mechanicsの既存設定を保持し、追加4機能だけを差分適用します。
`books.txt` は未存在時だけUTF-8の操作ヒントを配置します。

2026-10-14の隔離Paper 26.2 build 126 / Java 25.0.4で、新規3Plugin・CraftBook・FAWEのenableと正常停止を確認しました。
ただし既存ProtocolLib固定asset `608298575` がHTTP 404で取得できず、Chairsは `PacketListener` 不足でロード失敗です。
ProtocolLibの版・URL・SHA-256は維持し、既存Volumeに正しいハッシュのJARがない場合の起動阻害要因として記録します。
Chairsの依存解決・実操作、全既存Plugin同時起動、本番・Java / Bedrockのプレイヤー操作は未確認です。

検証結果と実機未確認事項は [Minecraft運用](../minecraft/README.md#生活建築改善craftbook--gsit--透明額縁--easyarmorstands) を参照。
固定URLによる導入は既存 `PLUGINS_FILE` 方式です。起動時の新規3 JARハッシュ強制検証は追加せず、
ここに記録した公式ハッシュとの取得時照合を行っています。
Double Doors Server / ViewDistanceTweaksは導入せず、描画距離16・シミュレーション距離10を維持します。

## WorldEdit → FAWE置換（2026-10-09）

[公式Modrinth metadata](https://api.modrinth.com/v2/project/fastasyncworldedit/version)と
[GitHub stable Release 2.16.0](https://github.com/IntellectualSites/FastAsyncWorldEdit/releases/tag/2.16.0)を再確認。
第一候補2.15.4より新しい2.16.0は2026-10-04公開、`version_type: release` /
`prerelease: false`で、Paper用metadataに26.2を含みます。26.3対応に加え、clipboard保存時の
entity座標修正とblock/item ID定数の明示化を含むため2.16.0を採用します。snapshot/devではありません。
固定版IDは`U2dcKa9T`、GETしたPaper JARのSHA-512は下表の公式hashと一致しました。
`plugin.yml`は`version: 2.16.0+bd5705d`、`main: com.sk89q.worldedit.bukkit.WorldEditPlugin`、
`provides: [WorldEdit]`。CraftBook配布版3.10.13（JAR内表記`3.10.13-SNAPSHOT;no_git_id`）は維持します。
WorldEdit本体はmanifestから除去し、永続Volumeの旧JARを通常取得前と起動前に除去します。

変更理由はBUILDING高レベル能力でSurvival inventory消費を伴う制限付き大規模施工を
安全に実装できる編集基盤を用意するためです。設定・schematicは保持し、権限は変更しません。
隔離Paper 26.2 build 126 / Java 25.0.4で全現行manifest Pluginのenableと正常停止を確認。
CraftBookにClassNotFoundException / NoSuchMethodError / WorldEdit依存欠落なし。
Player inventoryのtest doubleと実FAWE / Paper Worldを使うPoCで、64→54、96→16、
資材不足時の無料設置なし、History / undo、有限MAX_CHANGESを確認しました。
Modern Gunsのpredicate ERRORや既存Plugin警告は旧WorldEdit対照でも再現します。
CraftBook mechanicsの実操作、本番、実Playerのinventoryは未確認です。
起動試験・Inventory PoCと未確認の実機項目は[FAWE移行記録](../minecraft/java/FAWE_MIGRATION.md)を参照。
以下のWorldEdit 7.4.5に関する過去の節は、その変更時点の検証記録です。

## DeadChest・Magic起動警告修正（2026-10-09）

版・取得URLは変更せず、[DeadChest公式4.31.0](https://modrinth.com/plugin/dead-chest/version/ej8X4AM4)の
metadata SHA-512とJARの一致、Magic 11.2.4の固定ForgeCDN JARと検証用JARのバイト一致を確認しました。
対象JARの逆コンパイルでDeadChestの`ConfigKey`・`DeadChestConfig`、Magicの`BaseSpell`・
`SpellParameters`・`ModifyVariableAction`・`ParameterizedConfiguration`を確認しています。

DeadChestは旧キーの存在だけでも移行します。旧patchが毎回追加する`auto-update: false`が
再移行の原因でした。今後は`updates.auto-check: false`と`auto-update: null`（Bukkitで未設定）を
適用し、`chest.duration-seconds: 0`を維持します。既存の他設定・updatesの追加キーは保持します。
新規設定だけ公式JAR同梱の完全configをseedとしてコピーします。既存の不足・旧設定は本体が
初回移行するのでその警告は残り、以後は解消します。`config-version: 2`だけでは移行を抑制できません。

[上流修正](https://github.com/elBukkit/MagicPlugin/commit/10d3665616efe71f3431a2434ff8124d0aeeebc7)の
文字列宣言は対象11.2.4では登録されません。`vengeance.variables`を`bubble: 0`のマップにし、
既定CASTスコープを維持します。spellスコープへ変更せず、Rank II・IIIの継承と0.4/0.6/0.8の式も維持します。

隔離Paper 26.2 build 126 / Java 25.0.4で3 Pluginのenableと正常停止を確認しました。
新規・現行・移行後再起動で対象警告はありません。旧/最小設定の初回移行警告は意図どおり残ります。
設定保持・冪等性、Magicの模擬変数更新/倍率/次回context初期化も確認しました。
実戦闘・死亡・回収・Valhallaの実プレイヤーXP・全Plugin同時起動・本番は未確認です。
手順と制約は[Minecraft運用](../minecraft/README.md#deadchestmagic起動警告の検証2026-10-09)を参照してください。

## CraftBook Chairs有効化（2026-10-04）

CraftBook 3.10.13 / WorldEdit 7.4.5は変更せず、Chairsを有効化します。
3.10.13の[公式Chairソース](https://github.com/EngineHub/CraftBook/blob/3.10.13/src/main/java/com/sk89q/craftbook/mechanics/Chair.java)と
固定配布JARで、`mechanics.Chairs`の7キー、`craftbook.mech.chair.use`、
20 tickごとの回復処理と最大HP上限を確認しました。回復量は既定1.0から0.5にし、看板を必須にします。
`blocks`はpatchせず、既存値またはCraftBook自身の既定一覧を維持します。

ProtocolLibは追加済みの公式5.5.0-SNAPSHOT / asset ID `608298575`を維持します。
[公式Development Build](https://github.com/dmulloy2/ProtocolLib/releases/tag/dev-build)の
26.2対応（#3642）・Java 25修正（#3566）を再確認し、公式asset metadataのSHA-256も
既存の固定値と一致しました。配布元と起動前取得方式は下記「Plugin運用整理」のとおりです。
同節の隔離Paper 26.2 / Java 25起動確認は既存の記録です。今回のChairsの起動・
クライアント操作・本番確認は未実施です。設定保持方式と手動確認項目は
[Minecraft運用](../minecraft/README.md#craftbook-chairs休憩)を参照してください。

## Plugin運用整理（2026-10-04）

- DeadChest 4.31.0: [作者公式配布](https://modrinth.com/plugin/dead-chest/version/ej8X4AM4)はPaper / 26.2を列挙。GETしたJARのSHA-512は公式metadataと一致しました。旧`dead-chest-*.jar`は既存の起動前除去対象に追加し、`plugins/update/`の同名パターンも除去します。DeadChest 4.31.0を継続使用し、`prepare-paper-plugins.sh`で運用設定の`updates.auto-check`をfalse、旧形式`auto-update`をnull（Bukkit上で未設定）へpatchします。同じ起動時patchで`/data/plugins/DeadChest/config.yml`の`chest.duration-seconds`を全ロス防止のため`0`（無期限）に固定し、死亡チェストは時間経過では期限切れにしません。その他の死亡保護設定（`chest.max-per-player`を含む）は既存値を保持します。無期限化の本番動作・プレイヤー操作は未確認です。
- ProtocolLib: [公式dev changelog](https://github.com/dmulloy2/ProtocolLib/releases/tag/dev-build)は26.2対応（#3642）とJava 25修正（#3566）を含みます。stable 5.4.0の対応は1.21.8までなのでdevelopment版を採用。2026-10-03T18:20:42Z作成の`ProtocolLib-Spigot.jar`（JAR表記5.5.0-SNAPSHOT、asset ID `608298575`）を固定し、可変`dev-build`ダウンロードURLは使いません。`plugins.txt`には管理対象と固定取得元をコメントで記録し、Acceptヘッダーが必要なため起動前スクリプトで`mc-image-helper get --accept application/octet-stream`を実行します。SHA-256 `a4ef57c36e27adec56b3a7935b7930fd1e366b310b9b698949e7f3320c84a8f9`で検証してから配置します。公式asset削除・ハッシュ不一致時は起動を中止します。既存JARがハッシュ一致なら再取得しません。
- PlaceholderAPI: [公式2.12.3 Release](https://github.com/PlaceholderAPI/PlaceholderAPI/releases/tag/2.12.3)は26.2対応を明記していますが、Paper版はexperimentalとされています。ここではReleaseのBukkit/Spigot JARを固定し、Java 25でenableを確認。SHA-256 `fde03259f5af6938f3c33eeb4d814000a1adabf1d2304ce14970be81f609a437`は公式asset digestと一致しました。eCloud・外部Expansionは導入していません（既存Plugin自身の内部placeholder登録は発生します）。
- Magic 11.2.4: [upstream修正](https://github.com/elBukkit/MagicPlugin/commit/10d3665616efe71f3431a2434ff8124d0aeeebc7)に沿って`vengeance.variables: bubble`を追跡設定へ追加。本体版と0.4/0.6/0.8の式は維持。ただし、この版でのローカル起動では3段階の式評価警告が残りました。
- MineGames 1.0.5: 外部configのRoulette / Slotsの重複6行を削除し、同じ文言を各1定義に統一。ただしJAR同梱configにも重複があり、既定設定読み込み時の警告は残ります。本体変更は今回行っていません。
- GhastMaster: 履歴`ec6bcf3`にSpiget resource `126304`の追加、`18c1ce5`に取得失敗による削除がありましたが、どちらも版は記録されていません。手元の配布JARにも運用版を特定できるものがなく、本体の管理化は未実施。別版への移行は行いません。`ghastmaster.share`のみ一般グループの許可一覧へ追加しました。本番適用は未実施です。

隔離Paper 26.2 build 126 / Oracle GraalVM Java 25.0.4でMagic、MineGames、DeadChest、ProtocolLib、PlaceholderAPI、BetterHorses（6.4）と既存依存Pluginを同時にenableし、正常停止を確認しました。DeadChestのAmbiguous plugin name、BetterHorsesのProtocolLib未導入警告はありません。Magicのbubble警告とMineGames既定YAMLのduplicate keys警告は残存。全Plugin・Data Packとの組合せ、本番、プレイヤー操作は未確認です。ValhallaMMO等の別タスクの修正は含みません。

## BreweryX追加（2026-10-04）

[BreweryX 3.7.1公式Release](https://github.com/BreweryTeam/BreweryX/releases/tag/3.7.1)が案内する
[Modrinth版XmLbPZhp](https://modrinth.com/plugin/breweryx/version/XmLbPZhp)を採用します。
固定取得URL: https://cdn.modrinth.com/data/gvXaGv1n/versions/XmLbPZhp/BreweryX-3.7.1.jar

公式metadataはPaperを含み、Minecraft 1.20.2〜26.2の列挙に現行26.2も含まれます。
公式ソースtagは`3.7.1`（Release commit `343872c`）です。
配布JARの`plugin.yml`は`3.7.1;master`、`api-version: 1.13`と表記されています。
GETした公式JARのSHA-512はmetadataと一致:

`e1ccd1958e614b130762e2a6ff5fe7f9eff9702e63e89b7d4db458a5b8f9c9050b52829b742deac9088ceef25d4ffe550e04b3ec9e4eff02d0af67ae6715159b`

隔離したPaper 26.2 build 126 / Java 25で初回起動・日本語設定での再起動、
`Using language: ja.yml`、SQLite、enable、Consoleの日本語ヘルプ、正常停止を確認しました。
本体のバージョン判定は26.2を`Unknown`と警告するため、対応metadataと起動確認だけで
全挙動の互換性を保証しません。既存全Pluginとの同時起動、クライアント表示、
コーヒーの実製造・飲用、樽・蒸留・飲酒演出、Java/Bedrock操作、本番は未検証です。
Paper、権限設定、外部DBは変更していません。詳細と手動確認は
[BreweryX運用手順](../minecraft/java/plugins/BreweryX/README.md)を参照してください。

## 既存構成の履歴（2026-09-22確認）

公式リリース一覧・APIで安定版を確認し、Minecraft本体・プロキシ以外のコンテナは固定タグを指定しています。
nginxはMainlineではなくStable系列です。

| 対象 | 採用版 | 確認先 |
| --- | --- | --- |
| MariaDB | 13.0.2（Stable、rolling系列） | https://mariadb.org/mariadb/all-releases/ |
| nginx | 1.30.5（Stable） | https://nginx.org/en/download.html |
| Fluent Bit | 5.1.2 | https://github.com/fluent/fluent-bit/releases/tag/v5.1.2 |
| cAdvisor | 0.60.5（変更なし） | https://github.com/google/cadvisor/releases/tag/v0.60.5 |
| mc-monitor | 0.17.1 | https://github.com/itzg/mc-monitor/releases/tag/0.17.1 |
| Portainer Server / Agent | 2.45.1 | https://github.com/portainer/portainer/releases/tag/2.45.1 |
| cloudflared | 2026.9.1 | https://github.com/cloudflare/cloudflared/releases/tag/2026.9.1 |
| Certbot / DNS Cloudflare | 5.8.0（変更なし） | https://github.com/certbot/certbot/releases/tag/v5.8.0 |
| Minecraft server image | itzg/minecraft-server:java25-graalvm（公式イメージ） | https://docker-minecraft-server.readthedocs.io/en/latest/versions/java/ |
| Minecraft proxy image | itzg/mc-proxy:java25（公式HotSpotイメージ） | https://github.com/itzg/docker-mc-proxy/blob/main/README.md |
| Paper / Minecraft | 26.2 build 126（STABLE）、Java 25 | https://fill.papermc.io/v3/projects/paper/versions/26.2/builds/126 |

GitHub Release採用品は`releases/latest`の`prerelease=false`を確認しています。EssentialsXは26.2対応を優先し、公式CIの固定development buildを採用します。
Docker HubでMariaDB・nginx・Portainer・itzgの採用タグの存在も確認しました。
Java 25の要件: https://docs.papermc.io/paper/getting-started/

独自Bot `support-feato-system` の当時の構成は `main`。現行の固定版運用への移行は [SFS DB移行](sfs-migration.md) を参照。
Velocity、Geyser、Floodgateは既存の公式イメージ取得方式を維持します。
Pluginのstable分類、26.2対応表、Java要件は下記で別々に記録します。

`.env`の`MINECRAFT_VERSION`は26.2の既定値より優先されます。
本番のサービス名は`minecraft-server`です。
既存の`minecraft_server_data` volume名は維持しています。
本番のMariaDB上限は1G、Minecraft上限は7G、最大ヒープは6Gです。

既存DBを11.4から更新する場合はバックアップと公式アップグレード手順が必要です。
既存ワールドも26.2への更新前にバックアップしてください。コンテナのロールバックだけでは
更新済みのDB・ワールドのデータ形式は元に戻りません。

Minecraftのjava25タグは更新されるため、再取得時にイメージの内容が変わります。

## GraalVM設定

本体は公式の`itzg/minecraft-server:java25-graalvm`を既定にし、自前ビルドは不要です。
プロキシは公式の`itzg/mc-proxy:java25`とG1GC最適化を使います。
Oracle版を使うのはMeowIceのGraalVMフラグがenterpriseコンパイラ設定を要求するためです。
https://www.graalvm.org/jdk25/getting-started/

公式のJavaバージョン表にはjava25-graalvmが掲載されていますが、images.jsonでは
`deprecated: true`です。タグの存在と継続的な更新は別のため、取得したイメージの
JavaバージョンとJVMフラグの動作をデプロイ前に確認してください。
https://docker-minecraft-server.readthedocs.io/en/latest/versions/java/
https://raw.githubusercontent.com/itzg/docker-minecraft-server/master/images.json

本体はAikarを無効にし、`USE_MEOWICE_FLAGS`と`USE_MEOWICE_GRAALVM_FLAGS`を有効化。
プロキシはこれらの変数をサポートしないため、`JVM_XX_OPTS`でG1GC、並列参照処理、
ヒープの事前確保、明示的GCの抑制、GC停止時間の目標200msを指定します。
小さい1Gヒープには本体用の16Mリージョン設定を流用せず、JVMの自動調整を使います。
本体は最大ヒープ8G・コンテナ上限9G、プロキシはヒープ1G・コンテナ上限2Gです。
本体の初期ヒープは1Gに抑え、更新時はstop-firstで旧タスク停止後に起動します。
https://docker-minecraft-server.readthedocs.io/en/latest/configuration/jvm-options/#enable-meowices-flags
https://github.com/itzg/docker-mc-proxy/blob/main/README.md

公式イメージの更新時は再取得してください。性能向上は未計測のため、デプロイ後に
TPS/MSPT、GC停止時間、コンテナメモリとOOMの有無を比較してください。

本体のMeowIce設定に含まれるUseFastUnorderedTimeStampsとUseNUMAは、
VPSのハードウェア特性に依存するためJVM_OPTSで無効化します。
以前のローカル検証は自前ビルド（GraalVM 25.0.4、Graal Enterpriseコンパイラ）を対象とし、
本体のイメージ内スクリプトが生成するMeowIce/GraalVMフラグでのJVM起動を確認しました。
公式イメージでの起動確認と、上限内の実負荷検証はVPSで行います。

## プロキシのJava 25メモリ最適化

MeowIceの資料にはVelocity専用の設定はありません。
そのうち標準HotSpotのJava 25で使える`-XX:+UseCompactObjectHeaders`を追加し、
オブジェクトヘッダーのメモリ使用量を削減します。1Gヒープと自動リージョンサイズは維持します。
実際の削減量と処理速度はオブジェクトの構成・負荷に依存します。
Graal専用設定、400Mのコードキャッシュ、16Mリージョン、NUMA、HugePages、
CPU命令の強制指定はこのプロキシには適用しません。

https://github.com/MeowIce/meowice-flags
https://docs.oracle.com/en/java/javase/25/docs/specs/man/java.html

公式itzg/mc-proxy:java25でJVM起動とPrintFlagsFinalの
UseCompactObjectHeaders=trueを確認しています。実トラフィックでの性能は未計測です。
問題が出た場合はこのフラグを削除してプロキシを再デプロイしてください。

## Minecraft確定構成（2026-09-20）

Modrinth/GitHub/Paper公式APIでrelease、対応版、配置先loaderを確認し、GETしたJAR/ZIPのSHA-512を照合しました。
Java列は同梱クラスの最大バージョンに基づきます。Java 25起動、外部依存と組合せ互換性は
すべて Requires runtime verification。配布metadataの対応表と実際の動作保証は別です。

| Plugin名 | Version | Distribution | Platform | Minecraft | Stability | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| LuckPerms | v5.5.71-bukkit | [固定URL](https://cdn.modrinth.com/data/Vebnzrzj/versions/b0mk8uS6/LuckPerms-Bukkit-5.5.71.jar) | Paper | 26.2（配布metadata） | stable | 同梱Java 11以上; Requires runtime verification |
| LuckPerms | v5.5.71-velocity | [固定URL](https://cdn.modrinth.com/data/Vebnzrzj/versions/tamnmXad/LuckPerms-Velocity-5.5.71.jar) | Velocity | 26.2（配布metadata） | stable | 同梱Java 11以上; Requires runtime verification |
| LuckTags | 1.4 | [固定URL](https://cdn.modrinth.com/data/riEl5GDK/versions/mMmIwg51/lucktags-1.4.jar) | Paper | 26.2（配布metadata） | stable | 同梱Java 21以上; Requires runtime verification |
| ValhallaMMO | 1.10.3 | [固定URL](https://cdn.modrinth.com/data/rxrgsoud/versions/GkeSDJSq/ValhallaMMO_1.10.3.jar) | Paper | 26.2（配布metadata） | stable | 同梱Java 21以上; Requires runtime verification |
| FEATO Gun-Valhalla Bridge Plugin | 0.3.0-poc.2 | [固定JAR](https://github.com/FEATO-org/feato-gun-valhalla-bridge/releases/download/v0.3.0-poc.2/feato-gun-valhalla-bridge-plugin-0.3.0-poc.2.jar) | Paper | 26.2 build 126（Bridge固定対象） | 公開Release（Phase 2 raycast PoC） | Java 25、ValhallaMMO 1.10.3必須。release ID 6 / protocol 2。config reload対応。0.3.0-poc.2の実機起動・reloadは未確認 |
| FEATO Gun-Valhalla Bridge Datapack | 0.3.0-poc.2 | [固定ZIP](https://github.com/FEATO-org/feato-gun-valhalla-bridge/releases/download/v0.3.0-poc.2/feato-gun-valhalla-bridge-datapack-0.3.0-poc.2.zip) | Data Pack | 26.2（pack format 107.1） | 公開Release（Phase 2 raycast PoC） | 同版Pluginと対で配置。Gun Core 1.0.15 / Modern Guns 1.9.3。release ID 6 / protocol 2。0.3.0-poc.2は実機未確認 |
| FEATO Horsemanship | 0.4.0 | [固定JAR](https://github.com/FEATO-org/feato_horsemanship/releases/download/v0.4.0/feato-horsemanship-0.4.0.jar) / [Skill設定](https://github.com/FEATO-org/feato_horsemanship/releases/download/v0.4.0/horsemanship.yml) | Paper | 26.2 build 126（配布元対象、api-version 26.2） | stable release（draft=false、prerelease=false） | Java 25、ValhallaMMO 1.10.3必須。BetterHorses / DualHorseはsoftdepend。専用Java Skill/Profile登録。EXP曲線緩和・50 blocks / 5 EXP・標準EXP feedback有効。旧Custom Skill退避と完全再起動が必要。公開アセット・設定の一致を確認、v0.4.0隔離起動は下記参照。本番・プレイヤー操作は未確認 |
| Magic | 11.2.4 | [固定URL](https://mediafilez.forgecdn.net/files/8375/702/Magic-11.2.4.jar) | Paper | 26.2（公式配布対象） | stable | 公式ValhallaMMO integrationを使用; Requires runtime verification |
| SCore | 5.26.9.17 | [固定URL](https://cdn.modrinth.com/data/ZfcV7L06/versions/EHLoQYh8/SCore-5.26.9.17.jar) | Paper | 26.2（配布metadata） | stable | 同梱Java 8以上; Requires runtime verification |
| ExecutableItems | 7.26.9.17 | [固定URL](https://cdn.modrinth.com/data/g8Zwnnmn/versions/XrhxAt8x/ExecutableItems-7.26.9.17.jar) | Paper | 26.2（配布metadata） | stable | 同梱Java 8以上; Requires runtime verification |
| FastAsyncWorldEdit | 2.16.0 | [固定Paper JAR](https://cdn.modrinth.com/data/z4HZZnLr/versions/U2dcKa9T/FastAsyncWorldEdit-Paper-2.16.0.jar) | Paper | 26.2（公式metadata） | stable Release | Java 25 / Paper 26.2 build 126で隔離検証。詳細はFAWE移行記録; 本番・実操作は未確認 |
| CraftBook | 3.10.13 | [固定URL](https://cdn.modrinth.com/data/jrO7z7l7/versions/6kl3GQSJ/craftbook-3.10.13.jar) | Paper | 26.2（配布metadata） | stable | 同梱Java 21以上; Requires runtime verification |
| ImageFrame | 2026.1.4 | [固定URL](https://cdn.modrinth.com/data/lJFOpcEj/versions/nt0GWT1y/ImageFrame-2026.1.4.0.jar) | Paper | 26.2（配布metadata） | stable | 同梱Java 21以上; Requires runtime verification |
| Backpack Plus | 3.2.0 | [固定URL](https://cdn.modrinth.com/data/lDAFcnRN/versions/vsRfbexG/BackpackPlus-3.2.0-all.jar) | Paper | 26.2（配布metadata） | stable | 同梱Java 21以上; Requires runtime verification |
| Enchants Plus | 1.6 | [固定URL](https://cdn.modrinth.com/data/N72bKhby/versions/oeMySJjE/Enchants%2B%20v1.6%201.21%20-%201.21.11.zip) | Data Pack | 26.2（配布metadata） | stable | Requires runtime verification |
| DeadChest | 4.31.0 | [固定URL](https://cdn.modrinth.com/data/pKqnV03Y/versions/ej8X4AM4/dead-chest-4.31.0.jar) | Paper | 26.2（公式metadata） | stable | Java 25 / Paper 26.2 build 126でenable・正常停止確認。死亡・回収操作と本番は未確認 |
| ProtocolLib | 5.5.0-SNAPSHOT（asset 608298575） | [固定公式asset](https://api.github.com/repos/dmulloy2/ProtocolLib/releases/assets/608298575) | Paper（Spigot artifact） | 26.2（公式dev changelog #3642） | development | Java 25対応修正 #3566を含む。Java 25 / Paper 26.2 build 126でenableとBetterHorses接続確認 |
| PlaceholderAPI | 2.12.3 | [固定公式Release](https://github.com/PlaceholderAPI/PlaceholderAPI/releases/download/2.12.3/PlaceholderAPI-2.12.3.jar) | Paper | 26.2（公式Release） | release（Paper版はexperimental表記） | Java 25 / Paper 26.2 build 126でenable確認。追加Expansionなし |
| ViaVersion | 5.12.1 | [固定公式Release](https://github.com/ViaVersion/ViaVersion/releases/download/5.12.1/ViaVersion-5.12.1.jar) | Paperのみ | 26.2（Hangarは1.8–26.3を列挙） | stable release | SHA-256 `b8033807e7182c35003a45962352dd642c1e91880ca281da3a43cb6f481a95a2`（作業時の実JAR照合・起動・接続は未実施）。Java 17+要件のためJava 25は要件内。26.3 clientを含むprotocol変換。詳細と未確認事項は上記導入記録 |
| Better Horses | 6.4（検証時、動的取得） | [作者配布](https://www.spigotmc.org/resources/better-horses.124223/) | Paper | 26.2（6.4でローカル起動確認） | dynamic author release | Spiget resource 124223の取得方式を維持。2026-10-04に馬術との同時起動確認、プレイヤー操作は未確認。ProtocolLibなしでは一部機能無効 |
| EssentialsX Core / Spawn | 2.22.1-dev+24-49a2f10（公式CI build 1829） | [Core](https://ci.ender.zone/job/EssentialsX/1829/artifact/jars/EssentialsX-2.22.1-dev+24-49a2f10.jar) / [Spawn](https://ci.ender.zone/job/EssentialsX/1829/artifact/jars/EssentialsXSpawn-2.22.1-dev+24-49a2f10.jar) | Paper | 26.2（現行公式support一覧） | development | 2.22.0 stableは26.1.2まで。Paper 26.2で起動確認 |
| VaultUnlocked | 2.20.3 | [固定URL](https://cdn.modrinth.com/data/ayRaM8J7/versions/qZgRzoYs/VaultUnlocked-2.20.3.jar) | Paper | 26.2（配布metadata） | stable | plugin名は`Vault`。Paper 26.2で起動確認 |
| EssentialsUnlocked | 1.0.0.1 | [固定URL](https://cdn.modrinth.com/data/gPLRdl3T/versions/fUaoKCyT/EssentialsUnlocked-1.0.0.1.jar) | Paper | 26.2（配布metadata） | stable | manifest versionは1.0.0.0。Paper 26.2で起動確認 |
| MineGames | 1.0.5 | [Modrinth公式Release](https://cdn.modrinth.com/data/YAetfB2l/versions/457fwbAR/minegames-1.0.5.jar) | Paper | 26.2（配布metadata） | stable | Slotsのみ初期利用。Vault Economyへ接続。実機確認待ち |
| EconomyShopGUI Free | 7.3.2 | [作者公式Release](https://www.curseforge.com/minecraft/bukkit-plugins/economyshopgui/files/9031004) / [取得URL](https://cdn.spiget.org/file/spiget-resources/69927.jar) | Paper | 26.2（公式配布対象、JARにv26_2実装あり） | stable release（公式配布Type: Release） | 標準Bedrock Formsを全Bedrock端末で使用、Java GUIは従来通り。Spiget resource 69927は動的URL。7.3.2の起動・Geyser/Floodgateとの実クライアント動作はRequires runtime verification |
| FEATO Ancient Coin | 1.0.0 | [固定Release](https://github.com/FEATO-org/feato_ancient_coin/releases/tag/v1.0.0) | Paper | 26.2（plugin api-version） | stable release | GitHub latest release（draft=false、prerelease=false）。Paper 26.2で起動確認 |
| FEATO Coin Exchange | 1.1.0 | [公開予定Release](https://github.com/FEATO-org/feato-coin-exchange/releases/tag/v1.1.0) | Paper | 26.2（plugin api-version） | release pending | `FEATO-Coin-Exchange-1.1.0.jar`を取得対象として事前設定。data folderは`FEATOCoinExchange`、`exchange-value: 10.0` |
| FancyNpcs | 2.12.0 | [固定URL](https://cdn.modrinth.com/data/EeyAn23L/versions/53lykMXY/FancyNpcs-2.12.0.jar) | Paper | 26.2（配布metadata、起動確認） | stable | 依存なし。帰還札はplayer_command、古銭換金はconsole_command 1回を使用し、一時OPは禁止 |
| FancyHolograms | 2.12.0 | [固定URL](https://mediafilez.forgecdn.net/files/8887/168/FancyHolograms-2.12.0.jar) | Paper Plugin | Paper 26.2対象（build 126、実起動未確認） | stable Release | Java 25で運用予定。必須追加dependencyなし。PlaceholderAPI / FancyNpcsはoptional integration。JAR GET・metadata・ZIP整合性のみ確認。本番動作・Java / Bedrock client表示は未確認 |
| squaremap | 1.3.15 | [固定Release](https://github.com/jpenilla/squaremap/releases/tag/v1.3.15) | Paper | 26.2（api-version、起動確認） | stable | 内部Webサーバー8123、既存dynmap.feato.jp経路を再利用 |
| DualHorse | 1.5.4 | [固定URL](https://cdn.modrinth.com/data/mgoLZ3st/versions/9jTb2KHl/DualHorse-1.5.4.jar) | Paper | 配布metadataは26.1.2まで、26.2で起動確認 | stable | 26.2の実プレイヤー二人乗りとBetter Horses併用は要確認 |
| Velocity | 4.3.1 build 45 | [公式配布](https://papermc.io/downloads/velocity) | Velocity | Forge接続を実機検証 | stable release | 固定指定。隔離Java 25起動確認、詳細は先頭の更新記録 |
| Geyser | 既存latest | [公式配布](https://download.geysermc.org/) | Velocity | 接続を実機検証 | 取得build要確認 | 既存方式維持、Requires runtime verification |
| Floodgate | 既存latest | [公式配布](https://download.geysermc.org/) | Velocity | 接続を実機検証 | 取得build要確認 | 既存UUID維持、username-prefixは`.`へ変更、Requires runtime verification |
| EmoteOffhand | Version ID: YiejycoE | [Modrinth](https://modrinth.com/plugin/pVsz9nZm/version/YiejycoE) | Geyser Extension（Velocity上のGeyser） | 1.21.11（配布metadata） | fixed artifact | Source: Modrinth。Project ID: pVsz9nZm。`resources/minecraft/geyser/extensions/EmoteOffhand.jar` を管理側で用意し、更新時のみ `script/copy_plugins_to_remote.sh` で配布。通常deploy時に再取得しない。Velocity Pluginとしては配置しない |
| Hurricane | latest（確認時 build 4） | [公式Downloads API](https://download.geysermc.org/v2/projects/hurricane/versions/latest/builds/latest/downloads/spigot) | Paper | 公式README表記は26.1まで | dynamic build | bamboo / pointed dripstone collisionのみ。Paper 26.2ではRequires runtime verification |

### FancyHolograms 2.12.0追加（2026-10-07）

CurseForge Project ID `1480051` / File ID `8887168` の固定URLをHTTP GETし、
JARのZIP整合性と `paper-plugin.yml` の `name: FancyHolograms` / `version: 2.12.0` を確認しました。
`PLUGINS_FILE` の既存導入経路を使用し、設定seedは作らず、初回起動時にupstream defaultを永続Volumeの `/data/plugins/FancyHolograms/` へ生成させます。
取得した2.12.0 JARの `BrightnessCMD` を `javap -c -p` で局所確認したところ、個別permission checkがないため `fancyholograms.hologram.edit.brightness` は付与一覧から除外しています。
`see_trough` は指定の綴りを維持し、ホログラムごとの `fancyholograms.viewhologram.<hologram-name>` は必要時に個別設定します。
Paper 26.2 build 126 / Java 25での起動、操作・保存、任意連携とJava / Bedrock表示は未確認です。
公開前の受入確認は [LuckPerms運用](../minecraft/README.md#luckperms) を参照してください。

### EconomyShopGUI 7.3.2確認（2026-10-03）

`plugins.txt`の既存Spiget resource 69927 URLをHTTP GETし、JAR（1,896,195 bytes）の`plugin.yml`で`version: 7.3.2`、ZIP整合性、`versions/v26_2/`の同梱実装を確認しました。公式配布名は`EconomyShopGUI-7.3.2.jar`で、[作者公式配布metadata](https://www.curseforge.com/minecraft/bukkit-plugins/economyshopgui/files/9031004)はRelease・26.2対応です。取得方式は維持し、再取得時には動的URLのJAR版と下記SHA-512を再確認してください。

[7.3.0公式更新情報](https://www.spigotmc.org/resources/economyshopgui.69927/update?resource_update_id=656259)で、Geyser/Floodgate向けBedrock専用Formsとタッチ端末限定オプションの追加、日本語ファイルの`lang-jp.yml`→`lang-ja.yml`へのrenameを確認しました。[7.3.2公式更新情報](https://www.spigotmc.org/resources/economyshopgui.69927/update?update=657560)にはBedrock texture対応とJsonShopFormsのnavigation修正が含まれます。今回は標準Formsだけを使用し、JsonShopFormsのPlugin・packは追加しません。

JARの標準`config.yml`は`config-version: 2.0.1.9`で、`LanguageFiles/lang-ja.yml`を同梱しています。既存設定とのキー比較では削除キーはなく、新規キーは`bedrock-forms`、`per-player-languages: false`、`enchanted-variants: false`でした。今回追加するForms設定は上流既定を使い、商品を1回の選択で操作するため`use-double-click-for-touch-devices`だけ既定の`true`から`false`へ変更します。目的外の新規optional featureは追加せず、既定の無効状態を維持します。経済Provider・価格・sections/shops・既存のクリックとnavigation設定は維持し、7.3.2の起動・取引・画面遷移は未検証です。

### FIREARMS Bridge 0.3.0-poc.2確認（2026-10-10）

[公開Release v0.3.0-poc.2](https://github.com/FEATO-org/feato-gun-valhalla-bridge/releases/tag/v0.3.0-poc.2)のJAR/ZIPを取得し、公開`SHA256SUMS`およびGitHub asset digestとの一致、ZIP整合性、JARの`plugin.yml`を確認しました。JARの`bridge.properties`とDatapack markerはrelease ID **6** / protocol **2**で一致し、pack formatはmin/maxとも`[107, 1]`です。

| Distribution | SHA-256 |
| --- | --- |
| feato-gun-valhalla-bridge-plugin-0.3.0-poc.2.jar | `4a7da9245aba37bde503ad0ecc22c2cc3b26413e0e924a6ea8bca68c90871d26` |
| feato-gun-valhalla-bridge-datapack-0.3.0-poc.2.zip | `0915522104930a42ce0ce040a6f75117572c9b036a91636b6863ac21b7fe248d` |

両manifestを同時更新します。追跡configは公開JAR同梱版とbyte単位で一致し、debugの各フラグはfalseです。Paper 26.2 build 126 / Java 25 / ValhallaMMO 1.10.3 / Gun Core 1.0.15 / Modern Guns 1.9.3、旧版削除glob、管理者権限は維持します。

今回の公開成果物はprotocol 2のPhase 2 raycast・burst・shotgun Adapterを含みます。Phase 1はユーザー検証によりComplete、respecは後回しです。Phase 2全体は未完了で、slowcast/explosionの対応付けは観測のみです。Phase 3と銃撃EXP・Damage連携・Ability効果は未実装です。protocol 1の旧配布物と混在させず、適応した銃は削除・切り戻し前に復元します。本番適用とこの版の実機起動・reloadは未確認です。適用・完全再起動・バックアップ・復旧は[導入手順](../minecraft/README.md#銃器スキルfirearms-bridge-030-poc2--phase-2-raycast-poc)を参照してください。

### FIREARMS Bridge 0.3.0確認（2026-10-07）

[公開Release v0.3.0](https://github.com/FEATO-org/feato-gun-valhalla-bridge/releases/tag/v0.3.0)はdraft=false、prerelease=falseです。JAR/ZIPを取得し、公開`SHA256SUMS`とGitHub asset digestのSHA-256一致、ZIP整合性、JARの`plugin.yml`（version 0.3.0 / ValhallaMMO依存）を確認しました。JARの`bridge.properties`とZIPのmarkerはrelease ID **4** / protocol **1**で一致し、pack formatはmin/maxとも`[107, 1]`です。

| 配布物 | 検証済みSHA-256 |
| --- | --- |
| feato-gun-valhalla-bridge-plugin-0.3.0.jar | `66e51bedfdd4b586eb55be408f3531a31adc6d2edc0af4b4225a55a5ff7bf26f` |
| feato-gun-valhalla-bridge-datapack-0.3.0.zip | `2061d58bbe32398d716dce1e9fb7a1732a8ff2491b5c6be4229f7740a4d9add4` |

両manifestのURLを同時更新します。Paper 26.2 build 126 / Java 25 / ValhallaMMO 1.10.3 / Gun Core 1.0.15 / Modern Guns 1.9.3は同じ固定対象です。追跡configは0.3.0 JAR同梱版とbyte単位で一致し、debug.enabled / shot-context / damage-integrationはfalseのままです。既存の旧版JAR/ZIP削除globと管理者reload権限を維持します。

公開版はPhase 1 PoCで、Shot Context Adapter、銃撃EXP、Damage連携、Ability効果は未実装です。今回の取得・静的確認は実サーバー起動や保存・再接続・reloadの実機成功を証明しません。0.3.0の本番適用・実機確認は未実施です。適用・バックアップ・復旧手順は[minecraft/README.md](../minecraft/README.md#銃器スキルfirearms-bridge-030-poc2--phase-2-raycast-poc)を参照してください。

### FIREARMS Bridge 0.2.0確認（2026-10-04）

[公開Release v0.2.0](https://github.com/FEATO-org/feato-gun-valhalla-bridge/releases/tag/v0.2.0)はdraft=false、prerelease=falseです。JAR/ZIPをGETし、公開`SHA256SUMS`とGitHub asset digestとの一致、ZIP整合性、JARの`plugin.yml`（FEATOGunValhallaBridge / 0.2.0 / ValhallaMMO依存）、`bridge.properties`とZIP内markerのrelease ID `3` / protocol `1`の一致を確認しました。ZIPの`pack.mcmeta`はmin/max formatとも`[107, 1]`です。

| 配布物 | GET検証済みSHA-256 |
| --- | --- |
| feato-gun-valhalla-bridge-plugin-0.2.0.jar | `6dc28fd421620d62bd3f8c1b9137f4aa1841fdd05398ec49a77fdffa1af28307` |
| feato-gun-valhalla-bridge-datapack-0.2.0.zip | `3e6699a3f35e3ac2f06fc68ca954626e5114e840bed25266e198fb19f00ab8db` |

Paper build 126 / Minecraft 26.2 / Java 25 / ValhallaMMO 1.10.3 / Gun Core 1.0.15 / Modern Guns 1.9.3は従来どおりです。Composeのbuild固定とBridge旧版だけを対象とするJAR/ZIP整理も維持します。追跡configは0.2.0公開JARの初期設定と完全一致し、debugは無効です。

0.2.0は`/firearms reload`を追加したPhase 1 PoCで、銃撃EXP・Damage連携・Ability効果は未実装です。`plugin.yml`のreload専用権限`feato.gunvalhalla.reload`は既定OP、既存debug権限とは独立し、debug無効時もconsoleから実行できます。管理者グループ向け権限スクリプトへreloadだけを追加し、debugの付与設定は変更しません。

0.1.0ではユーザー実機報告でhandshake・FIREARMS登録・銃器表示・Lv0 Profileの再ログイン維持を確認しました。0.2.0の実機起動と新reload経路、特定XP値・Level Up・完全再起動後の保存・DB値・Perk三択は未確認です。respec/recalculationは未確認のまま後回しとし、後続開発を止める理由にはしません。更新・config反映・実機確認・復旧手順は[minecraft/README.md](../minecraft/README.md#銃器スキルfirearms-bridge-030-poc2--phase-2-raycast-poc)を参照してください。

### FEATO Horsemanship 0.4.0（2026-10-14）

[公開Release](https://github.com/FEATO-org/feato_horsemanship/releases/tag/v0.4.0)はdraft=false、prerelease=false。JAR・Skill YAML・SHA256SUMSを認証なしでHTTP GETし、全assetのSHA-256とRelease digest、SHA256SUMSの両掲載値が一致しました。

| Asset | 検証済みSHA-256 |
| --- | --- |
| feato-horsemanship-0.4.0.jar | `c043876b46ebbb74576f2ce9e710c9e6c683c2dfce46e870eb38d902df166b94` |
| horsemanship.yml | `8db5172d445d2f3433f742c9b788fca6382bcf4522a9e703f338ec920659ddbc` |

JAR内plugin.ymlはversion 0.4.0、api-version 26.2、depend=[ValhallaMMO]、softdepend=[BetterHorses, DualHorse]。全class majorは69（Java 25）。専用HorsemanshipSkill/HorsemanshipProfile方式とPlugin data folderの外部Skill配置を維持します。同梱config・Skillと追跡設定、同梱SkillとRelease YAMLはバイト一致です。Skill差分はEXP曲線の/7.6→/17.0のみ、config差分は50 blocks / 5 EXPとshow-gain-feedback=trueのみです。

Sprint・世話EXP・騎乗ブロック破壊補正・BetterHorses必須化・FARMING前提削除はこのReleaseに含まれません。BetterHorsesの動的Spiget取得と馬上ダメージpatchを維持します。2026-10-14、localhost限定の新規World / Paper 26.2 build 126 / Oracle GraalVM Java 25.0.4 / ValhallaMMO 1.10.3 / BetterHorses 6.4で、3 Pluginのenable、専用Skill/Profile登録を確認しました。ProtocolLibなしのためBetterHorsesの一部機能無効通知があります。DualHorse・Magic・本番全Pluginとの併用、実際にSpigetから取得されるBetterHorses版、EXP付与・ActionBar・既存Profile保持・Java/Bedrock操作・本番は未確認です。適用・受入試験・rollbackは[導入手順](../minecraft/java/plugins/ValhallaMMO/HORSEMANSHIP_SETUP.md)を参照してください。

### FEATO Horsemanship 0.3.0（2026-10-05）

[公開Release](https://github.com/FEATO-org/feato_horsemanship/releases/tag/v0.3.0)のJAR・Skill YAML・SHA256SUMSを認証なしでGETし、公開asset digestとSHA-256を照合しました。JAR内のplugin.ymlは0.3.0 / api-version 26.2 / ValhallaMMO必須、最大class majorは69（Java 25）です。同梱SkillとRelease YAMLは一致し、効果設定は追跡configと一致します。最新GUI、43 PerkのID・条件・報酬・座標・EXP曲線を維持し、未使用statsだけを除去しています。

| Asset | 検証済みSHA-256 |
| --- | --- |
| feato-horsemanship-0.3.0.jar | `302d0395f8fc3cfa027efa5dc074d42e4332f3bcb76af32d721d359441cda395` |
| horsemanship.yml | `6606ed03dccb8102ed8f6363d43513bee9b537550eddbaab183b3f2f0cbcbd0c` |

正本は `minecraft/java/plugins/FEATOHorsemanship/horsemanship.yml`、読み込み先は `/data/plugins/FEATOHorsemanship/horsemanship.yml` です。v0.3.0の専用Java Skill/Profileと同時に配布し、旧ValhallaMMO Custom Skillは管理元と永続Volumeから退避します。Perk取得データの削除やresetは行いません。移行・バックアップ・受入試験・切り戻しは[導入手順](../minecraft/java/plugins/ValhallaMMO/HORSEMANSHIP_SETUP.md)を参照してください。

2026-10-05、公開v0.3.0 JARを隔離localhostのPaper 26.2 build 126 / Oracle GraalVM Java 25.0.4 / ValhallaMMO 1.10.3で起動し、専用Skill/Profile登録、43 Perk・6排他条件、標準reset/refund報酬の登録、SQLiteへの合成UUIDのProfile/PowerProfileの保存・読込み、既存の合成Profile値（Lv・EXP・累積EXP・NG+）の保持、正常停止を確認しました。公開JARの全classは前段で17テストとclean buildを通した修正ソースのclassと一致します。GUI検証8テストとgit diff --checkも成功しました。BetterHorses/DualHorse/Magicを含む同時起動、実プレイヤーの標準EXP/Profileコマンド、騎乗・戦闘、logout/login、reset/refund実行・NG+取得、本番はv0.3.0では未確認です。

#### 旧0.2.0の確認履歴（現行配置には使用しない）

[指定Release](https://github.com/FEATO-org/feato_horsemanship/releases/tag/v0.2.0)のJARとCustom SkillをGETし、GitHub Release asset digest、同梱`SHA256SUMS`とSHA-256を照合しました。認証なしのJAR取得はHTTP 200です。JAR内の`plugin.yml`でdata folder名`FEATOHorsemanship`、ValhallaMMO必須、BetterHorses / DualHorse任意を確認し、クラスの最大major versionは69（Java 25）です。Release添付のSkillとJAR内のSkillは同一です。

| Asset | 検証済みSHA-256 |
| --- | --- |
| feato-horsemanship-0.2.0.jar | `613002f811eb7c2ad613cf015fe40c050f879edd2a1561a4c198451c18a52a19` |
| horsemanship.yml | `a384b5494df865c317686f78d306afb9c81beb87b1d2bb8052409157f0a34677` |

Release asset名と取得URLは小文字のままですが、旧0.2.0ではGit管理・配布時の正本を `minecraft/java/plugins/ValhallaMMO/skills/custom/HORSEMANSHIP.yml` としていました。内容・SHA-256は変更せず、ValhallaMMO 1.10.3の大文字ファイル名での読み込みに合わせていました。 2026-10-04、隔離したLinux / Java 25 / Paper 26.2 build 126でValhallaMMO 1.10.3とFEATOHorsemanship 0.2.0のenable完了を確認しました。Bridge・本番・育成や保存などの全体動作は未確認です。

Paper 26.2 build 126 / Oracle GraalVM 25.0.4、ValhallaMMO 1.10.3、BetterHorses 6.4、DualHorse 1.5.4、Magic 11.2.4で、Custom Skill登録、5 Pluginの有効化、Magicから馬術Lv・EXPの認識、馬術設定reload、正常停止を隔離したローカル環境で確認しました。43 Perkの報酬・前提・排他条件・座標も静的検証しています。v0.1.0で再現した`horsemanship_first_saddle_set`未登録エラーは解消しました。一般プレイヤーのPerk取得・NG+・騎乗・育成連携、Java/Bedrock操作、本番動作は未確認です。

既存BetterHorsesのSpiget URLは動的で、2026-10-03のGET結果を使用したローカル起動版は6.4でした。配布元の馬術対象表記は6.3です。取得方式は維持し、実際の本番起動版はログで確認してください。起動前patchは`horse-growth-settings.time-until-adult=60`（分）、`settings.breeding-cooldown=21600`（秒）、`settings.male-ignore-cooldown=true`を適用し、`settings.mounted-damage-boost.enabled=false`を維持します。成長・繁殖調整の本番動作は未確認です。配置・停止バックアップ・実機確認・戻し方は[馬術の導入手順](../minecraft/java/plugins/ValhallaMMO/HORSEMANSHIP_SETUP.md)を参照してください。

### GET検証済みSHA-512

| Distribution | SHA-512 |
| --- | --- |
| LuckPerms-Bukkit-5.5.71.jar | `188a91f0a543d23bfda32385fca6db63d61e49c8a422bd452a260bd9cbc6a7d7fe45071199e9fca8f3ce43c2b41ee84fd315bd15464577028ff3951a7d4fab27` |
| LuckPerms-Velocity-5.5.71.jar | `a619da8804727bed7b2b2ee5383974329a3c09181a67745484fdffd0f4b6c5b13c44aa88e0d2b30d13f3068d9b0f3e26863abba9855f80a7eb5f9455ca6c40d4` |
| lucktags-1.4.jar | `1052d2ea814da732d5e39447384df0427fd14c2e1f206441b3d71a5a65b10733bf30db983cc92e21079503687c9097310d43b237e388db7d8d1129fc56989855` |
| feato-gun-valhalla-bridge-plugin-0.3.0-poc.2.jar | `8bf5c26e52931983aaa9639aa8fa96e6477e816724c2814e4ed5a97960ceaf92e86058387f708cfc5c23ab4553fdbfd107899b618e3489657bac34bfbfa35892` |
| feato-gun-valhalla-bridge-datapack-0.3.0-poc.2.zip | `0445ab19bb378aa0b8d3fdac299f209b3e63c4f55b1995e755cb0bac6a198e0dea8d7b04524e9544875a3717368bf5c84a31afcf14ba40b32c2911c11fc864f2` |
| ValhallaMMO_1.10.3.jar | `e04a1e8f39e009e141fe8f07dd1eea85ad06c5850e63e5518618c316e3b4822179ab5bab571f1a5fc6ccf35c17de4baaae07c86e7fd9b374b6eb1f6cedd528a6` |
| Magic-11.2.4.jar | `4eb13cba74a534f6f58ef4dd4a301cac20f58299b4606ff2488c7fa7c4fc6dac69781449669acbef12a30b378771d474fdd58b9e4fa33defa59e9061aeed9e32` |
| SCore-5.26.9.17.jar | `7d023fa5973ca88acce406581eeb8378b2c14de9a77545d04f87ff79b3049de296f1d67eb0b442977b2e6b4fb5665ec344b8c274b7ccbda942fcc87fa72f57ee` |
| ExecutableItems-7.26.9.17.jar | `4d96fe9d62f8936fa9a471d118eaf4d18cee491da8f4a42bc438be8b2a85bd85a3d3508350dea48e92f2f99aae4f4602522117fea8329c802ebaef3b7e8be04d` |
| FastAsyncWorldEdit-Paper-2.16.0.jar | `add46c57209e95c700cbda1c4b25d58d4e39826cd5cbc23bfbc678e145d3424283020317544ec05587972d2a133e43715dc24dd26d51593bb3b0c4e28b7c9c4b` |
| craftbook-3.10.13.jar | `04ff7ae4ddaf732951a882096e9d0744626e0449b6d6c24c2fa4f5af02ac5241b45c8992dcf4814153c5d1a3d01051a7bb6a42bd8102fea192ca93c8513addb3` |
| ImageFrame-2026.1.4.0.jar | `2a510fa5906e26331351fb69da6b19ca08d82ffb3ea34781cde8de44eed25a18e43862e6144a3bcbc8bf2184ee3a975fe65ee10689ff07039d23076fda35f58a` |
| BackpackPlus-3.2.0-all.jar | `e2385aab904864957ec1063f4faa9c553ad8e68604cb719a74b8a3a03c7459b628f82b10e7f4a56768ee77511129a0884bda7d4168074d26cec10448ce80ff5f` |
| EssentialsX-2.22.1-dev+24-49a2f10.jar | `11564dd426f55738507fe776dbc6cf644243f37289eb34e4cb6ac83960e1b565c93f0212332bea93d1a24990c88cfc0d94e23b0cf1dafbce0a27bde38605f7b8` |
| EssentialsXSpawn-2.22.1-dev+24-49a2f10.jar | `f634b55517cc3ee9d191a275bb9093552e3312aa5f54d1c35dfddd8f90c3f92f32c10cce9049b93e4d635fa0dfe986377e507b3f7b15e59e35f56d0a7035eef7` |
| VaultUnlocked-2.20.3.jar | `0eedea1591459e7e327315b43afa834a173c8c2ae31b3b235586d31963df29a4a6c0ef4b8f3fdc746e15afd47ee50c1ff93584543b5c2ef7c2a80135dba1136a` |
| EssentialsUnlocked-1.0.0.1.jar | `c271923c87e2a1e85011e3784141f50b848c4717f9c04c9279cc03d7aaafd79ddcf73abadfdb6aac0d964be818065ee510737365feed07a2309687aa533c85b9` |
| minegames-1.0.5.jar | `54c3a6d5a5060cf3cb2016cbc3f76d7d40d2d96fd1e1e5bc1741c12b155086be10d34fdab58b75e5c3cbe0a338de75c3a6b42e6d3142341c8247b87d14d8b771` |
| EconomyShopGUI-7.3.2.jar | `128cf92056360ed4c3afaecd0ccd2a95366b3e191dc5d784753642cfe6de2344027cec42ac8e92d8c5b4608b82396c9cfedd305e2e2536b2410c2a57d5653565` |
| FEATO-Ancient-Coin-1.0.0.jar | `d4e7608d9d1f2614a6e420f3ee7e02a84b96e8c638cc9f5c6fa17f554aaaa99ef6af3d54a180a7002f0b87959ff249420c255a6bd48bfe8f81017d44e106e238` |
| FEATO-Coin-Exchange-1.1.0.jar | Release公開後にGitHub Release asset digestを記録 |
| FancyNpcs-2.12.0.jar | `f7a52c7e44d004e4235c12bf8d6936b25188ae7259b375d8b310b56538e724452805173e3781f9326c8fa794802f329c18416cbafccf5b5fab5016a628027399` |
| FancyHolograms-2.12.0.jar | `93ea248525fa2bf8efcd13456e35833c069a0bea2bdddc1cc6a61b68f00681b91f928443dbe82a974041253a9393eca8203743382063cda56c6fb39259ed4a21` |
| squaremap-paper-mc26.2-1.3.15.jar | `a6f00e0ea57268ed30b4aa2246b8ea3424f1210daab01bd47b217ec334199e792605f9419b7cfed7ed07cac20ad125593ddaf181c0ee72a129255563c75ab11e` |
| DualHorse-1.5.4.jar | `fd70684e9b3263bfc4edb9bde54a5fc1cc08c9f2ca4577434e2517dd7a3e5958029ebb0fd4090faa0545ae957531608cafe5452cb30d87f67344b28ac30e75d2` |
| BetterHorses-6.3.jar | `d54e921e073eec52dbe81542f0d06713bf1c217a645c4644caf410fcc08ebfa27723866d7de3803a2be7c3d4143c61943849dd9e959f312f8d465426d863e704` |
| Enchants+ v1.6 1.21 - 1.21.11.zip | `93e507c428287d7e8562a2ddd5a6488e47fcd76282426d683621c947f4fa8dda6a0ed605d458a1fed659ac5aa0909f01c8adb32994664788abe35fce0411083b` |
| dead-chest-4.31.0.jar | `8f39b4a11c5c4a168fe55f4a9e77e11c3aff9aa778a3a32565990e1de07b5d0fc7c28d14da1720fae08300f8874df89fd5f970c9bb796a7c19e2ceb1e3484028` |

## 26.2追加構成の起動検証（2026-09-21）

Hurricane追加前に、Paper 26.2 build 126 / Java 25で全19 Pluginを同時に有効化し、正常停止を確認しました。FancyNpcs 2.12.0、squaremap 1.3.15、DualHorse 1.5.4、Better Horses 6.3を含みます。squaremapは8123番で起動し、ValhallaMMOはja-jp、Backpack Plusはjpn、EconomyShopGUIはlang-jp.ymlを読み込みました。ExecutableItemsはemergency_returnを含む追跡アイテム1件を読み込み、EconomyShopGUIはfeato_shop 1セクション/1ショップとEssentialsX Economy接続を確認しました。Hurricaneは公式READMEの対応表記が26.1までのため、Paper 26.2での起動ログと両collision workaroundの実機動作は未検証です。

Better HorsesはProtocolLibなしでも起動しますが一部機能を無効化します。DualHorseの配布metadataは26.1.2までのため、26.2では起動確認に加えて実プレイヤーで二人乗り、再接続、馬データ保存、Better Horsesとの併用を確認してください。NPCクリック、帰還札の100G徴収・1回消費・teleport、Java/Bedrock接続はクライアント試験が必要です。

Forge Create アドオンの固定版と検証状況は [Modpack](../minecraft/forge/modpack/README.md#追加予定の-create-アドオン隔離検証待ち) を参照。

Classics Reborn の適用・復旧は [退避手順](../minecraft/forge/modpack/README.md#classics-reborn-の退避) を参照。

### Forge JVM Agent

JMX Exporter [1.7.0 公式 Java Agent](https://github.com/prometheus/jmx_exporter/releases/download/1.7.0/jmx_prometheus_javaagent-1.7.0.jar)、SHA-256 `0ad843261c567d1924a017d542e14c40f2afff523d940c25ee000742fde4b3a9`。Forge 1.20.1 / Java 17 のみ、起動時 `-javaagent`。公式 Release 掲載値と実ダウンロードを照合し、固定イメージの Java 17 隔離プロセスで Agent と主要メトリクスを確認。本番 Forge、Swarm overlay と Grafana Cloud 受信は未確認。
