#!/usr/bin/env bash
set -euo pipefail

LUOPO_NETWORK_TEST_ITEMS=(
  "##|IP及解锁状态检测"
  "1|ChatGPT 解锁状态检测|luopo_network_test_chatgpt_unlock"
  "2|Region 流媒体解锁测试|luopo_network_test_region_unlock"
  "3|yeahwu 流媒体解锁检测|luopo_network_test_yeahwu_unlock"
  "4|xykt IP质量体检脚本|luopo_network_test_xykt_quality"
  "---"
  "##|网络线路测速"
  "11|besttrace 三网回程延迟路由测试|luopo_network_test_besttrace"
  "12|mtr_trace 三网回程线路测试|luopo_network_test_mtr_trace"
  "13|Superspeed 三网测速|luopo_network_test_superspeed"
  "14|nxtrace 快速回程测试脚本|luopo_network_test_nxtrace_fast"
  "15|nxtrace 指定IP回程测试脚本|luopo_network_test_nxtrace_ip"
  "16|ludashi2020 三网线路测试|luopo_network_test_ludashi"
  "17|i-abc 多功能测速脚本|luopo_network_test_iabc_speedtest"
  "18|NetQuality 网络质量体检脚本|luopo_network_test_netquality"
  "---"
  "##|硬件性能测试"
  "21|yabs 性能测试|luopo_network_test_yabs"
  "22|icu/gb5 CPU性能测试脚本|luopo_network_test_gb5_cpu"
  "---"
  "##|综合性测试"
  "31|bench 性能测试|luopo_network_test_bench"
  "32|spiritysdx 融合怪测评|luopo_network_test_spiritysdx"
  "33|nodequality 融合怪测评|luopo_network_test_nodequality"
)
