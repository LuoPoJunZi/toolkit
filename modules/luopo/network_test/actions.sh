#!/usr/bin/env bash
set -euo pipefail

luopo_network_test_chatgpt_unlock() {
  luopo_network_test_run_remote "ChatGPT解锁状态检测" "https://cdn.jsdelivr.net/gh/missuo/OpenAI-Checker/openai.sh" bash
}

luopo_network_test_region_unlock() {
  luopo_network_test_run_remote "Region流媒体解锁测试" "${gh_proxy}raw.githubusercontent.com/lmc999/RegionRestrictionCheck/main/check.sh" bash
}

luopo_network_test_yeahwu_unlock() {
  luopo_network_test_run_remote "yeahwu流媒体解锁检测" "${gh_proxy}github.com/yeahwu/check/raw/main/check.sh" bash
}

luopo_network_test_xykt_quality() {
  luopo_network_test_run_remote "xykt_IP质量体检脚本" "https://IP.Check.Place" bash
}

luopo_network_test_besttrace() {
  luopo_network_test_run_remote "besttrace三网回程延迟路由测试" "${gh_proxy}raw.githubusercontent.com/zq/shell/master/autoBestTrace.sh" bash
}

luopo_network_test_mtr_trace() {
  luopo_network_test_run_remote "mtr_trace三网回程线路测试" "${gh_proxy}raw.githubusercontent.com/zhucaidan/mtr_trace/main/mtr_trace.sh" bash
}

luopo_network_test_superspeed() {
  luopo_network_test_run_remote "Superspeed三网测速" "https://git.io/superspeed_uxh" bash
}

_luopo_network_test_ensure_nexttrace() {
  local tmp_dir
  if command -v nexttrace >/dev/null 2>&1; then
    return 0
  fi
  tmp_dir="$(mktemp -d)" || return 1
  if ! luopo_network_test_download_script "https://nxtrace.org/nt" "$tmp_dir/nt.sh"; then
    rm -rf -- "$tmp_dir"
    echo "nexttrace 安装脚本下载失败。" >&2
    return 1
  fi
  bash "$tmp_dir/nt.sh"
  local rc=$?
  rm -rf -- "$tmp_dir"
  return "$rc"
}

luopo_network_test_nxtrace_fast() {
  clear
  send_stats "nxtrace快速回程测试脚本"
  set +e
  if _luopo_network_test_ensure_nexttrace; then
    nexttrace --fast-trace --tcp
  fi
  set -e
  luopo_network_test_finish
  return 0
}

luopo_network_test_nxtrace_ip() {
  local testip=""
  clear
  send_stats "nxtrace指定IP回程测试脚本"
  luopo_network_test_print_target_ip_reference
  read -r -p "输入一个指定IP或域名 (输入0取消): " testip || return 0
  if [[ "$testip" == "0" ]]; then
    return 0
  fi
  if [[ -z "$testip" ]]; then
    echo "未输入指定IP"
    luopo_network_test_finish
    return 0
  fi
  if [[ "$testip" == -* || ! "$testip" =~ ^[a-zA-Z0-9.:-]+$ ]]; then
    echo "无效的目标 IP 或域名: $testip" >&2
    luopo_network_test_finish
    return 0
  fi
  set +e
  if _luopo_network_test_ensure_nexttrace; then
    nexttrace "$testip"
  fi
  set -e
  luopo_network_test_finish
  return 0
}

luopo_network_test_ludashi() {
  luopo_network_test_run_remote "ludashi2020三网线路测试" "${gh_proxy}raw.githubusercontent.com/ludashi2020/backtrace/main/install.sh" sh
}

luopo_network_test_iabc_speedtest() {
  luopo_network_test_run_remote "i-abc多功能测速脚本" "${gh_proxy}raw.githubusercontent.com/i-abc/Speedtest/main/speedtest.sh" bash
}

luopo_network_test_netquality() {
  luopo_network_test_run_remote "网络质量测试脚本" "https://Net.Check.Place" bash
}

luopo_network_test_yabs() {
  check_swap || true
  luopo_network_test_run_remote "yabs性能测试" "https://yabs.sh" bash -i -5
}

luopo_network_test_gb5_cpu() {
  check_swap || true
  luopo_network_test_run_remote "icu/gb5 CPU性能测试脚本" "${gh_proxy}raw.githubusercontent.com/i-abc/GB5/main/gb5-test.sh" bash
}

luopo_network_test_bench() {
  luopo_network_test_run_remote "bench性能测试" "https://bench.sh" bash
}

luopo_network_test_spiritysdx() {
  luopo_network_test_run_remote "spiritysdx融合怪测评" "${gh_proxy}github.com/spiritLHLS/ecs/raw/main/ecs.sh" bash
}

luopo_network_test_nodequality() {
  luopo_network_test_run_remote "nodequality融合怪测评" "https://run.NodeQuality.com" bash
}
