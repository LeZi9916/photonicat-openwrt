#!/bin/sh
# Optional WSL helper: import the Windows system proxy into this shell.
#
#   source scripts/wsl-env.sh
#   winproxy-status / winproxy-refresh
#
# Not needed for 'make download' any more - the ImmortalWrt mirror in
# scripts/localmirrors is fast without a proxy, and scripts/download.pl now
# aborts stalled transfers. Keep this for git clones / other tools that need
# to reach hosts blocked from a direct connection.

# ===== Windows 系统代理自动导入（WSL） =====
# 读取 Windows 注册表里的"系统代理"设置（Clash / v2rayN / Windows 设置都写这里），
# 换算成 WSL 里可达的地址后导出；在 Windows 里切换代理后，新开 shell 即生效。
#   winproxy-status                查看解析结果
#   winproxy-refresh               强制重新探测
#   WIN_PROXY_FALLBACK=host:port   兜底代理（默认 192.168.31.8:10809，设为空则关闭）
#   WINPROXY_TTL=秒                探测结果缓存时间（默认 600）
__winproxy_key='HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings'
__winproxy_dir="${XDG_CACHE_HOME:-$HOME/.cache}"
__winproxy_ttl="${WINPROXY_TTL:-600}"
__winproxy_fallback="${WIN_PROXY_FALLBACK-192.168.31.8:10809}"
__WINPROXY_ACTIVE=''

__winproxy_field() { sed -n "s/^ *$1 *REG_[A-Z_]* *//p" | head -1; }

__winproxy_probe() {
	[ -n "$1" ] && [ -n "$2" ] || return 1
	timeout 1 bash -c "exec 3<>/dev/tcp/$1/$2" 2>/dev/null
}

__winproxy_hostip() {
	local f="$__winproxy_dir/winproxy.host" ip=''
	if [ "$1" != force ] && [ -s "$f" ] \
	   && [ $(( $(date +%s) - $(stat -c %Y "$f" 2>/dev/null || echo 0) )) -lt 86400 ]; then
		read -r ip < "$f"
	fi
	if [ -z "$ip" ]; then
		ip=$(timeout 15 powershell.exe -NoProfile -NonInteractive -Command \
			'(Find-NetRoute -RemoteIPAddress 1.1.1.1).IPAddress[0]' 2>/dev/null | tr -d '\r\n ')
		[ -n "$ip" ] && printf '%s\n' "$ip" > "$f"
	fi
	printf '%s' "$ip"
}

__winproxy_load() {
	command -v reg.exe >/dev/null 2>&1 || return 0
	local dump enable server override hp tag cache resolved='' ctag chp cand gw host port
	dump=$(timeout 5 reg.exe query "$__winproxy_key" 2>/dev/null | tr -d '\r') || return 0
	enable=$(printf '%s\n' "$dump" | __winproxy_field ProxyEnable)
	server=$(printf '%s\n' "$dump" | __winproxy_field ProxyServer)
	override=$(printf '%s\n' "$dump" | __winproxy_field ProxyOverride)

	if [ "$enable" != '0x1' ] || [ -z "$server" ]; then
		unset ALL_PROXY all_proxy http_proxy https_proxy ftp_proxy HTTP_PROXY HTTPS_PROXY
		__WINPROXY_ACTIVE=''
		return 0
	fi

	case "$server" in
		*=*) hp=$(printf '%s' "$server" | tr ';' '\n' | sed -n 's/^http=//p' | head -1)
		     [ -z "$hp" ] && hp=$(printf '%s' "$server" | tr ';' '\n' | sed -n 's/^https=//p' | head -1) ;;
		*)   hp=$server ;;
	esac

	mkdir -p "$__winproxy_dir"
	cache="$__winproxy_dir/winproxy.resolved"
	tag="$enable|$server"
	if [ -s "$cache" ] \
	   && [ $(( $(date +%s) - $(stat -c %Y "$cache" 2>/dev/null || echo 0) )) -lt "$__winproxy_ttl" ]; then
		IFS='|' read -r ctag cserver chp < "$cache"
		[ "$ctag|$cserver" = "$tag" ] && resolved=$chp
	fi

	if [ -z "$resolved" ]; then
		local cands=()
		host=${hp%:*}; port=${hp##*:}
		case "$host" in
			127.0.0.1|localhost|::1|'[::1]')
				cands+=("$(__winproxy_hostip):$port")
				gw=$(ip route show default 2>/dev/null | awk '{print $3; exit}')
				[ -n "$gw" ] && cands+=("$gw:$port")
				;;
			*) cands+=("$hp") ;;
		esac
		[ -n "$__winproxy_fallback" ] && cands+=("$__winproxy_fallback")
		for cand in "${cands[@]}"; do
			[ -n "$cand" ] || continue
			if __winproxy_probe "${cand%:*}" "${cand##*:}"; then resolved=$cand; break; fi
		done
		[ -z "$resolved" ] && resolved=$hp
		printf '%s|%s\n' "$tag" "$resolved" > "$cache"
	fi

	export ALL_PROXY="http://$resolved"
	export http_proxy="$ALL_PROXY" https_proxy="$ALL_PROXY" ftp_proxy="$ALL_PROXY"
	export HTTP_PROXY="$ALL_PROXY" HTTPS_PROXY="$ALL_PROXY"

	if [ -n "$override" ]; then
		export no_proxy="$(printf '%s' "$override" | tr ';' ',' \
			| sed -e 's/<local>/localhost,127.0.0.1,::1/g' -e 's/\*\.//g' \
			| tr ',' '\n' | sed '/^$/d' | awk '!seen[$0]++' | paste -sd, -)"
		export NO_PROXY="$no_proxy"
	fi
	__WINPROXY_ACTIVE="$resolved"
}

winproxy-status() {
	local dump
	dump=$(timeout 5 reg.exe query "$__winproxy_key" 2>/dev/null | tr -d '\r')
	printf 'Windows 系统代理 : %s (ProxyEnable=%s)\n' \
		"$(printf '%s\n' "$dump" | __winproxy_field ProxyServer)" \
		"$(printf '%s\n' "$dump" | __winproxy_field ProxyEnable)"
	printf 'Windows 主机 IP  : %s\n' "$(__winproxy_hostip)"
	printf 'WSL 实际使用     : %s\n' "${__WINPROXY_ACTIVE:-（未启用）}"
	printf 'http_proxy       : %s\n' "${http_proxy:-（空）}"
	printf 'no_proxy         : %s\n' "${no_proxy:-（空）}"
}

winproxy-refresh() {
	rm -f "$__winproxy_dir/winproxy.resolved" "$__winproxy_dir/winproxy.host"
	__winproxy_load
	winproxy-status
}

__winproxy_load
