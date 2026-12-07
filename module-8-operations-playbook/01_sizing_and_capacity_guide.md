# Cluster Sizing & Capacity Planning Guide

## 1. Storage Sizing Formula (Including Merge Headroom)
ClickHouse merges are immutable copy-on-write operations. Always reserve **25–30% free disk headroom** on block volumes (EBS/PD/NVMe) so large merges and mutations never run out of space.

* **Compression Ratio:** Raw JSON compresses **5x–10x** (`ZSTD(1)`). Structured metrics/events compress **8x–15x** (`Delta`/`Gorilla` + `ZSTD(1)`).
* **Worked Example (50,000 events/sec @ 1 KB raw JSON, 90-day retention, 2x replication):**
  * Raw daily ingest: `50,000 * 1 KB * 86,400s = 4.32 TB/day`
  * Compressed daily size (at 7x compression): `~617 GB/day` per replica
  * Total 90-day compressed data per replica: `617 GB * 90 = ~55.5 TB`
  * Total across 2 replicas: `~111 TB`
  * Add 30% copy-on-write merge headroom: `111 TB / 0.70 = ~158 TB` total provisioned storage.

## 2. Tiered Storage Sizing (Hot NVMe/EBS + Cold S3/GCS)
For retention > 30 days, move older partitions to Object Storage via `TTL ... TO VOLUME 's3_cold'`:
* **Hot Tier (Last 7–14 days):** Keep on local NVMe or provisioned-IOPS SSD (`gp3`/`io2`) with 30% headroom for active merges.
* **Cold Tier (Days 15–90):** Moves automatically to S3/GCS (infinite capacity, no merge headroom multiplier needed, ~5x cheaper per TB). Enable local SSD `filesystem_cache` (`max_size = 500Gi`) for fast cold reads.

## 3. Compute, RAM & Keeper Sizing Rules
* **vCPU:** Provision ~1 vCPU per 15–20 MB/s raw ingestion + 1–2 vCPUs per concurrent heavy analytical query.
* **RAM:** Minimum **4 GB RAM per vCPU** (e.g., 16 vCPU / 64 GB RAM or 32 vCPU / 128 GB RAM). Set `max_server_memory_usage_to_ram_ratio = 0.8`.
* **ClickHouse Keeper:** Always deploy **3 dedicated nodes** (e.g., 2–4 vCPU, 4–8 GB RAM, low-latency SSD) separate from ClickHouse server pods.
