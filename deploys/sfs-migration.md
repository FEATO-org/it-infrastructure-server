# SFS本番DBマイグレーション

対象: SFSの[マイグレーター実装PR #57](https://github.com/FEATO-org/support-feato-system/pull/57)。正式公開された同一CalVer・同一SHAのBotとmigrationイメージを用いる。実際の公開版・digestはまだ未確定のため、架空の値をComposeに固定しない。

## 初回準備（管理者）

1. SFSの正式ReleaseでMigrationイメージが公開済みであることを確認する。通常は従来どおりmainタグの最新版を使用する。
2. 指定した1台のSwarm Managerに本リポジトリと.envを配置する。以後マイグレーションとStack更新はこのmanagerのスクリプト経由に限定する。Portainerからの手動更新、別manager、旧CLIの並行操作は排他対象外である。
3. system_mariadbが起動済みで、database-networkに接続されていることを確認する。初回構築では既存手順に従いsystem側を先行して用意する。既存Volumeの初期化は行わない。
4. DB管理者が実DBにsfsデータベースがあること、Botユーザーが必要なDML権限を持つことを確認する。ない場合は別承認のうえDB・権限を準備する。既存MariaDBのMARIADB_DATABASE環境変数を変えても初期化済みVolumeには反映されない。
5. 推奨: sfs専用のmigrationユーザーとSecretを用意する。権限はsfsに限定し、SELECT・CREATE・ALTER・INDEX・REFERENCES等の必要性を隔離環境で検証する。DROPを含む生成DDLを自動適用するため、DROP等の必要なDDL権限もsfs内に限定して付与する。自動バックアップにはSELECT・SHOW VIEW・TRIGGER・EVENT・ルーチン参照等の権限も必要（実際のMariaDB版で確認）。グローバル管理権限は通常経路では付与しない。ユーザー作成・GRANTとSecret作成はDB管理者の作業とし、同一パスワードを安全に設定する。既存appユーザーとmariadb_app_passwordを暫定利用する場合は、sfsへの必要権限が既にあることを確認して明示指定する。root利用はスクリプトで拒否する。

Secretはmanagerで管理する。秘密値をGit、引数、ログに残さない。既存Secretは変更しない。専用ユーザーのパスワードを権限制限されたファイルに準備した場合:

```bash
docker secret create sfs_migration_db_password /secure/path/sfs-migration-password
```

## .env

既存のDBPASSWORD（Bot用）、MARIADB_USER（既定app）を維持し、以下を追加する。山括弧の値は実際に公開された正式版とdigestで置換する。

```dotenv
SFS_MIGRATION_DB_USER=sfs_migration
SFS_MIGRATION_DB_SECRET=sfs_migration_db_password
```

SFS_BACKUP_DIRは未指定・空の場合ともに /var/lib/feato/sfs-backups を使用する。保存先を変更する場合だけ指定する。通常はSFS_IMAGEとSFS_MIGRATION_IMAGEも指定不要。明示的に過去版を選択する場合のみ両方を同時に指定する（片方だけは不可）。

```dotenv
# 任意の上書き例（実際のCalVer・Digestに置換）
# SFS_BACKUP_DIR=/secure/sfs-backups
# SFS_IMAGE=ghcr.io/feato-org/support-feato-system:<CalVer>@sha256:<Bot digest>
# SFS_MIGRATION_IMAGE=ghcr.io/feato-org/support-feato-system:migration-<同じCalVer>@sha256:<Migration digest>
```

SFS_MIGRATION_DB_SECRETの既定はsfs_migration_db_password。暫定で既存appユーザーを使用する場合だけSFS_MIGRATION_DB_USER=app（実際のユーザー名）とSFS_MIGRATION_DB_SECRET=mariadb_app_passwordを指定する。マイグレーターはSecretファイルを読み、パスワードをサービス環境変数へ渡さない。Bot側の既存DBPASSWORD方式は変更しない。

スクリプトはmainをpullし、そのDigestのOCIラベルからCalVerを取得する。正式BotタグのDigestが一致することを確認し、同版のmigrationタグをpullする。解決した両Digestを処理中は固定し、Composeにも同じBot参照を渡す。途中でmainが更新されても対象は変わらない。さらに、docker stack configで展開されたSFSイメージが解決済みのDigest固定参照と完全一致することを、マイグレーション開始前に検査する。展開済みの設定全体やDBパスワードはログに出力しない。正式タグやMigrationイメージがない旧版は停止する。直接Compose/Portainerを更新する場合はこの解決とマイグレーションを経由しないため、通常はスクリプトを使う。BotとMigrationのCalVer、digest指定、OCI source/version/revision、Migration component/schema hashを照合する。信頼できるGHCRパッケージと正式リリースの管理が前提であり、OCIラベルだけで発行者の署名を検証するものではない。managerはlinux/amd64イメージを取得できる必要がある。

## 通常運用（自動マイグレーション）

正式版のリリースレビューでスキーマ差分を確認し、運用者がデプロイを実行することを適用承認とする。追加・削除・型変更・制約変更を含むmysqldef生成DDLをすべて自動適用する。データ消失の可能性があるため、正式版の選択には注意する。別途SQLを入力する機能はない。

```bash
sudo -E bash script/deploy_swarm.sh
```

planに差分がなければverifyだけ実行する。差分があればBotを0レプリカへ停止し、既知タスクの終了を確認、バックアップを取得、再planのハッシュを自動承認してapply、verify、通常のStack更新でBotを再開する。失敗した場合はStack更新を開始せず、停止済みBotを自動再開しない。非協調の旧CLIや外部書き込みは停止済みであることが前提。

バックアップは指定managerのSFS_BACKUP_DIR（既定 /var/lib/feato/sfs-backups）に、稼働中MariaDBのdigest固定イメージを使う単発Swarm Jobから直接保存する。対象はsfsのみ。ディレクトリごとにdump.sqlとSHA-256検査値を保持する。Secretは既存migration用のものを利用し、DBデータをサービスログへ出力しない。managerはローカルDocker Engineに接続し、Job配置可能で、保存容量が十分であること。バックアップ完了・ファイル非空・ハッシュ検証を必須とするが、毎回の隔離DBへの復元試験までは自動化しない。バックアップは自動削除しない。定期的な復元試験・別媒体への保管・容量管理は管理者が行う。

## 手動の差分確認と適用

すべてmanagerから実行する。preflight/plan/verifyはDDLを行わない。

```bash
sudo -E bash script/sfs_migration.sh preflight
sudo -E bash script/sfs_migration.sh plan
```

差分が空であればapply不要。差分がある場合は以下の順序で保守作業を行う。

1. 競馬の新規受付を停止し、未精算券・口座・台帳・管理ジョブ・配送状況を確認する。
2. Botを停止し、実行中の旧タスクがないことを確認する。旧CLIや他の書き込み主体も停止する。managerから到達不能なノード等がある場合は作業を中止する。

```bash
docker service scale app_sfs-discord-server=0
docker service ps --no-trunc app_sfs-discord-server
```

3. 整合性のあるsfsバックアップを取得し、隔離DBへの復元可能性を確認する。例としてDBが稼働しているノード上で、sfsのみを対象にダンプする（管理者による読み取り操作）。保管先はGit外、アクセス制限済みのディレクトリとする。

```bash
umask 077
db_container=$(docker ps -q --filter label=com.docker.swarm.service.name=system_mariadb)
# db_containerが稼働中のMariaDBコンテナ1件であることを確認
docker exec "$db_container" sh -c 'MYSQL_PWD="$(cat /run/secrets/mariadb_root_password)" exec mariadb-dump -u root --single-transaction --routines --events --triggers --databases sfs' > /secure/backup/sfs-before-migration.sql
```

終了コード、ファイル、隔離環境での復元を確認する。失敗したダンプを有効なバックアップとして扱わない。ダンプには機密データが含まれる。バックアップ取得以外のroot認証情報をマイグレーターに渡さない。

4. 停止・バックアップ後に再planし、SQLとplan_sha256をレビューする。

```bash
sudo -E bash script/sfs_migration.sh plan
```

5. レビュー済みハッシュと実際のバックアップ記録IDを指定しapplyする。変数は作業時だけ渡し、.envには常設しない。山括弧部分を実値に置換する。

```bash
sudo -E env MIGRATION_APPROVED_PLAN='<64桁のplan_sha256>' \
  MIGRATION_BACKUP_ID='<実在するバックアップ記録ID>' \
  MIGRATION_WRITERS_STOPPED=yes \
  bash script/sfs_migration.sh apply
sudo -E bash script/sfs_migration.sh verify
```

applyはBotサービスのreplicas=0と既知タスクの終了を検査する。初回でBotサービスが存在しない場合は許可する。他の書き込み停止やバックアップの実在、復元可能性、業務データの整合性は運用者が確認する。DDLは自動再試行しない。

6. 主要データの保全・整合性を確認した後、通常のdeploy_swarm.shを実行し、BotのログとDiscordの操作を確認して受付を再開する。

```bash
sudo -E bash script/deploy_swarm.sh
docker service ps app_sfs-discord-server
docker service logs --since 10m app_sfs-discord-server
```

## 通常デプロイのゲート

deploy_swarm.shはすべてのStack更新前に同じ固定版のplanを実行し、差分があれば停止・バックアップ・自動apply・verifyを行う。接続失敗・タグ/ラベル不整合・バックアップ失敗・適用失敗・verify失敗・失敗ジョブが残っている場合はStack更新を開始しない。マイグレーション成功後のデプロイはBotを1レプリカで再開する。SFSのみstop-first・failure_action=pauseとし、スキーマ非互換な旧イメージへの自動ロールバックを防ぐ。明示的な切り戻しは旧版互換性を確認した場合のみ行う。

このゲートは既存全Stackデプロイに適用するため、SFSの正式版公開・.env設定・DB準備が終わるまでは通常デプロイが停止する。導入前にこれらを揃える。初回system準備は別手順とする。

## ジョブと障害時の対応

Docker Engine 25以降を前提にreplicated-jobを使用する。database-networkのみ、1タスク、再起動なし、ポート公開なし、固定名feato-sfs-migration。ジョブの完了状態と終了コード、revision/schema hash、planまたはverifyの出力を照合する。成功したジョブのみ削除する。失敗・タイムアウト・中断したジョブは残す。ロックは指定manager内のflockと固定サービス名を利用する。複数managerや直接docker操作との排他は保証しない。ロックファイルを変更・削除せず、同じmanagerを使用する。

```bash
docker service ps --no-trunc feato-sfs-migration
docker service logs --raw feato-sfs-migration
```

失敗原因とタスクの停止を確認した場合に限り、管理者が `docker service rm feato-sfs-migration` でジョブを削除できる。手動verifyの差分検出でも失敗ジョブは残るので、差分確認に進む前に終了とログを確認して削除する。apply中や不明状態での削除は行わない。apply失敗時はBotを停止したまま、実DBの残差分とデータ整合性を確認し、部分適用を考慮した復旧計画を承認する。スキーマ差分ゼロだけで業務データの整合性を保証しない。

## 検証状況

SFS側PR #57の利用者報告ではMariaDB 13.0.2への空DB適用、verify、再planが成功。上記のSFS検証はDDL制限撤廃前の初期実装に対するもの。全DDLバッチ実行、自動バックアップ・適用、インフラ側のSwarmジョブ、複数ノード、既存DB更新、バックアップ復元、実際のGHCR公開は未検証。本番適用前に隔離Swarmでpreflight/plan/apply/verify、失敗時の停止、既存データ保持、認証・排他、Stackゲートを検証する。

参考: [Docker service create](https://docs.docker.com/reference/cli/docker/service/create/)、[task states](https://docs.docker.com/engine/swarm/how-swarm-mode-works/swarm-task-states/)。
