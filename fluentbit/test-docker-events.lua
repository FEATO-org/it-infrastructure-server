-- Run from repository root with Lua 5.1+ / LuaJIT.
dofile("fluentbit/discord.lua")
local function has(s, needle)
  assert(s:find(needle, 1, true), needle .. " missing: " .. s)
end
local function split(chunk)
  return { split_docker_events("events.docker.raw", 1, {event=chunk}) }
end
assert(split('{"Type":"con')[1] == -1)
local framed = split('tainer"}\n{"Type":"network"}\n')
assert(framed[1] == 2 and #framed[3] == 2)
assert(framed[3][1].event == '{"Type":"container"}')
assert(framed[3][2].event == '{"Type":"network"}')
assert(split(string.rep("x", 1024*1024+1))[1] == -1)
local recovered = split('\n{"ok":true}\n')
assert(recovered[1] == 2 and recovered[3][1].event == '{"ok":true}')

local function event(action, id, time, extras, slot)
  local attrs = {
    name = "app_example." .. (slot or 1) .. ".task",
    ["com.docker.swarm.service.name"] = "app_example",
    ["com.docker.swarm.service.id"] = "service-id",
    ["com.docker.swarm.task.name"] = "app_example." .. (slot or 1),
    ["com.docker.swarm.task.id"] = "task",
  }
  for k,v in pairs(extras or {}) do attrs[k]=v end
  return {process_docker_event("events.docker.raw", time, {
    Type="container", Action=action, time=time, Actor={ID=id, Attributes=attrs}
  })}
end
local function notice(result, route, title, id)
  assert(result[1] == 2 and result[3].route == route)
  has(result[3].body, title)
  has(result[3].body, "ノード名")
  has(result[3].body, id:sub(1,12))
  has(result[3].body, "JST")
  return result[3].body
end
local a,b,c,d = string.rep("a",64),string.rep("b",64),string.rep("c",64),string.rep("d",64)
notice(event("start",a,1000), "notify", "コンテナ起動", a)
assert(event("kill",a,1001,{signal="15"})[1] == -1)
has(notice(event("die",a,1002,{exitCode="143"}),"notify","コンテナ終了",a),"SIGTERM")
event("start",a,1010)
has(notice(event("die",a,1011,{exitCode="137"}),"error","異常終了",a),"原因不明")
event("start",b,1012)
notice(event("oom",b,1013),"error","OOM発生",b)
has(notice(event("die",b,1014,{exitCode="137"}),"error","異常終了",b),"OOM発生後")
event("start",c,1015)
has(notice(event("die",c,1016,{exitCode="1"}),"error","再起動ループ検知",c),"3回")
assert(event("start",d,1017)[1] == -1)
assert(event("die",d,1018,{exitCode="1"})[1] == -1)
-- Same service, different replica must not inherit loop state.
notice(event("start",a,1019,nil,2),"notify","コンテナ起動",a)
notice(event("health_status: unhealthy",a,1020,nil,2),"error","ヘルスチェック異常",a)
has(notice(event("die",a,1021,{exitCode="0"},2),"error","異常終了",a),"ヘルスチェック異常後")
event("start",a,1022,nil,2)
notice(event("health_status: healthy",a,1023,nil,2),"notify","ヘルスチェック正常",a)
assert(event("health_status: healthy",a,1024,nil,2)[1] == -1)
-- No automatic recovery; a later start after a quiet window is ordinary.
notice(event("start",b,1400),"notify","コンテナ起動",b)
print("docker event fixtures passed")
