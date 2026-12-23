"""Weekly Johto resource review, using five-minute samples across rollouts."""

import http.client
import json
import sys
import time
from collections.abc import Iterable
from urllib.parse import urlencode

Values = dict[str, float]

prometheus = http.client.HTTPConnection(sys.argv[1], 3020, timeout=45)
now = int(time.time())


def query(expression: str, *labels: str) -> Values:
    params = urlencode({"query": expression, "time": now})
    prometheus.request("GET", f"/api/v1/query?{params}")
    response = json.load(prometheus.getresponse())
    if response["status"] != "success":
        raise RuntimeError(response["error"])
    return {
        "/".join(row["metric"][key] for key in labels): float(row["value"][1])
        for row in response["data"]["result"]
    }


def containers(expression: str) -> Values:
    return query(expression, "namespace", "workload", "container")


def workload(metric: str) -> str:
    # Size one replica, including the busiest replica during a rollout.
    return (
        f"max by(namespace,workload,container) (({metric}) "
        "* on(cluster,namespace,pod) group_left(workload) pod_workload_info)"
    )


def percentile(metric: str, fraction: float = 0.95) -> Values:
    return containers(f"quantile_over_time({fraction}, ({workload(metric)})[7d:5m])")


def table(columns: dict[str, Values], keys: Iterable[str]) -> None:
    print("name", *columns, sep="\t")
    for key in sorted(keys):
        print(
            key,
            *(
                f"{values[key]:.1f}" if key in values else "-"
                for values in columns.values()
            ),
            sep="\t",
        )


print(time.strftime("Week ending %Y-%m-%d %H:%M UTC", time.gmtime(now)))
nodes = {
    "min-available-MiB": query(
        "min_over_time(node_memory_MemAvailable_bytes[7d])/1048576", "instance"
    ),
    "OOM-kills": query("increase(node_vmstat_oom_kill[7d])", "instance"),
    "memory-stall-p95-%": query(
        "quantile_over_time(0.95,"
        "rate(node_pressure_memory_waiting_seconds_total[5m])[7d:5m])*100",
        "instance",
    ),
    "io-stall-p95-%": query(
        "quantile_over_time(0.95,"
        "rate(node_pressure_io_waiting_seconds_total[5m])[7d:5m])*100",
        "instance",
    ),
}
table(nodes, nodes["min-available-MiB"])

rss = 'container_memory_rss{container!=""}/1048576'
requests = containers(
    workload('kube_pod_container_resource_requests{resource="memory"}/1048576')
)
p95 = percentile(rss)
if not requests or not p95 or not nodes["min-available-MiB"]:
    raise RuntimeError("Missing node, request or container metrics")
# Join after increase so a replaced pod's restarts still count.
restarts = containers("""
    sum by(namespace,workload,container) (
      increase(kube_pod_container_status_restarts_total[7d])
      * on(cluster,namespace,pod) group_left(workload)
      max by(cluster,namespace,pod,workload) (max_over_time(pod_workload_info[7d]))
    )
""")
print(f"Estimated container restarts: {sum(restarts.values()):.0f}")
columns = {
    "req-MiB": requests,
    "rss-p50": percentile(rss, 0.50),
    "rss-p95": p95,
    "rss-p99": percentile(rss, 0.99),
    "working-set-p95": percentile(
        'container_memory_working_set_bytes{container!=""}/1048576'
    ),
    "rss-p95/req-%": {
        k: 100 * value / requests[k] for k, value in p95.items() if requests.get(k)
    },
    "req-mCPU": containers(
        workload('kube_pod_container_resource_requests{resource="cpu"}*1000')
    ),
    "p95-mCPU": percentile(
        'rate(container_cpu_usage_seconds_total{container!=""}[5m])*1000'
    ),
    "throttled-p95-%": percentile(
        '100 * rate(container_cpu_cfs_throttled_periods_total{container!=""}[5m]) / '
        '(rate(container_cpu_cfs_periods_total{container!=""}[5m]) > 0)'
    ),
    "restarts": restarts,
}
table(columns, requests.keys() | p95.keys() | restarts.keys())
