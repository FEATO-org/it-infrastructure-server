#!/usr/bin/env bash
# Source from deploy_swarm.sh or run via bash script/sfs_migration.sh MODE.
set -Eeuo pipefail

sfs_error() {
  printf 'SFS migration: %s\n' "$*" >&2
  return 1
}

sfs_lock() {
  # All maintenance and stack deployment must use the same designated manager.
  exec 9>"${SFS_DEPLOY_LOCK_FILE:-/run/lock/feato-sfs-deploy.lock}"
  flock -n 9 || sfs_error 'Another deployment or migration is running on this manager.'
}

sfs_service_exists() {
  local names
  names=$(docker service ls --format '{{.Name}}') || return 2
  if grep -Fxq -- "$1" <<< "$names"; then
    return 0
  fi
  return 1
}

sfs_assert_no_job() {
  local rc
  if sfs_service_exists feato-sfs-migration; then
    sfs_error 'Migration job already exists. Inspect its tasks and logs; do not remove a running apply.'
    return 1
  else
    rc=$?
    [[ "$rc" == 1 ]] || return "$rc"
  fi
}

# Resolve the digest reported by the successful pull, not the mutable local tag.
sfs_pull_digest() {
  local ref=$1 output digest
  output=$(docker pull --platform linux/amd64 "$ref") || return 1
  digest=$(sed -n 's/^Digest: \(sha256:[0-9a-f]\{64\}\)$/\1/p' <<< "$output")
  [[ "$digest" =~ ^sha256:[0-9a-f]{64}$ ]] ||
    { sfs_error "Cannot resolve a single digest for $ref."; return 1; }
  printf '%s\n' "$digest"
}

sfs_resolve_release() {
  local package=ghcr.io/feato-org/support-feato-system
  local bot_digest version formal_digest migration_digest
  if [[ -n "${SFS_IMAGE:-}" || -n "${SFS_MIGRATION_IMAGE:-}" ]]; then
    [[ -n "${SFS_IMAGE:-}" && -n "${SFS_MIGRATION_IMAGE:-}" ]] ||
      { sfs_error 'For an explicit version override, set both SFS_IMAGE and SFS_MIGRATION_IMAGE.'; return 1; }
  else
    bot_digest=$(sfs_pull_digest "$package:main") || return 1
    version=$(docker image inspect --format '{{index .Config.Labels "org.opencontainers.image.version"}}' "$package@$bot_digest") || return 1
    [[ "$version" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}\.[1-9][0-9]*$ ]] ||
      { sfs_error 'main does not identify a formal SFS release with a migration image.'; return 1; }
    formal_digest=$(sfs_pull_digest "$package:$version") || return 1
    [[ "$formal_digest" == "$bot_digest" ]] ||
      { sfs_error 'main and the formal Bot version do not reference the same digest.'; return 1; }
    migration_digest=$(sfs_pull_digest "$package:migration-$version") || return 1
    SFS_IMAGE="$package:$version@$bot_digest"
    SFS_MIGRATION_IMAGE="$package:migration-$version@$migration_digest"
  fi
  sfs_validate_release || return 1
  export SFS_IMAGE SFS_MIGRATION_IMAGE
  printf 'SFS release resolved: %s\nMigration image: %s\n' "$SFS_IMAGE" "$SFS_MIGRATION_IMAGE"
}

sfs_validate_release() {
  local package='ghcr.io/feato-org/support-feato-system'
  local bot=${SFS_IMAGE:-} migrator=${SFS_MIGRATION_IMAGE:-}
  local version version_pattern bot_labels migration_labels
  local bot_source bot_version bot_revision migration_source migration_version migration_revision component schema
  version_pattern='[0-9]{4}-[0-9]{2}-[0-9]{2}\.[1-9][0-9]*'
  if [[ ! "$bot" =~ ^ghcr\.io/feato-org/support-feato-system:($version_pattern)@sha256:[0-9a-f]{64}$ ]]; then
    sfs_error 'SFS_IMAGE must be a formal CalVer image pinned by digest.'
    return 1
  fi
  version=${BASH_REMATCH[1]}
  if [[ ! "$migrator" =~ ^ghcr\.io/feato-org/support-feato-system:migration-($version_pattern)@sha256:[0-9a-f]{64}$ ]] ||
     [[ "${BASH_REMATCH[1]}" != "$version" ]]; then
    sfs_error 'SFS_MIGRATION_IMAGE must be the migration image for the same CalVer, pinned by digest.'
    return 1
  fi

  docker pull --platform linux/amd64 "$bot" >/dev/null || return 1
  docker pull --platform linux/amd64 "$migrator" >/dev/null || return 1
  bot_labels=$(docker image inspect --format '{{index .Config.Labels "org.opencontainers.image.source"}} {{index .Config.Labels "org.opencontainers.image.version"}} {{index .Config.Labels "org.opencontainers.image.revision"}}' "$package@${bot##*@}") || return 1
  migration_labels=$(docker image inspect --format '{{index .Config.Labels "org.opencontainers.image.source"}} {{index .Config.Labels "org.opencontainers.image.version"}} {{index .Config.Labels "org.opencontainers.image.revision"}} {{index .Config.Labels "io.feato.sfs.component"}} {{index .Config.Labels "io.feato.sfs.schema-sha256"}}' "$package@${migrator##*@}") || return 1
  read -r bot_source bot_version bot_revision <<< "$bot_labels"
  read -r migration_source migration_version migration_revision component schema <<< "$migration_labels"
  if [[ "$bot_source" != https://github.com/FEATO-org/support-feato-system ||
        "$migration_source" != "$bot_source" ||
        "$bot_version" != "$version" || "$migration_version" != "$version" ||
        ! "$bot_revision" =~ ^[0-9a-f]{40}$ || "$migration_revision" != "$bot_revision" ||
        "$component" != migration || ! "$schema" =~ ^[0-9a-f]{64}$ ]]; then
    sfs_error 'Bot/migration OCI metadata mismatch.'
    return 1
  fi
  SFS_TARGET_REVISION=$bot_revision
  SFS_TARGET_SCHEMA=$schema
}

# docker stack config can succeed even when interpolation corrupts an image.
# Inspect only the SFS image in the rendered YAML; never print the config.
sfs_validate_stack_image() {
  local stack_file=$1
  if ! docker stack config --compose-file "$stack_file" | awk '
    /^  sfs-discord-server:[[:space:]]*$/ { inside=1; next }
    /^  [^[:space:]]/ { inside=0 }
    /^[^[:space:]]/ { inside=0 }
    inside && /^    image:/ {
      count++
      value=$0
      sub(/^    image:[[:space:]]*/, "", value)
      if (value == ENVIRON["SFS_IMAGE"]) matches++
    }
    END { exit !(count == 1 && matches == 1 && ENVIRON["SFS_IMAGE"] != "") }
  '; then
    sfs_error 'Expanded Swarm SFS image does not match the resolved digest; refusing migration and deployment.'
    return 1
  fi
}

sfs_assert_writers_stopped() {
  local rc replicas tasks task state
  if sfs_service_exists app_sfs-discord-server; then
    replicas=$(docker service inspect --format '{{.Spec.Mode.Replicated.Replicas}}' app_sfs-discord-server) || return 1
    [[ "$replicas" == 0 ]] || { sfs_error 'Scale app_sfs-discord-server to zero before apply.'; return 1; }
    tasks=$(docker service ps --no-trunc --quiet app_sfs-discord-server) || return 1
    while IFS= read -r task; do
      [[ -n "$task" ]] || continue
      state=$(docker inspect --type task --format '{{.Status.State}}' "$task") || return 1
      case "$state" in
        complete|shutdown|failed|rejected|remove) ;;
        *) sfs_error 'SFS task is not confirmed stopped.'; return 1 ;;
      esac
    done <<< "$tasks"
  else
    rc=$?
    [[ "$rc" == 1 ]] || return "$rc"
  fi
}

sfs_run_migration() {
  local mode=$1 service_id task_ids task state code logs deadline
  local user=${SFS_MIGRATION_DB_USER:-}
  local secret=${SFS_MIGRATION_DB_SECRET:-sfs_migration_db_password}
  local -a extra=()
  case "$mode" in
    preflight|plan|verify) ;;
    apply)
      if [[ ! "${MIGRATION_APPROVED_PLAN:-}" =~ ^[0-9a-f]{64}$ ||
            ! "${MIGRATION_BACKUP_ID:-}" =~ ^[a-zA-Z0-9][a-zA-Z0-9_.:-]{0,127}$ ||
            "${MIGRATION_WRITERS_STOPPED:-}" != yes ]]; then
        sfs_error 'Apply requires MIGRATION_APPROVED_PLAN, MIGRATION_BACKUP_ID and MIGRATION_WRITERS_STOPPED=yes.'
        return 1
      fi
      sfs_assert_writers_stopped || return 1
      extra+=(--env "MIGRATION_APPROVED_PLAN=$MIGRATION_APPROVED_PLAN"
        --env "MIGRATION_BACKUP_ID=$MIGRATION_BACKUP_ID"
        --env MIGRATION_WRITERS_STOPPED=yes)
      ;;
    *) sfs_error 'Use preflight, plan, apply or verify.'; return 1 ;;
  esac
  [[ "$user" =~ ^[a-zA-Z0-9_][a-zA-Z0-9_.-]*$ && "$secret" =~ ^[a-zA-Z0-9_][a-zA-Z0-9_.-]*$ ]] ||
    { sfs_error 'Set SFS_MIGRATION_DB_USER and a valid migration Secret name.'; return 1; }
  [[ "$secret" != mariadb_root_password && "$user" != root ]] ||
    { sfs_error 'Do not use MariaDB root credentials for migration.'; return 1; }

  sfs_assert_no_job || return 1
  sfs_validate_release || return 1
  docker network inspect database-network >/dev/null || return 1
  docker service inspect system_mariadb >/dev/null || return 1
  docker secret inspect "$secret" >/dev/null || return 1

  service_id=$(docker service create --quiet --detach=true \
    --name feato-sfs-migration --mode replicated-job --replicas 1 --max-concurrent 1 \
    --restart-condition none --network database-network --with-registry-auth \
    --log-driver json-file --log-opt max-size=10m --log-opt max-file=2 \
    --secret "source=$secret,target=sfs_db_password,mode=0444" \
    --env MIGRATION_DB_HOST=system_mariadb --env MIGRATION_DB_PORT=3306 \
    --env "MIGRATION_DB_USER=$user" \
    --env MIGRATION_DB_PASSWORD_FILE=/run/secrets/sfs_db_password \
    --env "MIGRATION_EXPECTED_REVISION=$SFS_TARGET_REVISION" \
    "${extra[@]}" "$SFS_MIGRATION_IMAGE" "$mode") || return 1
  sfs_wait_job "$mode" "$service_id"
}

sfs_wait_job() {
  local mode=$1 service_id=$2 task_ids task state code logs deadline
  [[ "$service_id" =~ ^[a-z0-9]+$ ]] ||
    { sfs_error 'Could not identify job; inspect feato-sfs-migration.'; return 1; }
  # Leave failed/interrupted/uncertain jobs for diagnosis. Never cancel or
  # automatically repeat DDL when the result is unknown.
  deadline=$((SECONDS + 35 * 60))
  while (( SECONDS < deadline )); do
    task_ids=$(docker service ps --no-trunc --quiet "$service_id") || return 1
    if [[ -z "$task_ids" ]]; then
      sleep 2
      continue
    fi
    if [[ ! "$task_ids" =~ ^[a-z0-9]+$ ]]; then
      sfs_error 'Unexpected number of migration tasks; inspect the retained job.'
      return 1
    fi
    task=$task_ids
    state=$(docker inspect --type task --format '{{.Status.State}}' "$task") || return 1
    case "$state" in
      complete)
        code=$(docker inspect --type task --format '{{.Status.ContainerStatus.ExitCode}}' "$task") || return 1
        logs=$(docker service logs --raw "$service_id" 2>&1) || return 1
        printf '%s\n' "$logs"
        [[ "$code" == 0 ]] || { sfs_error 'Migration task exited unsuccessfully.'; return 1; }
        if [[ "$mode" == backup ]]; then
          grep -Fxq 'backup_complete=yes' <<< "$logs" || return 1
        else
        grep -Fq "revision=$SFS_TARGET_REVISION schema_sha256=$SFS_TARGET_SCHEMA " <<< "$logs" ||
          { sfs_error 'Job output did not confirm the expected revision/schema.'; return 1; }
        if [[ "$mode" == verify || "$mode" == apply ]]; then
          grep -Fxq 'schema_diff=empty' <<< "$logs" ||
            { sfs_error 'Job output did not confirm an empty schema diff.'; return 1; }
        elif [[ "$mode" == plan ]]; then
          grep -Eq '^plan_sha256=[0-9a-f]{64}$' <<< "$logs" ||
            { sfs_error 'Job output did not confirm a plan hash.'; return 1; }
        fi
        fi
        if [[ "$mode" == plan ]]; then
          SFS_LAST_PLAN=$(sed -n 's/^plan_sha256=//p' <<< "$logs")
          [[ "$SFS_LAST_PLAN" =~ ^[0-9a-f]{64}$ ]] || return 1
          SFS_PLAN_EMPTY=no
          if grep -Fxq -- '-- Nothing is modified --' <<< "$logs"; then SFS_PLAN_EMPTY=yes; fi
        fi
        docker service rm "$service_id" >/dev/null || return 1
        return 0
        ;;
      failed|rejected|shutdown|remove|orphaned)
        docker service logs --raw "$service_id" >&2 || true
        sfs_error "Migration $mode failed ($state); job retained. Do not deploy."
        return 1
        ;;
      *) sleep 2 ;;
    esac
  done
  sfs_error 'Timed out; job retained. Inspect its state before any retry or deployment.'
}

# The backup job writes directly to the designated manager, never to Swarm logs.
sfs_backup() {
  local root=${SFS_BACKUP_DIR:-/var/lib/feato/sfs-backups}
  local backup_dir node image service_id
  local secret=${SFS_MIGRATION_DB_SECRET:-sfs_migration_db_password}
  local user=${SFS_MIGRATION_DB_USER:-}
  [[ "$root" == /* && "$root" != *,* && "$root" != *$'\n'* ]] ||
    { sfs_error 'Invalid SFS_BACKUP_DIR.'; return 1; }
  sfs_assert_no_job || return 1
  sfs_assert_writers_stopped || return 1
  node=$(docker info --format '{{.Swarm.NodeID}}') || return 1
  [[ "$node" =~ ^[a-z0-9]+$ ]] || return 1
  image=$(docker service inspect --format '{{.Spec.TaskTemplate.ContainerSpec.Image}}' system_mariadb) || return 1
  [[ "$image" =~ @sha256:[0-9a-f]{64}$ ]] ||
    { sfs_error 'MariaDB service image must have a resolved digest for backup.'; return 1; }
  (umask 077; mkdir -p -- "$root") || return 1
  [[ -d "$root" && ! -L "$root" ]] || return 1
  backup_dir=$(mktemp -d "$root/sfs-$(date -u +%Y%m%dT%H%M%SZ)-XXXXXXXX") || return 1
  SFS_BACKUP_ID=${backup_dir##*/}
  service_id=$(docker service create --quiet --detach=true \
    --name feato-sfs-migration --mode replicated-job --replicas 1 --max-concurrent 1 \
    --restart-condition none --constraint "node.id==$node" --network database-network \
    --with-registry-auth --log-driver json-file \
    --secret "source=$secret,target=sfs_db_password,mode=0400" \
    --mount "type=bind,source=$backup_dir,target=/backup" \
    --user 0 --env "BACKUP_DB_USER=$user" --entrypoint /bin/sh "$image" -ec '
      umask 077
      MYSQL_PWD=$(cat /run/secrets/sfs_db_password)
      export MYSQL_PWD
      mariadb-dump --host=system_mariadb --port=3306 --user="$BACKUP_DB_USER" \
        --single-transaction --skip-lock-tables --routines --events --triggers --databases sfs \
        > /backup/dump.sql.partial
      test -s /backup/dump.sql.partial
      mv /backup/dump.sql.partial /backup/dump.sql
      echo backup_complete=yes
    ') || return 1
  sfs_wait_job backup "$service_id" || return 1
  [[ -s "$backup_dir/dump.sql" ]] || { sfs_error 'Backup file missing or empty.'; return 1; }
  (cd "$backup_dir" && umask 077 && sha256sum dump.sql > dump.sql.sha256 && sha256sum -c dump.sql.sha256) || return 1
  printf 'SFS backup saved: %s\n' "$backup_dir"
}

sfs_stop_bot() {
  local rc deadline
  if sfs_service_exists app_sfs-discord-server; then
    docker service scale --detach=true app_sfs-discord-server=0 || return 1
  else
    rc=$?
    [[ "$rc" == 1 ]] || return "$rc"
  fi
  deadline=$((SECONDS + 300))
  until sfs_assert_writers_stopped >/dev/null 2>&1; do
    (( SECONDS < deadline )) || { sfs_error 'Bot stop not confirmed; refusing migration.'; return 1; }
    sleep 2
  done
}

# Automatic migration is authorized by running the deployment script.
# All SQL comes from the release-pinned migration image; no external SQL input.
sfs_auto_migrate() {
  sfs_run_migration plan || return 1
  if [[ "$SFS_PLAN_EMPTY" == yes ]]; then
    sfs_run_migration verify
    return
  fi
  printf '%s\n' 'SFS schema changes detected; stopping Bot and backing up sfs.'
  sfs_stop_bot || return 1
  sfs_backup || return 1
  sfs_run_migration plan || return 1
  if [[ "$SFS_PLAN_EMPTY" != yes ]]; then
    MIGRATION_APPROVED_PLAN="$SFS_LAST_PLAN" \
      MIGRATION_BACKUP_ID="$SFS_BACKUP_ID" \
      MIGRATION_WRITERS_STOPPED=yes \
      sfs_run_migration apply || return 1
  fi
  sfs_run_migration verify
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  [[ $# == 1 ]] || { sfs_error 'Usage: bash script/sfs_migration.sh preflight|plan|apply|verify'; exit 1; }
  repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
  if [[ -f "${ENV_FILE:-$repo_root/.env}" ]]; then
    set -a
    # shellcheck source=/dev/null
    source "${ENV_FILE:-$repo_root/.env}"
    set +a
  fi
  [[ "$(docker info --format '{{.Swarm.ControlAvailable}}')" == true ]] ||
    { sfs_error 'Run on the designated Swarm manager.'; exit 1; }
  sfs_lock
  sfs_resolve_release
  sfs_run_migration "$1"
fi
