#!/usr/bin/env bash
# The control group: bash + socat render the same /users page, no BASIC involved.
# If Laravel BASIC is slow, this tells you how much of it is BASIC's fault.
export LC_ALL=C
IFS= read -r -t 10 line || exit 0
while IFS= read -r -t 10 h; do h=${h%$'\r'}; [ -z "$h" ] && break; done
path=${line#* }; path=${path%% *}
esc() { local s=$1; s=${s//&/&amp;}; s=${s//</&lt;}; s=${s//>/&gt;}; s=${s//\"/&quot;}; printf '%s' "$s"; }
if [ "$path" != "/users" ]; then
  printf 'HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\nConnection: close\r\n\r\n'; exit 0
fi
rows=""; n=0
{
  IFS= read -r _
  while IFS=, read -r id name _ machine since; do
    [ -n "$id" ] || continue
    n=$((n + 1))
    rows+="<tr><td>$id</td><td><a href=\"/users/$id\">$(esc "$name")</a></td><td>$(esc "$machine")</td><td>$(esc "$since")</td></tr>"
  done
} < /data/users.csv
body="<!doctype html><html><head><meta charset=\"utf-8\"><title>Users</title></head><body><h1>LIST USERS ($n ROWS)</h1><table><tr><th>ID</th><th>NAME</th><th>MACHINE</th><th>SINCE</th></tr>$rows</table></body></html>"
printf 'HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: %s\r\nConnection: close\r\n\r\n%s' "${#body}" "$body"
