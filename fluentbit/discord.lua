local CHAT_LIMIT = 1900
local ERROR_LIMIT = 1800
local DEATH_PREFIXES = {
  "was slain", "was shot", "was squashed", "was pummeled", "was pricked",
  "was impaled", "was fireballed", "was roasted", "was blown", "was struck",
  "was killed", "was doomed", "was hurt", "was drowned", "was suffocated",
  "was burned", "fell", "drowned", "starved", "withered", "blew up",
  "hit the ground", "went up in flames", "froze to death", "tried to swim",
  "experienced kinetic energy", "walked into",
}

local function json_string(value)
  value = value:gsub("\\", "\\\\")
  value = value:gsub('"', '\\"')
  value = value:gsub("\b", "\\b")
  value = value:gsub("\f", "\\f")
  value = value:gsub("\n", "\\n")
  value = value:gsub("\r", "\\r")
  value = value:gsub("\t", "\\t")
  value = value:gsub("[%z\1-\8\11\12\14-\31]", function(character)
    return string.format("\\u%04x", character:byte())
  end)
  return '"' .. value .. '"'
end

local function truncate(value, limit)
  if #value <= limit then return value end
  local end_index = limit - 3
  while end_index > 0 and value:byte(end_index) >= 128 and value:byte(end_index) < 192 do
    end_index = end_index - 1
  end
  return value:sub(1, end_index) .. "..."
end

local function parse_log(log)
  local time, thread, level, message = log:match("^%[(%d%d:%d%d:%d%d)%] %[([^/%]]+)/([A-Z]+)%]: (.*)$")
  if not level then
    time, thread, level, message = log:match("^%[(%d%d:%d%d:%d%d)%] %[([^/%]]+)/([A-Z]+)%] %[[^%]]+%]: (.*)$")
  end
  if not level then return nil end
  return { time = time, thread = thread, level = level, message = message }
end

local function classify_event(entry)
  if entry.level == "ERROR" then return "ERROR", entry.message end
  if entry.level ~= "INFO" then return nil end
  local player, chat = entry.message:match("^<([^>]+)> (.*)$")
  if player then return "CHAT", { player = player, message = chat } end
  player = entry.message:match("^(.+) joined the game$")
  if player then return "PLAYER_JOIN", player end
  player = entry.message:match("^(.+) left the game$")
  if player then return "PLAYER_LEAVE", player end
  local death_player, death_detail = entry.message:match("^([%w_]+) (.+)$")
  if death_player then
    for _, prefix in ipairs(DEATH_PREFIXES) do
      local following = death_detail:sub(#prefix + 1, #prefix + 1)
      if death_detail:sub(1, #prefix) == prefix and (following == "" or following == " " or following == "(") then
        return "PLAYER_DEATH", entry.message
      end
    end
  end
  local version = entry.message:match("^Starting minecraft server version (.+)$")
  if version then return "SERVER_STARTING", version end
  local duration = entry.message:match('^Done %(([%d%.]+)s%)! For help, type "help"$')
  if duration then return "SERVER_STARTED", duration end
  if entry.message == "Stopping server" then return "SERVER_STOPPING" end
end

local function build_payload(event, value)
  local content
  local title
  local description
  local color
  if event == "CHAT" then
    content = "**" .. value.player .. "**: " .. truncate(value.message, CHAT_LIMIT - #value.player - 6)
  elseif event == "PLAYER_JOIN" then
    title, description, color = "🟢 プレイヤー参加", "**" .. value .. "** がサーバーに参加しました", 0x57F287
  elseif event == "PLAYER_LEAVE" then
    title, description, color = "⚫ プレイヤー退出", "**" .. value .. "** がサーバーから退出しました", 0x99AAB5
  elseif event == "PLAYER_DEATH" then
    title, description, color = "💀 プレイヤー死亡", value, 0x992D22
  elseif event == "SERVER_STARTING" then
    title, description, color = "🟡 サーバー起動中", "Minecraft **" .. value .. "** を起動しています", 0xFEE75C
  elseif event == "SERVER_STARTED" then
    title, description, color = "✅ サーバー起動完了", "Minecraftサーバーが起動しました\n起動時間: **" .. value .. " 秒**", 0x57F287
  elseif event == "SERVER_STOPPING" then
    title, description, color = "🟠 サーバー停止中", "Minecraftサーバーを停止しています", 0xE67E22
  elseif event == "ERROR" then
    title, description, color = "🚨 Minecraft ERROR", "```text\n" .. truncate(value, ERROR_LIMIT) .. "\n```", 0xED4245
  end
  local payload = '{"allowed_mentions":{"parse":[]}'
  if content then
    payload = payload .. ',"content":' .. json_string(content)
  else
    payload = payload .. ',"embeds":[{"title":' .. json_string(title) .. ',"description":' .. json_string(description) .. ',"color":' .. color .. "}]"
  end
  return payload .. "}"
end

function process_minecraft_log(tag, timestamp, record)
  local entry = parse_log(record.log or "")
  if not entry then return -1, timestamp, record end
  local event, value = classify_event(entry)
  if not event then return -1, timestamp, record end
  return 2, timestamp, {
    body = build_payload(event, value),
    headers = { ["Content-Type"] = "application/json" },
    route = event == "ERROR" and "error" or "notify",
  }
end


-- docker_events in Fluent Bit 5.2 reads arbitrary socket chunks. Frame the
-- newline-delimited stream before the JSON parser; bound unfinished records.
local MAX_EVENT_BYTES = 1024 * 1024
local docker_fragment = ""
local discard_fragment = false

function split_docker_events(tag, timestamp, record)
  if type(record.event) ~= "string" then return -1, timestamp, record end
  local chunk = record.event
  local records = {}
  local pos = 1
  while pos <= #chunk do
    local newline = chunk:find("\n", pos, true)
    local part = chunk:sub(pos, newline and newline - 1 or #chunk)
    if not discard_fragment then
      if #docker_fragment + #part > MAX_EVENT_BYTES then
        docker_fragment = ""
        discard_fragment = true
      else
        docker_fragment = docker_fragment .. part
      end
    end
    if not newline then break end
    if not discard_fragment and docker_fragment:match("^%s*{") then
      records[#records + 1] = { event = docker_fragment }
    end
    docker_fragment = ""
    discard_fragment = false
    pos = newline + 1
  end
  if #records == 0 then return -1, timestamp, record end
  return 2, timestamp, records
end

local WINDOW = 300
local LOOP_THRESHOLD = 3
local CACHE_TTL = 86400
local CACHE_MAX = 2048
local MAX_FAILURES = 1024
local containers = {}
local loops = {}
local last_cleanup = 0

local function cleanup_cache(cache, now)
  for key, value in pairs(cache) do
    if now - value.seen > CACHE_TTL then cache[key] = nil end
  end
end

local function bounded_state(cache, key, now)
  local state = cache[key]
  if not state then
    local count, oldest_key, oldest = 0, nil, math.huge
    for k, v in pairs(cache) do
      count = count + 1
      if v.seen < oldest then oldest_key, oldest = k, v.seen end
    end
    if count >= CACHE_MAX then cache[oldest_key] = nil end
    state = {}
    cache[key] = state
  end
  state.seen = now
  return state
end

local function nonempty(value)
  return type(value) == "string" and value ~= ""
end

local function identity_key(attrs, id)
  local service_id = attrs["com.docker.swarm.service.id"]
  local service = attrs["com.docker.swarm.service.name"]
  local task = attrs["com.docker.swarm.task.name"]
  local task_id = attrs["com.docker.swarm.task.id"]
  if nonempty(service_id) and nonempty(service) then
    if not nonempty(task) then task = attrs.name end
    if nonempty(task) and nonempty(task_id) then
      local suffix = "." .. task_id
      if task:sub(-#suffix) == suffix then task = task:sub(1, -#suffix - 1) end
    end
    local prefix = service .. "."
    if nonempty(task) and task:sub(1, #prefix) == prefix then
      local slot = task:sub(#prefix + 1)
      if slot:match("^%d+$") or (nonempty(attrs["com.docker.swarm.node.id"]) and
          slot == attrs["com.docker.swarm.node.id"]) then
        return service_id .. ":" .. slot
      end
    end
  end
  -- Missing/unrecognised Swarm metadata must not merge different replicas.
  return "container:" .. id
end

local function container_payload(title, description, color, attrs, id, when)
  local service = attrs["com.docker.swarm.service.name"]
  local name = nonempty(service) and service or (nonempty(attrs.name) and attrs.name or "不明")
  local label = nonempty(service) and "サービス名" or "コンテナ名"
  local node = os.getenv("HOST_NODE_NAME") or "不明"
  local mode = os.getenv("APP_MODE") or "不明"
  local body = "**" .. label .. "**: " .. truncate(name, 250) ..
    "\n**ノード名**: " .. truncate(node, 250) ..
    "\n**コンテナID**: " .. id:sub(1, 12)
  if description then body = body .. "\n" .. description end
  local footer = truncate(mode, 100) .. " | Docker Engine | " ..
    os.date("!%Y/%m/%d %H:%M:%S", when + 9 * 3600) .. " JST"
  return '{"allowed_mentions":{"parse":[]},"embeds":[{"title":' .. json_string(title) ..
    ',"description":' .. json_string(body) .. ',"color":' .. color ..
    ',"footer":{"text":' .. json_string(footer) .. '}}]}'
end

local function notification(timestamp, title, description, color, route, attrs, id, when)
  return 2, timestamp, {
    body = container_payload(title, description, color, attrs, id, when),
    headers = { ["Content-Type"] = "application/json" },
    route = route,
  }
end

local function exit_reason(state, code, when)
  local function recent(t)
    return t and when >= t and when - t <= WINDOW
  end
  if recent(state.oom) then return "OOM発生後の終了", true end
  if state.health == "unhealthy" then return "ヘルスチェック異常後の終了", true end
  if code == 0 then return "正常終了", false end
  if code == 143 and recent(state.term) then return "SIGTERMによる終了と推定", false end
  if code == 137 then
    if recent(state.term) and recent(state.kill) and state.kill >= state.term then
      return "停止タイムアウトの可能性（SIGTERM → SIGKILL）", true
    end
    if recent(state.kill) then return "SIGKILLによる終了と推定", true end
    return "SIGKILL相当・原因不明", true
  end
  if code == 139 then return "セグメンテーション違反の可能性", true end
  if code == 134 then return "SIGABRTによる異常終了の可能性", true end
  if code == 130 then return "SIGINTによる終了の可能性", false end
  if code == 143 then return "SIGTERM相当・原因不明", true end
  if code == nil then return "終了理由不明", true end
  return "プロセス異常終了", true
end

local function loop_for(key, now, when)
  local loop = loops[key]
  if loop and loop.last_failure and when - loop.last_failure > WINDOW then
    loops[key] = nil
    loop = nil
  end
  if not loop then loop = bounded_state(loops, key, now) end
  loop.seen = now
  return loop
end

local function count_failure(loop, when, id)
  if loop.last_failure and when < loop.last_failure then return nil end
  -- Require an observed start between failures; never infer a restart from
  -- separate failures alone.
  if loop.last_failure and not loop.started then
    loop.failures, loop.active, loop.last_notice = nil, nil, nil
  end
  local failures = loop.failures or {}
  local kept = {}
  for _, t in ipairs(failures) do
    if when - t <= WINDOW then kept[#kept + 1] = t end
  end
  kept[#kept + 1] = when
  if #kept > MAX_FAILURES then table.remove(kept, 1) end
  loop.failures = kept
  loop.last_failure = when
  loop.started = false
  loop.last_id = id
  local was_active = loop.active
  if #kept >= LOOP_THRESHOLD then loop.active = true end
  if loop.active and (not was_active or not loop.last_notice or when - loop.last_notice >= WINDOW) then
    loop.last_notice = when
    return was_active and "継続" or "検知"
  end
  return nil
end

function process_docker_event(tag, timestamp, record)
  if record.Type ~= "container" or type(record.Actor) ~= "table" then
    return -1, timestamp, record
  end
  local attrs, id = record.Actor.Attributes, record.Actor.ID
  if type(attrs) ~= "table" or not nonempty(id) or not id:match("^[0-9a-f]+$") then
    return -1, timestamp, record
  end
  local action = record.Action
  if action ~= "start" and action ~= "die" and action ~= "oom" and action ~= "kill" and
     action ~= "destroy" and action ~= "health_status: healthy" and action ~= "health_status: unhealthy" then
    return -1, timestamp, record
  end
  local now = os.time()
  local when = tonumber(record.time) or tonumber(timestamp) or now
  if when < 0 or when > 4102444800 then when = now end
  when = math.floor(when)
  if now - last_cleanup >= 60 then
    cleanup_cache(containers, now)
    cleanup_cache(loops, now)
    last_cleanup = now
  end
  local state = bounded_state(containers, id, now)
  local key = identity_key(attrs, id)

  if action == "destroy" then
    containers[id] = nil
    return -1, timestamp, record
  elseif action == "kill" then
    local signal = tostring(attrs.signal or "")
    if signal == "15" or signal == "SIGTERM" then state.term = when
    elseif signal == "9" or signal == "SIGKILL" then state.kill = when end
    state.signal = signal
    state.signal_time = when
    return -1, timestamp, record
  elseif action == "oom" then
    state.oom = when
    return notification(timestamp, "🚨 コンテナ OOM発生", "Docker EngineがOOMを検知しました。",
      0xED4245, "error", attrs, id, when)
  elseif action == "start" then
    containers[id] = { seen = now }
    local loop = loop_for(key, now, when)
    if loop.last_failure and when >= loop.last_failure then loop.started = true end
    if loop.active then return -1, timestamp, record end
    return notification(timestamp, "🟢 コンテナ起動", nil, 0x57F287, "notify", attrs, id, when)
  elseif action == "health_status: healthy" or action == "health_status: unhealthy" then
    local health = action == "health_status: healthy" and "healthy" or "unhealthy"
    if state.health == health then return -1, timestamp, record end
    state.health = health
    if health == "healthy" then
      return notification(timestamp, "🟢 コンテナ ヘルスチェック正常", "**状態**: healthy",
        0x57F287, "notify", attrs, id, when)
    end
    return notification(timestamp, "🟠 コンテナ ヘルスチェック異常", "**状態**: unhealthy",
      0xE67E22, "error", attrs, id, when)
  end

  if state.exited then return -1, timestamp, record end
  state.exited = true
  local code = tonumber(attrs.exitCode)
  local reason, abnormal = exit_reason(state, code, when)
  local detail = "**終了コード**: " .. (code and tostring(code) or "不明") ..
    "\n**終了理由**: " .. reason
  if state.signal_time and when >= state.signal_time and when - state.signal_time <= WINDOW
      and nonempty(state.signal) then
    detail = detail .. "\n**検知シグナル**: " .. truncate(state.signal, 40)
  end
  if abnormal then
    local loop = loop_for(key, now, when)
    local status = count_failure(loop, when, id)
    if status then
      local count = #loop.failures
      detail = detail .. "\n**直近5分の異常終了回数**: " ..
        (count == MAX_FAILURES and "1024回以上" or tostring(count) .. "回") ..
        "\n**観測時間**: " .. tostring(when - loop.failures[1]) .. "秒"
      return notification(timestamp, "🚨 コンテナ再起動ループ" .. status, detail,
        0xED4245, "error", attrs, id, when)
    end
    if loop.active and not state.oom then return -1, timestamp, record end
  else
    loops[key] = nil
  end
  return notification(timestamp, abnormal and "🔴 コンテナ異常終了" or "🟡 コンテナ終了",
    detail, abnormal and 0xED4245 or 0xFEE75C, abnormal and "error" or "notify", attrs, id, when)
end
