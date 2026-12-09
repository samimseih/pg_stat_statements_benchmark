# pg_stat_statements as custom cumulative statistics: results with v7, shared_buffers = 1GB

| | |
|:---:|:---:|
| 0010 | `d16d070` |
| 0011 | `fd6919f` |
| upstream | `0c9486b` |
| no pgss | upstream, run without pg_stat_statements loaded |

This page repeats every run of the [v7 results](2026-12-05-results-v7.md)
on the v7 patches as posted, on master `0c9486b3236`, branch
[pg_stat_statements_custom_kind_v7c](https://github.com/samimseih/postgres/tree/pg_stat_statements_custom_kind_v7c),
0010 `d16d070453f` with the query texts in a file, and 0011 `fd6919f4de8`
with the query texts in shared memory.  `shared_buffers` is set to 1GB in
every run, with and without pg_stat_statements, instead of the initdb
default of 128MB.  Every run with pg_stat_statements also resets the
min/max values of all entries every 5 seconds, much more often than
monitoring tools would.

At 128MB, the select_only data at scale 100, about 1.5GB, does not fit in
shared buffers, so nearly every read replaces a buffer.  At 1GB, most of
it fits.  All runs use the same base.  All builds are release builds,
`pg_stat_statements.max` is 5000.

The four points below 0.95x of upstream were run again on other instances, see [Reruns of the points below 0.95x](#reruns-of-the-points-below-095x) at the end.

The c7i.large and c7i.2xlarge points close to or below upstream were run again with pgbench on separate cores, so that it does not take CPU from the server, see [Small instances with pgbench on separate cores](#small-instances-with-pgbench-on-separate-cores) at the end.

## How to read the tables

Each point has two tables, one row per build; no pgss is upstream run without
pg_stat_statements loaded.

- **TPS**, and the **speedup over upstream**: 2.0x is twice the TPS of upstream.
- **% of no-pgss**: the TPS of the build as a share of the TPS of no pgss on
  the same instance.
- **CV**: how much TPS varies within the run.
- **TPS trend**: the mean TPS of the last fifth of the run against the first
  fifth; in bold below -5%.
- **top waits**: the most frequent wait events of the active backends, as a
  share of samples, 1% or more; CPU is a backend running, not waiting.
- **allocated avg/max**: entries held by the stats kind, including dropped
  ones not freed yet.
- **recency**: entries of the view by how long ago they were created, on
  average over the run.
- **popular kept**: the fewest of the 4000 popular statements in the view.
- **evictions vs upstream**: eviction passes per transaction, against
  upstream: -27% is 27% fewer.
- **backstop**: share of the run at twice `pg_stat_statements.max`, where new
  statements are not tracked.
- **text / no-text**: size of the query text storage, in the file or in
  shared memory, and the most entries without a text.

Under each point, TPS by fifth of the run for each build, and for the
hotcold workloads the entries of the view by how long ago they were
created.

Workloads: hotcold_100m runs 4000 popular statements and 100 million others;
hotcold_1500 runs 4000 popular statements and 1500 others; hotcold_50k runs
4000 popular statements and 50000 others, shared across the backends; select_only runs
pgbench `-S`; SELECT 1 is `SELECT 1;` with the simple protocol.

## c7i.large, c7i.2xlarge, 5 min per build, min/max reset every 5 s

Fleet `pgss-v7csb1g-5min-small-20261208T0115Z`.

### c7i.large, 2 vCPUs

#### c7i.large · hotcold_100m, 1 client

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 44.1k | 1.0x | 1.0% | −0.4% | 99% CPU |
| 0010 | 43.2k | 1.0x | 1.0% | +0.5% | 100% CPU |
| 0011 | 43.8k | 1.0x | 9.2% | +8.3% | 100% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 894/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4874/5001 | 847/0/690/3310/0 | 4000 | +0% | 0% | 2.4MB / 0 |
| 0011 | 4859/4971 | 885/0/690/3311/0 | 4000 | +0% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################       44.1k
         fifth 2   #######################################       44.4k  +0.6%
         fifth 3   #######################################       44.1k  -0.0%
         fifth 4   #######################################       43.9k  -0.5%
         fifth 5   #######################################       43.9k  -0.4%
0010     fifth 1   ######################################        43.1k
         fifth 2   ######################################        43.2k  +0.3%
         fifth 3   ######################################        43.2k  +0.1%
         fifth 4   ######################################        43.1k  +0.1%
         fifth 5   #######################################       43.3k  +0.5%
0011     fifth 1   #####################################         41.4k
         fifth 2   #######################################       44.4k  +7.1%
         fifth 3   ########################################      44.7k  +7.8%
         fifth 4   ########################################      44.9k  +8.5%
         fifth 5   ########################################      44.8k  +8.3%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  894
          0010     #######                                  847
          0011     #######                                  885
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3311
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.large · hotcold_100m, 2 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 63.2k | 1.0x | 1.3% | +0.6% | 88% CPU<br>9% Client:<br>&nbsp;&nbsp;ClientRead<br>3% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 62.0k | 1.0x | 1.5% | +1.5% | 96% CPU<br>3% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 65.2k | 1.0x | 1.4% | −1.3% | 98% CPU<br>2% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 903/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4883/4995 | 872/0/690/3310/0 | 4000 | −3% | 0% | 2.4MB / 0 |
| 0011 | 4885/5001 | 887/0/690/3310/0 | 4000 | −3% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################       63.1k
         fifth 2   ######################################        63.0k  -0.2%
         fifth 3   ######################################        62.8k  -0.6%
         fifth 4   #######################################       63.4k  +0.4%
         fifth 5   #######################################       63.5k  +0.6%
0010     fifth 1   ######################################        61.5k
         fifth 2   #####################################         61.5k  -0.1%
         fifth 3   ######################################        62.2k  +1.1%
         fifth 4   ######################################        62.3k  +1.3%
         fifth 5   ######################################        62.4k  +1.5%
0011     fifth 1   ########################################      65.3k
         fifth 2   ########################################      65.5k  +0.3%
         fifth 3   ########################################      65.6k  +0.4%
         fifth 4   ########################################      65.1k  -0.4%
         fifth 5   #######################################       64.5k  -1.3%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  903
          0010     #######                                  872
          0011     #######                                  887
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.large · hotcold_100m, 4 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 55.9k | 1.0x | 2.1% | +0.1% | 71% CPU<br>24% Client:<br>&nbsp;&nbsp;ClientRead<br>5% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 54.4k | 1.0x | 1.3% | −0.3% | 67% CPU<br>31% Client:<br>&nbsp;&nbsp;ClientRead<br>1% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0011 | 56.0k | 1.0x | 1.3% | +0.8% | 66% CPU<br>33% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 863/0/690/3310/0 | 4000 |  |  | 2.3MB / 0 |
| 0010 | 4882/4990 | 881/0/690/3310/0 | 4000 | −3% | 0% | 2.4MB / 0 |
| 0011 | 4878/5004 | 874/0/690/3310/0 | 4000 | −3% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################       55.7k
         fifth 2   #######################################       55.9k  +0.3%
         fifth 3   #######################################       55.2k  -1.0%
         fifth 4   ########################################      56.8k  +1.9%
         fifth 5   #######################################       55.8k  +0.1%
0010     fifth 1   ######################################        54.6k
         fifth 2   ######################################        54.5k  -0.2%
         fifth 3   ######################################        54.3k  -0.5%
         fifth 4   ######################################        54.2k  -0.7%
         fifth 5   ######################################        54.4k  -0.3%
0011     fifth 1   #######################################       55.7k
         fifth 2   #######################################       55.8k  +0.3%
         fifth 3   ########################################      56.1k  +0.8%
         fifth 4   #######################################       56.1k  +0.7%
         fifth 5   ########################################      56.1k  +0.8%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  863
          0010     #######                                  881
          0011     #######                                  874
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.large · hotcold_100m, 8 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 52.0k | 1.0x | 1.2% | −0.3% | 55% CPU<br>29% Client:<br>&nbsp;&nbsp;ClientRead<br>16% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 50.9k | 1.0x | 1.3% | +0.4% | 52% CPU<br>41% Client:<br>&nbsp;&nbsp;ClientRead<br>6% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0011 | 52.0k | 1.0x | 1.1% | −0.4% | 51% CPU<br>47% Client:<br>&nbsp;&nbsp;ClientRead<br>2% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 860/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4887/5017 | 857/0/690/3310/0 | 4000 | −3% | 0% | 2.4MB / 0 |
| 0011 | 4876/5001 | 869/0/690/3310/0 | 4000 | −3% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################      52.1k
         fifth 2   ########################################      52.1k  +0.1%
         fifth 3   ########################################      52.1k  +0.1%
         fifth 4   ########################################      51.8k  -0.5%
         fifth 5   ########################################      51.9k  -0.3%
0010     fifth 1   #######################################       50.8k
         fifth 2   #######################################       50.7k  -0.1%
         fifth 3   #######################################       51.0k  +0.5%
         fifth 4   #######################################       50.9k  +0.2%
         fifth 5   #######################################       51.0k  +0.4%
0011     fifth 1   ########################################      52.1k
         fifth 2   ########################################      52.1k  +0.0%
         fifth 3   ########################################      52.1k  +0.0%
         fifth 4   ########################################      52.1k  +0.0%
         fifth 5   ########################################      51.8k  -0.4%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  860
          0010     #######                                  857
          0011     #######                                  869
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.large · hotcold_100m, 16 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 47.8k | 1.0x | 1.5% | −0.0% | 43% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>32% CPU<br>25% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 45.3k | 0.9x | 1.2% | −1.0% | 40% Client:<br>&nbsp;&nbsp;ClientRead<br>38% CPU<br>22% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0011 | 46.9k | 1.0x | 1.1% | +0.6% | 58% Client:<br>&nbsp;&nbsp;ClientRead<br>34% CPU<br>6% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 864/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4893/5030 | 867/0/690/3310/0 | 4000 | −5% | 0% | 2.4MB / 0 |
| 0011 | 4887/5006 | 875/0/690/3310/0 | 4000 | −5% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################      47.6k
         fifth 2   ########################################      48.0k  +0.8%
         fifth 3   ########################################      48.2k  +1.3%
         fifth 4   ########################################      47.9k  +0.7%
         fifth 5   ########################################      47.6k  -0.0%
0010     fifth 1   ######################################        45.5k
         fifth 2   ######################################        45.4k  -0.3%
         fifth 3   ######################################        45.3k  -0.5%
         fifth 4   ######################################        45.2k  -0.7%
         fifth 5   #####################################         45.1k  -1.0%
0011     fifth 1   #######################################       46.8k
         fifth 2   #######################################       46.8k  +0.1%
         fifth 3   #######################################       46.8k  +0.1%
         fifth 4   #######################################       46.9k  +0.2%
         fifth 5   #######################################       47.0k  +0.6%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  864
          0010     #######                                  867
          0011     #######                                  875
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.large · hotcold_100m, 32 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 42.6k | 1.0x | 1.4% | −0.1% | 72% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>16% Client:<br>&nbsp;&nbsp;ClientRead<br>12% CPU |
| 0010 | 40.8k | 1.0x | 1.1% | −0.5% | 50% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>28% Client:<br>&nbsp;&nbsp;ClientRead<br>21% CPU |
| 0011 | 41.7k | 1.0x | 1.3% | −1.4% | 51% Client:<br>&nbsp;&nbsp;ClientRead<br>26% CPU<br>20% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 862/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4881/5024 | 857/0/714/3286/0 | 4000 | −8% | 0% | 2.4MB / 0 |
| 0011 | 4877/5087 | 899/0/714/3286/0 | 4000 | −8% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################      42.6k
         fifth 2   ########################################      42.6k  +0.1%
         fifth 3   ########################################      42.7k  +0.4%
         fifth 4   ########################################      42.7k  +0.4%
         fifth 5   ########################################      42.5k  -0.1%
0010     fifth 1   ######################################        40.8k
         fifth 2   ######################################        40.9k  +0.3%
         fifth 3   ######################################        41.0k  +0.5%
         fifth 4   ######################################        41.1k  +0.7%
         fifth 5   ######################################        40.6k  -0.5%
0011     fifth 1   #######################################       42.0k
         fifth 2   #######################################       42.2k  +0.4%
         fifth 3   #######################################       41.5k  -1.1%
         fifth 4   #######################################       41.5k  -1.1%
         fifth 5   #######################################       41.4k  -1.4%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  862
          0010     #######                                  857
          0011     #######                                  899
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   714
          0011     ######                                   714
1-5min    upstream ##########################               3310
          0010     ##########################               3286
          0011     ##########################               3286
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.large · hotcold_100m, 64 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 41.5k | 1.0x | 1.3% | +0.2% | 84% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>9% CPU<br>7% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 40.1k | 1.0x | 1.2% | +0.1% | 75% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>16% CPU<br>8% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 41.1k | 1.0x | 1.1% | −0.7% | 65% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>23% Client:<br>&nbsp;&nbsp;ClientRead<br>10% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 836/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4913/5189 | 904/0/714/3286/0 | 4000 | −17% | 0% | 2.4MB / 0 |
| 0011 | 4929/5137 | 924/0/714/3286/0 | 4000 | −15% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################      41.4k
         fifth 2   ########################################      41.3k  -0.3%
         fifth 3   ########################################      41.5k  +0.2%
         fifth 4   ########################################      41.6k  +0.5%
         fifth 5   ########################################      41.5k  +0.2%
0010     fifth 1   ######################################        40.0k
         fifth 2   #######################################       40.1k  +0.3%
         fifth 3   #######################################       40.2k  +0.6%
         fifth 4   #######################################       40.2k  +0.6%
         fifth 5   ######################################        40.0k  +0.1%
0011     fifth 1   ########################################      41.2k
         fifth 2   ########################################      41.2k  -0.0%
         fifth 3   #######################################       41.0k  -0.6%
         fifth 4   #######################################       40.9k  -0.8%
         fifth 5   #######################################       40.9k  -0.7%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  836
          0010     #######                                  904
          0011     #######                                  924
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   714
          0011     ######                                   714
1-5min    upstream ##########################               3310
          0010     ##########################               3286
          0011     ##########################               3286
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.large · hotcold_100m, 128 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 40.4k | 1.0x | 1.8% | +0.4% | 87% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>6% Client:<br>&nbsp;&nbsp;ClientRead<br>6% CPU |
| 0010 | 38.9k | 1.0x | 2.0% | +1.3% | 80% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>10% LWLock:<br>&nbsp;&nbsp;pg_stat_statements_dealloc<br>6% CPU |
| 0011 | 39.8k | 1.0x | 1.9% | −0.5% | 63% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>28% LWLock:<br>&nbsp;&nbsp;pg_stat_statements_dealloc<br>7% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 851/0/714/3286/0 | 4000 |  |  | 2.3MB / 0 |
| 0010 | 4986/5213 | 912/0/714/3286/0 | 4000 | −35% | 0% | 2.4MB / 0 |
| 0011 | 4933/5246 | 978/0/741/3259/0 | 4000 | −36% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################      40.3k
         fifth 2   ########################################      40.4k  +0.2%
         fifth 3   ########################################      40.5k  +0.4%
         fifth 4   ########################################      40.4k  +0.3%
         fifth 5   ########################################      40.5k  +0.4%
0010     fifth 1   ######################################        38.5k
         fifth 2   ######################################        38.8k  +0.7%
         fifth 3   ######################################        38.8k  +0.8%
         fifth 4   #######################################       39.3k  +2.2%
         fifth 5   #######################################       39.0k  +1.3%
0011     fifth 1   #######################################       39.9k
         fifth 2   #######################################       39.7k  -0.6%
         fifth 3   #######################################       40.0k  +0.0%
         fifth 4   #######################################       39.6k  -0.8%
         fifth 5   #######################################       39.8k  -0.5%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  851
          0010     #######                                  912
          0011     ########                                 978
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   714
          0010     ######                                   714
          0011     ######                                   741
1-5min    upstream ##########################               3286
          0010     ##########################               3286
          0011     ##########################               3259
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.large · hotcold_100m, 256 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 31.9k | 1.0x | 6.4% | +9.9% | 88% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>7% CPU<br>5% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 30.9k | 1.0x | 7.2% | +5.3% | 69% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>19% LWLock:<br>&nbsp;&nbsp;pg_stat_statements_dealloc<br>9% CPU |
| 0011 | 30.9k | 1.0x | 7.1% | +1.6% | 65% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>29% LWLock:<br>&nbsp;&nbsp;pg_stat_statements_dealloc<br>5% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 877/0/714/3286/0 | 4000 |  |  | 2.5MB / 0 |
| 0010 | 4956/5321 | 958/0/741/3259/0 | 4000 | −37% | 0% | 2.3MB / 0 |
| 0011 | 4930/5142 | 971/0/741/3259/0 | 4000 | −41% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ####################################          30.6k
         fifth 2   ######################################        31.6k  +3.3%
         fifth 3   #####################################         31.3k  +2.2%
         fifth 4   #######################################       32.4k  +6.0%
         fifth 5   ########################################      33.6k  +9.9%
0010     fifth 1   ####################################          30.6k
         fifth 2   ###################################           29.6k  -3.4%
         fifth 3   #####################################         30.9k  +0.8%
         fifth 4   #####################################         31.3k  +2.1%
         fifth 5   ######################################        32.2k  +5.3%
0011     fifth 1   #####################################         31.0k
         fifth 2   #####################################         30.8k  -0.8%
         fifth 3   ####################################          30.4k  -1.9%
         fifth 4   ####################################          30.6k  -1.4%
         fifth 5   #####################################         31.5k  +1.6%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  877
          0010     ########                                 958
          0011     ########                                 971
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   714
          0010     ######                                   741
          0011     ######                                   741
1-5min    upstream ##########################               3286
          0010     ##########################               3259
          0011     ##########################               3259
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.large · hotcold_100m, 512 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 26.3k | 1.0x | 6.2% | −0.6% | 55% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>42% CPU<br>2% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 28.4k | 1.1x | 8.5% | +3.3% | 64% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>25% CPU<br>7% LWLock:<br>&nbsp;&nbsp;pg_stat_statements_dealloc |
| 0011 | 27.6k | 1.1x | 10.7% | **−7.4%** | 79% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>13% LWLock:<br>&nbsp;&nbsp;pg_stat_statements_dealloc<br>8% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 859/0/741/3260/0 | 4000 |  |  | 2.3MB / 0 |
| 0010 | 4967/5306 | 899/0/741/3260/0 | 4000 | −40% | 0% | 2.5MB / 0 |
| 0011 | 5019/5335 | 960/32/769/3232/0 | 4000 | −42% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ####################################          26.1k
         fifth 2   ####################################          26.6k  +1.9%
         fifth 3   ####################################          26.3k  +0.9%
         fifth 4   ####################################          26.4k  +1.3%
         fifth 5   ####################################          25.9k  -0.6%
0010     fifth 1   ######################################        27.5k
         fifth 2   #######################################       28.4k  +3.0%
         fifth 3   ########################################      29.2k  +6.0%
         fifth 4   #######################################       28.8k  +4.4%
         fifth 5   #######################################       28.4k  +3.3%
0011     fifth 1   ########################################      29.0k
         fifth 2   #######################################       28.7k  -0.9%
         fifth 3   ######################################        27.4k  -5.6%
         fifth 4   ####################################          26.3k  -9.5%
         fifth 5   #####################################         26.8k  -7.4%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  859
          0010     #######                                  899
          0011     ########                                 960
1-10s     upstream                                          0
          0010                                              0
          0011                                              32
10s-1min  upstream ######                                   741
          0010     ######                                   741
          0011     ######                                   769
1-5min    upstream ##########################               3260
          0010     ##########################               3260
          0011     ##########################               3232
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.large · hotcold_1500, 1 client

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 45.6k | 1.0x | 1.0% | +0.7% | 100% CPU |
| 0010 | 45.0k | 1.0x | 0.9% | −0.3% | 100% CPU |
| 0011 | 44.8k | 1.0x | 3.1% | +1.1% | 99% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 119/0/820/3930/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4888/4999 | 137/0/820/3929/0 | 3998 | +0% | 0% | 2.4MB / 0 |
| 0011 | 4877/4998 | 124/0/820/3929/0 | 3999 | +0% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################      45.4k
         fifth 2   ########################################      45.5k  +0.2%
         fifth 3   ########################################      45.6k  +0.3%
         fifth 4   ########################################      45.7k  +0.5%
         fifth 5   ########################################      45.8k  +0.7%
0010     fifth 1   #######################################       45.0k
         fifth 2   #######################################       45.0k  +0.1%
         fifth 3   #######################################       45.0k  -0.0%
         fifth 4   #######################################       45.1k  +0.2%
         fifth 5   #######################################       44.8k  -0.3%
0011     fifth 1   #######################################       44.7k
         fifth 2   ######################################        43.9k  -1.7%
         fifth 3   #######################################       45.0k  +0.7%
         fifth 4   ########################################      45.3k  +1.4%
         fifth 5   #######################################       45.2k  +1.1%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        119
          0010     #                                        137
          0011     #                                        124
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream #######                                  820
          0010     #######                                  820
          0011     #######                                  820
1-5min    upstream ###############################          3930
          0010     ###############################          3929
          0011     ###############################          3929
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.large · hotcold_1500, 2 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 66.0k | 1.0x | 1.3% | −0.5% | 89% CPU<br>9% Client:<br>&nbsp;&nbsp;ClientRead<br>2% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 65.7k | 1.0x | 1.4% | −0.1% | 94% CPU<br>6% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 67.3k | 1.0x | 1.4% | −1.1% | 96% CPU<br>3% Client:<br>&nbsp;&nbsp;ClientRead<br>1% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 138/1/821/3928/0 | 3998 |  |  | 2.4MB / 0 |
| 0010 | 4936/5057 | 121/2/822/3922/0 | 4000 | −1% | 0% | 2.4MB / 0 |
| 0011 | 4953/5029 | 143/2/822/3922/0 | 4000 | −1% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################       65.9k
         fifth 2   #######################################       66.3k  +0.7%
         fifth 3   #######################################       66.3k  +0.7%
         fifth 4   #######################################       65.9k  +0.1%
         fifth 5   #######################################       65.6k  -0.5%
0010     fifth 1   #######################################       65.5k
         fifth 2   #######################################       65.9k  +0.6%
         fifth 3   #######################################       65.8k  +0.5%
         fifth 4   #######################################       65.8k  +0.5%
         fifth 5   #######################################       65.4k  -0.1%
0011     fifth 1   ########################################      67.5k
         fifth 2   ########################################      67.2k  -0.6%
         fifth 3   ########################################      67.3k  -0.4%
         fifth 4   ########################################      67.5k  -0.1%
         fifth 5   ########################################      66.8k  -1.1%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        138
          0010     #                                        121
          0011     #                                        143
1-10s     upstream                                          1
          0010                                              2
          0011                                              2
10s-1min  upstream #######                                  821
          0010     #######                                  822
          0011     #######                                  822
1-5min    upstream ###############################          3928
          0010     ###############################          3922
          0011     ###############################          3922
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.large · hotcold_1500, 4 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 58.0k | 1.0x | 1.4% | +1.8% | 80% CPU<br>15% Client:<br>&nbsp;&nbsp;ClientRead<br>5% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 56.8k | 1.0x | 1.3% | −0.3% | 71% CPU<br>29% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 57.1k | 1.0x | 1.5% | −1.6% | 67% CPU<br>32% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 157/1/820/3929/0 | 3999 |  |  | 2.4MB / 0 |
| 0010 | 4984/5078 | 163/3/822/3921/0 | 4000 | −1% | 0% | 2.3MB / 0 |
| 0011 | 4967/5087 | 120/3/824/3917/0 | 4000 | −1% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################       57.5k
         fifth 2   #######################################       57.8k  +0.4%
         fifth 3   ########################################      57.9k  +0.7%
         fifth 4   ########################################      58.2k  +1.2%
         fifth 5   ########################################      58.6k  +1.8%
0010     fifth 1   #######################################       56.9k
         fifth 2   #######################################       56.9k  -0.1%
         fifth 3   #######################################       56.8k  -0.3%
         fifth 4   #######################################       56.5k  -0.8%
         fifth 5   #######################################       56.8k  -0.3%
0011     fifth 1   #######################################       57.7k
         fifth 2   #######################################       57.1k  -1.0%
         fifth 3   #######################################       57.2k  -0.9%
         fifth 4   #######################################       56.8k  -1.6%
         fifth 5   #######################################       56.8k  -1.6%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        157
          0010     #                                        163
          0011     #                                        120
1-10s     upstream                                          1
          0010                                              3
          0011                                              3
10s-1min  upstream #######                                  820
          0010     #######                                  822
          0011     #######                                  824
1-5min    upstream ###############################          3929
          0010     ###############################          3921
          0011     ###############################          3917
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.large · hotcold_1500, 8 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 53.3k | 1.0x | 5.4% | −3.7% | 53% CPU<br>28% Client:<br>&nbsp;&nbsp;ClientRead<br>19% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 52.2k | 1.0x | 1.3% | −0.1% | 55% CPU<br>43% Client:<br>&nbsp;&nbsp;ClientRead<br>1% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0011 | 53.2k | 1.0x | 1.2% | +0.5% | 53% CPU<br>46% Client:<br>&nbsp;&nbsp;ClientRead<br>1% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 140/1/820/3929/0 | 3999 |  |  | 2.4MB / 0 |
| 0010 | 4981/5147 | 153/7/824/3911/0 | 4000 | −1% | 0% | 2.4MB / 0 |
| 0011 | 4989/5121 | 149/6/823/3911/0 | 4000 | −2% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################      53.6k
         fifth 2   #######################################       53.5k  -0.1%
         fifth 3   ########################################      53.8k  +0.3%
         fifth 4   ########################################      54.2k  +1.2%
         fifth 5   ######################################        51.6k  -3.7%
0010     fifth 1   ######################################        52.1k
         fifth 2   ######################################        52.2k  +0.1%
         fifth 3   #######################################       52.3k  +0.3%
         fifth 4   #######################################       52.2k  +0.2%
         fifth 5   ######################################        52.1k  -0.1%
0011     fifth 1   #######################################       52.9k
         fifth 2   #######################################       53.3k  +0.8%
         fifth 3   #######################################       53.2k  +0.5%
         fifth 4   #######################################       53.2k  +0.5%
         fifth 5   #######################################       53.2k  +0.5%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        140
          0010     #                                        153
          0011     #                                        149
1-10s     upstream                                          1
          0010                                              7
          0011                                              6
10s-1min  upstream #######                                  820
          0010     #######                                  824
          0011     #######                                  823
1-5min    upstream ###############################          3929
          0010     ###############################          3911
          0011     ###############################          3911
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.large · hotcold_1500, 16 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 49.7k | 1.0x | 2.1% | −1.2% | 40% Client:<br>&nbsp;&nbsp;ClientRead<br>35% CPU<br>25% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 46.6k | 0.9x | 1.1% | −0.1% | 58% Client:<br>&nbsp;&nbsp;ClientRead<br>31% CPU<br>11% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0011 | 47.7k | 1.0x | 1.1% | +0.2% | 72% Client:<br>&nbsp;&nbsp;ClientRead<br>28% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 131/1/820/3929/0 | 3999 |  |  | 2.4MB / 0 |
| 0010 | 5004/5157 | 132/12/826/3899/0 | 4000 | −2% | 0% | 2.4MB / 0 |
| 0011 | 5010/5165 | 150/12/824/3901/0 | 4000 | −1% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################       49.2k
         fifth 2   #######################################       49.5k  +0.6%
         fifth 3   ########################################      50.6k  +2.8%
         fifth 4   ########################################      50.7k  +3.0%
         fifth 5   ######################################        48.7k  -1.2%
0010     fifth 1   #####################################         46.6k
         fifth 2   #####################################         46.6k  -0.1%
         fifth 3   #####################################         46.6k  -0.2%
         fifth 4   #####################################         46.6k  +0.0%
         fifth 5   #####################################         46.6k  -0.1%
0011     fifth 1   ######################################        47.6k
         fifth 2   ######################################        47.7k  +0.2%
         fifth 3   ######################################        47.8k  +0.5%
         fifth 4   ######################################        47.8k  +0.5%
         fifth 5   ######################################        47.7k  +0.2%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        131
          0010     #                                        132
          0011     #                                        150
1-10s     upstream                                          1
          0010                                              12
          0011                                              12
10s-1min  upstream #######                                  820
          0010     #######                                  826
          0011     #######                                  824
1-5min    upstream ###############################          3929
          0010     ###############################          3899
          0011     ###############################          3901
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.large · hotcold_1500, 32 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 42.9k | 1.0x | 1.1% | +0.5% | 76% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>15% Client:<br>&nbsp;&nbsp;ClientRead<br>10% CPU |
| 0010 | 41.7k | 1.0x | 1.0% | −0.5% | 70% Client:<br>&nbsp;&nbsp;ClientRead<br>23% CPU<br>7% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0011 | 41.9k | 1.0x | 1.1% | −1.7% | 67% Client:<br>&nbsp;&nbsp;ClientRead<br>21% CPU<br>12% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 146/1/820/3929/0 | 3998 |  |  | 2.3MB / 0 |
| 0010 | 4970/5092 | 168/17/851/3855/0 | 4000 | −3% | 0% | 2.4MB / 0 |
| 0011 | 4980/5112 | 182/24/855/3853/0 | 4000 | −3% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################      42.9k
         fifth 2   ########################################      42.7k  -0.4%
         fifth 3   ########################################      42.9k  +0.0%
         fifth 4   ########################################      43.1k  +0.5%
         fifth 5   ########################################      43.1k  +0.5%
0010     fifth 1   #######################################       41.8k
         fifth 2   #######################################       41.6k  -0.5%
         fifth 3   #######################################       41.6k  -0.5%
         fifth 4   #######################################       41.6k  -0.6%
         fifth 5   #######################################       41.6k  -0.5%
0011     fifth 1   #######################################       42.3k
         fifth 2   #######################################       42.0k  -0.9%
         fifth 3   #######################################       41.9k  -1.0%
         fifth 4   #######################################       41.9k  -1.1%
         fifth 5   #######################################       41.6k  -1.7%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        146
          0010     #                                        168
          0011     #                                        182
1-10s     upstream                                          1
          0010                                              17
          0011                                              24
10s-1min  upstream #######                                  820
          0010     #######                                  851
          0011     #######                                  855
1-5min    upstream ###############################          3929
          0010     ###############################          3855
          0011     ###############################          3853
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.large · hotcold_1500, 64 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 42.6k | 1.0x | 1.1% | +0.1% | 85% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>9% Client:<br>&nbsp;&nbsp;ClientRead<br>6% CPU |
| 0010 | 41.0k | 1.0x | 1.1% | +0.1% | 41% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>35% Client:<br>&nbsp;&nbsp;ClientRead<br>23% CPU |
| 0011 | 41.6k | 1.0x | 1.0% | −0.2% | 46% Client:<br>&nbsp;&nbsp;ClientRead<br>25% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>23% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 95/1/850/3898/0 | 3999 |  |  | 2.3MB / 0 |
| 0010 | 5003/5154 | 206/34/853/3824/0 | 4000 | −7% | 0% | 2.4MB / 0 |
| 0011 | 4990/5157 | 176/36/849/3830/0 | 4000 | −7% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################      42.6k
         fifth 2   ########################################      42.6k  -0.0%
         fifth 3   ########################################      42.5k  -0.3%
         fifth 4   ########################################      42.7k  +0.2%
         fifth 5   ########################################      42.6k  +0.1%
0010     fifth 1   ######################################        41.0k
         fifth 2   ######################################        41.0k  +0.1%
         fifth 3   #######################################       41.1k  +0.2%
         fifth 4   ######################################        41.1k  +0.2%
         fifth 5   ######################################        41.0k  +0.1%
0011     fifth 1   #######################################       41.7k
         fifth 2   #######################################       41.5k  -0.5%
         fifth 3   #######################################       41.4k  -0.7%
         fifth 4   #######################################       41.6k  -0.4%
         fifth 5   #######################################       41.6k  -0.2%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        95
          0010     ##                                       206
          0011     #                                        176
1-10s     upstream                                          1
          0010                                              34
          0011                                              36
10s-1min  upstream #######                                  850
          0010     #######                                  853
          0011     #######                                  849
1-5min    upstream ###############################          3898
          0010     ###############################          3824
          0011     ###############################          3830
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.large · hotcold_1500, 128 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 42.0k | 1.0x | 1.7% | −1.0% | 90% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>7% Client:<br>&nbsp;&nbsp;ClientRead<br>3% CPU |
| 0010 | 40.8k | 1.0x | 1.9% | +0.0% | 77% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>13% CPU<br>9% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 41.5k | 1.0x | 1.8% | +0.2% | 85% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>7% Client:<br>&nbsp;&nbsp;ClientRead<br>7% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 86/1/849/3899/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5065/5195 | 250/36/879/3740/0 | 4000 | −19% | 0% | 2.4MB / 0 |
| 0011 | 5066/5225 | 293/40/870/3755/0 | 4000 | −17% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################      42.3k
         fifth 2   ########################################      41.9k  -0.9%
         fifth 3   ########################################      41.8k  -1.2%
         fifth 4   ########################################      42.0k  -0.7%
         fifth 5   ########################################      41.9k  -1.0%
0010     fifth 1   #######################################       40.8k
         fifth 2   ######################################        40.7k  -0.1%
         fifth 3   ######################################        40.6k  -0.3%
         fifth 4   #######################################       41.0k  +0.7%
         fifth 5   #######################################       40.8k  +0.0%
0011     fifth 1   #######################################       41.5k
         fifth 2   #######################################       41.4k  -0.3%
         fifth 3   #######################################       41.5k  -0.1%
         fifth 4   #######################################       41.4k  -0.2%
         fifth 5   #######################################       41.6k  +0.2%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        86
          0010     ##                                       250
          0011     ##                                       293
1-10s     upstream                                          1
          0010                                              36
          0011                                              40
10s-1min  upstream #######                                  849
          0010     #######                                  879
          0011     #######                                  870
1-5min    upstream ###############################          3899
          0010     ##############################           3740
          0011     ##############################           3755
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.large · hotcold_1500, 256 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 36.1k | 1.0x | 6.5% | +0.9% | 90% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>6% CPU<br>5% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 33.2k | 0.9x | 6.8% | +9.7% | 86% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>9% Client:<br>&nbsp;&nbsp;ClientRead<br>4% CPU |
| 0011 | 32.6k | 0.9x | 9.1% | +3.7% | 82% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>11% Client:<br>&nbsp;&nbsp;ClientRead<br>5% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 117/2/882/3865/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5074/5218 | 251/84/899/3675/0 | 4000 | −26% | 0% | 2.4MB / 0 |
| 0011 | 5085/5217 | 302/167/756/3821/0 | 4000 | −26% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################      36.4k
         fifth 2   ########################################      36.4k  +0.1%
         fifth 3   #######################################       35.9k  -1.4%
         fifth 4   ######################################        35.1k  -3.6%
         fifth 5   ########################################      36.7k  +0.9%
0010     fifth 1   ##################################            31.5k
         fifth 2   ####################################          33.0k  +4.6%
         fifth 3   ####################################          33.2k  +5.5%
         fifth 4   #####################################         33.6k  +6.8%
         fifth 5   ######################################        34.5k  +9.7%
0011     fifth 1   ###################################           31.8k
         fifth 2   ###################################           32.0k  +0.4%
         fifth 3   #####################################         33.7k  +6.0%
         fifth 4   ###################################           32.2k  +1.0%
         fifth 5   ####################################          33.0k  +3.7%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        117
          0010     ##                                       251
          0011     ##                                       302
1-10s     upstream                                          2
          0010     #                                        84
          0011     #                                        167
10s-1min  upstream #######                                  882
          0010     #######                                  899
          0011     ######                                   756
1-5min    upstream ###############################          3865
          0010     #############################            3675
          0011     ###############################          3821
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.large · hotcold_1500, 512 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 25.9k | 1.0x | 6.8% | +3.0% | 79% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>17% Client:<br>&nbsp;&nbsp;ClientRead<br>4% CPU |
| 0010 | 25.6k | 1.0x | 8.8% | +2.0% | 87% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>8% Client:<br>&nbsp;&nbsp;ClientRead<br>5% CPU |
| 0011 | 23.9k | 0.9x | 3.8% | −0.6% | 85% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>13% Client:<br>&nbsp;&nbsp;ClientRead<br>2% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 119/3/756/3990/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5053/5260 | 205/140/789/3790/0 | 4000 | −22% | 0% | 2.3MB / 0 |
| 0011 | 5036/5163 | 185/200/755/3839/0 | 4000 | −18% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ######################################        25.4k
         fifth 2   #######################################       25.8k  +1.6%
         fifth 3   #######################################       25.6k  +0.5%
         fifth 4   ########################################      26.5k  +4.4%
         fifth 5   #######################################       26.2k  +3.0%
0010     fifth 1   ######################################        25.0k
         fifth 2   #######################################       25.7k  +2.9%
         fifth 3   #######################################       25.6k  +2.3%
         fifth 4   #######################################       26.2k  +4.8%
         fifth 5   ######################################        25.5k  +2.0%
0011     fifth 1   ####################################          23.9k
         fifth 2   ###################################           23.5k  -1.7%
         fifth 3   ####################################          24.1k  +0.5%
         fifth 4   #####################################         24.2k  +1.2%
         fifth 5   ####################################          23.8k  -0.6%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        119
          0010     ##                                       205
          0011     #                                        185
1-10s     upstream                                          3
          0010     #                                        140
          0011     ##                                       200
10s-1min  upstream ######                                   756
          0010     ######                                   789
          0011     ######                                   755
1-5min    upstream ################################         3990
          0010     ##############################           3790
          0011     ###############################          3839
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.large · select_only, 1 client

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 46.7k | 1.0x | 0.7% | +0.5% | 98% CPU<br>2% IO:DataFileRead |
| 0010 | 46.0k | 1.0x | 0.7% | +0.8% | 98% CPU<br>1% IO:DataFileRead |
| 0011 | 45.6k | 1.0x | 0.7% | +0.2% | 98% CPU<br>2% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################      46.5k
         fifth 2   ########################################      46.7k  +0.3%
         fifth 3   ########################################      46.8k  +0.5%
         fifth 4   ########################################      46.8k  +0.5%
         fifth 5   ########################################      46.8k  +0.5%
0010     fifth 1   #######################################       45.8k
         fifth 2   #######################################       45.8k  +0.0%
         fifth 3   #######################################       46.0k  +0.4%
         fifth 4   #######################################       46.2k  +0.8%
         fifth 5   #######################################       46.1k  +0.8%
0011     fifth 1   #######################################       45.5k
         fifth 2   #######################################       45.5k  +0.0%
         fifth 3   #######################################       45.6k  +0.2%
         fifth 4   #######################################       45.9k  +0.8%
         fifth 5   #######################################       45.6k  +0.2%
```

#### c7i.large · select_only, 2 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 74.1k | 1.0x | 1.5% | +0.8% | 91% CPU<br>5% IO:DataFileRead<br>4% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 74.3k | 1.0x | 1.2% | +1.2% | 91% CPU<br>6% Client:<br>&nbsp;&nbsp;ClientRead<br>2% IO:DataFileRead |
| 0011 | 72.8k | 1.0x | 5.5% | +0.5% | 89% CPU<br>6% Client:<br>&nbsp;&nbsp;ClientRead<br>5% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################       73.9k
         fifth 2   #######################################       73.7k  -0.4%
         fifth 3   ########################################      74.3k  +0.5%
         fifth 4   ########################################      74.2k  +0.4%
         fifth 5   ########################################      74.5k  +0.8%
0010     fifth 1   ########################################      74.1k
         fifth 2   ########################################      74.1k  +0.0%
         fifth 3   ########################################      74.3k  +0.3%
         fifth 4   ########################################      74.4k  +0.4%
         fifth 5   ########################################      75.0k  +1.2%
0011     fifth 1   #######################################       73.2k
         fifth 2   #######################################       73.2k  -0.1%
         fifth 3   ######################################        70.5k  -3.8%
         fifth 4   #######################################       73.7k  +0.6%
         fifth 5   #######################################       73.6k  +0.5%
```

#### c7i.large · select_only, 4 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 64.9k | 1.0x | 1.1% | +0.5% | 51% CPU<br>45% Client:<br>&nbsp;&nbsp;ClientRead<br>4% IO:DataFileRead |
| 0010 | 64.9k | 1.0x | 1.3% | −0.9% | 62% CPU<br>34% Client:<br>&nbsp;&nbsp;ClientRead<br>3% IO:DataFileRead |
| 0011 | 65.1k | 1.0x | 1.1% | +1.3% | 64% CPU<br>31% Client:<br>&nbsp;&nbsp;ClientRead<br>3% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################      64.9k
         fifth 2   ########################################      64.8k  -0.1%
         fifth 3   ########################################      64.9k  +0.1%
         fifth 4   ########################################      64.7k  -0.3%
         fifth 5   ########################################      65.2k  +0.5%
0010     fifth 1   ########################################      65.1k
         fifth 2   ########################################      65.3k  +0.3%
         fifth 3   ########################################      65.2k  +0.1%
         fifth 4   #######################################       64.7k  -0.7%
         fifth 5   #######################################       64.5k  -0.9%
0011     fifth 1   #######################################       64.7k
         fifth 2   ########################################      65.2k  +0.8%
         fifth 3   ########################################      65.2k  +0.9%
         fifth 4   ########################################      65.1k  +0.7%
         fifth 5   ########################################      65.5k  +1.3%
```

#### c7i.large · select_only, 8 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 60.6k | 1.0x | 1.1% | +0.0% | 55% Client:<br>&nbsp;&nbsp;ClientRead<br>41% CPU<br>2% IO:DataFileRead |
| 0010 | 60.8k | 1.0x | 1.4% | −1.4% | 51% Client:<br>&nbsp;&nbsp;ClientRead<br>44% CPU<br>2% IO:DataFileRead |
| 0011 | 59.9k | 1.0x | 1.0% | +0.1% | 53% Client:<br>&nbsp;&nbsp;ClientRead<br>39% CPU<br>5% LWLock:<br>&nbsp;&nbsp;BufferMapping |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################       60.7k
         fifth 2   #######################################       60.6k  -0.1%
         fifth 3   #######################################       60.6k  -0.0%
         fifth 4   #######################################       60.6k  -0.2%
         fifth 5   #######################################       60.7k  +0.0%
0010     fifth 1   ########################################      61.5k
         fifth 2   ########################################      61.0k  -0.8%
         fifth 3   #######################################       60.6k  -1.5%
         fifth 4   #######################################       60.5k  -1.6%
         fifth 5   #######################################       60.6k  -1.4%
0011     fifth 1   #######################################       59.9k
         fifth 2   #######################################       60.0k  +0.1%
         fifth 3   #######################################       59.9k  -0.1%
         fifth 4   #######################################       60.0k  +0.0%
         fifth 5   #######################################       60.0k  +0.1%
```

#### c7i.large · select_only, 16 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 53.4k | 1.0x | 1.4% | +1.7% | 75% Client:<br>&nbsp;&nbsp;ClientRead<br>15% CPU<br>5% LWLock:<br>&nbsp;&nbsp;BufferMapping |
| 0010 | 53.0k | 1.0x | 1.5% | +2.5% | 68% Client:<br>&nbsp;&nbsp;ClientRead<br>28% CPU<br>2% LWLock:<br>&nbsp;&nbsp;BufferMapping |
| 0011 | 53.4k | 1.0x | 1.9% | +2.9% | 77% Client:<br>&nbsp;&nbsp;ClientRead<br>21% CPU<br>1% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################       52.9k
         fifth 2   #######################################       53.4k  +1.1%
         fifth 3   ########################################      53.5k  +1.2%
         fifth 4   ########################################      53.8k  +1.7%
         fifth 5   ########################################      53.8k  +1.7%
0010     fifth 1   #######################################       52.5k
         fifth 2   #######################################       52.9k  +0.9%
         fifth 3   #######################################       52.9k  +0.8%
         fifth 4   #######################################       53.0k  +1.1%
         fifth 5   ########################################      53.8k  +2.5%
0011     fifth 1   #######################################       52.6k
         fifth 2   #######################################       53.2k  +1.1%
         fifth 3   #######################################       53.1k  +0.9%
         fifth 4   ########################################      54.2k  +2.9%
         fifth 5   ########################################      54.1k  +2.9%
```

#### c7i.large · select_only, 32 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 45.2k | 1.0x | 1.7% | +1.9% | 82% Client:<br>&nbsp;&nbsp;ClientRead<br>11% LWLock:<br>&nbsp;&nbsp;BufferMapping<br>5% CPU |
| 0010 | 45.5k | 1.0x | 1.8% | +2.5% | 76% Client:<br>&nbsp;&nbsp;ClientRead<br>16% LWLock:<br>&nbsp;&nbsp;BufferMapping<br>7% CPU |
| 0011 | 45.6k | 1.0x | 1.7% | +1.7% | 87% Client:<br>&nbsp;&nbsp;ClientRead<br>11% CPU<br>2% LWLock:<br>&nbsp;&nbsp;BufferMapping |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################       44.5k
         fifth 2   ########################################      45.4k  +1.9%
         fifth 3   ########################################      45.4k  +2.0%
         fifth 4   ########################################      45.4k  +2.0%
         fifth 5   ########################################      45.4k  +1.9%
0010     fifth 1   #######################################       44.7k
         fifth 2   ########################################      45.7k  +2.2%
         fifth 3   ########################################      45.7k  +2.3%
         fifth 4   ########################################      45.9k  +2.8%
         fifth 5   ########################################      45.8k  +2.5%
0011     fifth 1   #######################################       45.0k
         fifth 2   ########################################      45.8k  +1.7%
         fifth 3   ########################################      45.8k  +1.7%
         fifth 4   ########################################      45.9k  +1.9%
         fifth 5   ########################################      45.8k  +1.7%
```

#### c7i.large · select_only, 64 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 44.3k | 1.0x | 2.2% | +3.7% | 55% Client:<br>&nbsp;&nbsp;ClientRead<br>33% LWLock:<br>&nbsp;&nbsp;BufferMapping<br>11% CPU |
| 0010 | 44.1k | 1.0x | 2.3% | +4.1% | 60% Client:<br>&nbsp;&nbsp;ClientRead<br>29% LWLock:<br>&nbsp;&nbsp;BufferMapping<br>9% CPU |
| 0011 | 44.1k | 1.0x | 2.4% | +4.4% | 67% Client:<br>&nbsp;&nbsp;ClientRead<br>21% LWLock:<br>&nbsp;&nbsp;BufferMapping<br>11% CPU |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ######################################        43.0k
         fifth 2   ########################################      44.6k  +3.6%
         fifth 3   ########################################      44.7k  +3.9%
         fifth 4   ########################################      44.7k  +3.9%
         fifth 5   ########################################      44.6k  +3.7%
0010     fifth 1   ######################################        42.8k
         fifth 2   ########################################      44.5k  +3.9%
         fifth 3   ########################################      44.6k  +4.2%
         fifth 4   ########################################      44.6k  +4.1%
         fifth 5   ########################################      44.5k  +4.1%
0011     fifth 1   ######################################        42.7k
         fifth 2   ########################################      44.2k  +3.7%
         fifth 3   ########################################      44.5k  +4.4%
         fifth 4   ########################################      44.8k  +4.9%
         fifth 5   ########################################      44.6k  +4.4%
```

#### c7i.large · select_only, 128 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 43.1k | 1.0x | 4.1% | +8.3% | 61% LWLock:<br>&nbsp;&nbsp;BufferMapping<br>32% Client:<br>&nbsp;&nbsp;ClientRead<br>5% CPU |
| 0010 | 42.9k | 1.0x | 5.5% | +11.3% | 68% LWLock:<br>&nbsp;&nbsp;BufferMapping<br>27% Client:<br>&nbsp;&nbsp;ClientRead<br>4% CPU |
| 0011 | 42.4k | 1.0x | 4.2% | +8.4% | 54% LWLock:<br>&nbsp;&nbsp;BufferMapping<br>40% Client:<br>&nbsp;&nbsp;ClientRead<br>5% CPU |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #####################################         40.7k
         fifth 2   #######################################       43.3k  +6.6%
         fifth 3   ########################################      43.9k  +8.0%
         fifth 4   ########################################      44.2k  +8.7%
         fifth 5   ########################################      44.0k  +8.3%
0010     fifth 1   ####################################          39.5k
         fifth 2   #######################################       43.0k  +8.7%
         fifth 3   ########################################      44.2k +11.7%
         fifth 4   ########################################      44.2k +11.8%
         fifth 5   ########################################      44.0k +11.3%
0011     fifth 1   ####################################          40.0k
         fifth 2   ######################################        42.2k  +5.5%
         fifth 3   ########################################      43.7k  +9.3%
         fifth 4   #######################################       43.3k  +8.3%
         fifth 5   #######################################       43.3k  +8.4%
```

#### c7i.large · select_only, 256 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 33.3k | 1.0x | 13.3% | +22.9% | 42% IO:DataFileRead<br>30% LWLock:<br>&nbsp;&nbsp;BufferMapping<br>25% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 33.2k | 1.0x | 13.1% | +28.7% | 42% IO:DataFileRead<br>27% LWLock:<br>&nbsp;&nbsp;BufferMapping<br>27% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 32.9k | 1.0x | 13.7% | +28.2% | 70% IO:DataFileRead<br>14% Client:<br>&nbsp;&nbsp;ClientRead<br>14% LWLock:<br>&nbsp;&nbsp;BufferMapping |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #################################             29.4k
         fifth 2   #####################################         33.0k +12.5%
         fifth 3   #######################################       35.6k +21.3%
         fifth 4   #####################################         33.0k +12.5%
         fifth 5   ########################################      36.1k +22.9%
0010     fifth 1   ###############################               27.9k
         fifth 2   #####################################         33.3k +19.3%
         fifth 3   #####################################         33.7k +20.7%
         fifth 4   ########################################      36.1k +29.2%
         fifth 5   ########################################      35.9k +28.7%
0011     fifth 1   ###############################               28.1k
         fifth 2   ###################################           31.1k +10.8%
         fifth 3   ######################################        34.5k +22.8%
         fifth 4   #######################################       35.4k +26.2%
         fifth 5   ########################################      36.0k +28.2%
```

#### c7i.large · select_only, 512 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 16.1k | 1.0x | 8.1% | +5.5% | 97% IO:DataFileRead<br>1% Client:<br>&nbsp;&nbsp;ClientRead<br>1% IO:<br>&nbsp;&nbsp;AioIoCompletion |
| 0010 | 16.0k | 1.0x | 12.3% | +4.3% | 97% IO:DataFileRead<br>1% Client:<br>&nbsp;&nbsp;ClientRead<br>1% IO:<br>&nbsp;&nbsp;AioIoCompletion |
| 0011 | 16.0k | 1.0x | 9.9% | +8.7% | 97% IO:DataFileRead<br>1% IO:<br>&nbsp;&nbsp;AioIoCompletion<br>1% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #####################################         15.5k
         fifth 2   ########################################      16.5k  +6.7%
         fifth 3   ########################################      16.5k  +6.5%
         fifth 4   ########################################      16.4k  +5.9%
         fifth 5   ########################################      16.3k  +5.5%
0010     fifth 1   #####################################         15.2k
         fifth 2   ########################################      16.5k  +8.6%
         fifth 3   ########################################      16.4k  +8.1%
         fifth 4   ########################################      16.4k  +8.1%
         fifth 5   ######################################        15.8k  +4.3%
0011     fifth 1   #####################################         15.1k
         fifth 2   ########################################      16.4k  +8.6%
         fifth 3   ########################################      16.3k  +8.4%
         fifth 4   ########################################      16.3k  +8.5%
         fifth 5   ########################################      16.4k  +8.7%
```

### c7i.2xlarge, 8 vCPUs

#### c7i.2xlarge · hotcold_100m, 1 client

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 34.1k | 1.0x | 9.0% | +2.0% | 75% CPU<br>25% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 33.0k | 1.0x | 8.5% | +1.3% | 77% CPU<br>23% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 33.2k | 1.0x | 12.0% | +10.2% | 76% CPU<br>24% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 876/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4852/4986 | 865/0/690/3310/0 | 4000 | +0% | 0% | 2.4MB / 0 |
| 0011 | 4838/4986 | 853/0/690/3311/0 | 4000 | +0% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ######################################        33.5k
         fifth 2   ########################################      35.2k  +5.1%
         fifth 3   #######################################       34.3k  +2.4%
         fifth 4   ######################################        33.5k  -0.1%
         fifth 5   #######################################       34.2k  +2.0%
0010     fifth 1   #####################################         32.8k
         fifth 2   #####################################         32.9k  +0.3%
         fifth 3   #####################################         32.7k  -0.4%
         fifth 4   ######################################        33.5k  +2.0%
         fifth 5   ######################################        33.2k  +1.3%
0011     fifth 1   ####################################          31.6k
         fifth 2   #####################################         32.9k  +4.0%
         fifth 3   ######################################        33.4k  +5.8%
         fifth 4   #######################################       34.2k  +8.3%
         fifth 5   ########################################      34.8k +10.2%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  876
          0010     #######                                  865
          0011     #######                                  853
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3311
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.2xlarge · hotcold_100m, 2 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 63.8k | 1.0x | 5.2% | −0.6% | 62% CPU<br>36% Client:<br>&nbsp;&nbsp;ClientRead<br>3% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 64.5k | 1.0x | 6.0% | +2.0% | 70% CPU<br>30% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 64.8k | 1.0x | 5.6% | −1.5% | 64% CPU<br>36% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 871/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4871/4970 | 880/0/690/3310/0 | 4000 | −1% | 0% | 2.3MB / 0 |
| 0011 | 4855/5004 | 863/0/690/3310/0 | 4000 | −1% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################       64.7k
         fifth 2   ######################################        63.5k  -1.9%
         fifth 3   #######################################       63.7k  -1.5%
         fifth 4   ######################################        62.8k  -2.9%
         fifth 5   #######################################       64.3k  -0.6%
0010     fifth 1   #######################################       63.7k
         fifth 2   ########################################      66.0k  +3.7%
         fifth 3   #######################################       64.0k  +0.6%
         fifth 4   #######################################       64.0k  +0.5%
         fifth 5   #######################################       64.9k  +2.0%
0011     fifth 1   ########################################      65.6k
         fifth 2   #######################################       64.5k  -1.6%
         fifth 3   #######################################       63.8k  -2.7%
         fifth 4   ########################################      65.5k  -0.1%
         fifth 5   #######################################       64.6k  -1.5%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  871
          0010     #######                                  880
          0011     #######                                  863
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.2xlarge · hotcold_100m, 4 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 112.4k | 1.0x | 1.9% | −0.1% | 50% Client:<br>&nbsp;&nbsp;ClientRead<br>46% CPU<br>3% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 115.5k | 1.0x | 1.9% | +0.2% | 62% CPU<br>38% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 112.5k | 1.0x | 1.7% | −0.4% | 53% CPU<br>47% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 873/0/690/3310/0 | 4000 |  |  | 2.3MB / 0 |
| 0010 | 4875/5008 | 854/0/690/3310/0 | 4000 | −3% | 0% | 2.4MB / 0 |
| 0011 | 4870/4999 | 867/0/690/3310/0 | 4000 | −3% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################      112.2k
         fifth 2   #######################################      112.9k  +0.6%
         fifth 3   #######################################      112.4k  +0.2%
         fifth 4   #######################################      112.5k  +0.2%
         fifth 5   #######################################      112.1k  -0.1%
0010     fifth 1   ########################################     115.5k
         fifth 2   ########################################     115.3k  -0.2%
         fifth 3   ########################################     115.6k  +0.1%
         fifth 4   ########################################     115.3k  -0.2%
         fifth 5   ########################################     115.8k  +0.2%
0011     fifth 1   #######################################      112.4k
         fifth 2   #######################################      112.3k  -0.1%
         fifth 3   #######################################      113.1k  +0.6%
         fifth 4   #######################################      112.4k  -0.1%
         fifth 5   #######################################      112.0k  -0.4%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  873
          0010     #######                                  854
          0011     #######                                  867
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.2xlarge · hotcold_100m, 8 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 144.8k | 1.0x | 0.4% | +0.2% | 48% CPU<br>42% Client:<br>&nbsp;&nbsp;ClientRead<br>10% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 149.7k | 1.0x | 0.5% | +0.1% | 55% CPU<br>44% Client:<br>&nbsp;&nbsp;ClientRead<br>1% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0011 | 266.6k | 1.8x | 0.8% | −0.1% | 99% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 890/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4859/5005 | 862/0/690/3310/0 | 4000 | −5% | 0% | 2.4MB / 0 |
| 0011 | 4879/5014 | 891/0/690/3310/0 | 4000 | −10% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ######################                       144.7k
         fifth 2   ######################                       144.9k  +0.1%
         fifth 3   ######################                       144.9k  +0.1%
         fifth 4   ######################                       144.8k  +0.1%
         fifth 5   ######################                       145.0k  +0.2%
0010     fifth 1   ######################                       149.6k
         fifth 2   ######################                       149.6k  -0.0%
         fifth 3   ######################                       149.7k  +0.0%
         fifth 4   ######################                       149.8k  +0.1%
         fifth 5   ######################                       149.8k  +0.1%
0011     fifth 1   ########################################     267.1k
         fifth 2   ########################################     267.0k  -0.0%
         fifth 3   ########################################     267.5k  +0.2%
         fifth 4   ########################################     266.8k  -0.1%
         fifth 5   ########################################     266.8k  -0.1%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  890
          0010     #######                                  862
          0011     #######                                  891
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.2xlarge · hotcold_100m, 16 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 198.8k | 1.0x | 1.6% | +0.3% | 43% CPU<br>38% Client:<br>&nbsp;&nbsp;ClientRead<br>19% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 208.0k | 1.0x | 1.9% | +1.6% | 50% CPU<br>43% Client:<br>&nbsp;&nbsp;ClientRead<br>7% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0011 | 233.5k | 1.2x | 0.4% | +0.3% | 60% CPU<br>38% Client:<br>&nbsp;&nbsp;ClientRead<br>2% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 882/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4906/5016 | 877/0/690/3310/0 | 4000 | −8% | 0% | 2.4MB / 0 |
| 0011 | 4900/5017 | 928/0/690/3310/0 | 4000 | −9% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ##################################           198.7k
         fifth 2   ##################################           198.2k  -0.2%
         fifth 3   ##################################           198.6k  -0.0%
         fifth 4   ##################################           200.1k  +0.7%
         fifth 5   ##################################           199.2k  +0.3%
0010     fifth 1   ###################################          206.1k
         fifth 2   ###################################          207.5k  +0.6%
         fifth 3   ####################################         207.9k  +0.9%
         fifth 4   ####################################         209.4k  +1.6%
         fifth 5   ####################################         209.5k  +1.6%
0011     fifth 1   ########################################     233.2k
         fifth 2   ########################################     233.9k  +0.3%
         fifth 3   ########################################     233.5k  +0.1%
         fifth 4   ########################################     233.6k  +0.2%
         fifth 5   ########################################     233.9k  +0.3%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  882
          0010     #######                                  877
          0011     #######                                  928
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.2xlarge · hotcold_100m, 32 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 195.2k | 1.0x | 1.0% | +0.2% | 49% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>34% Client:<br>&nbsp;&nbsp;ClientRead<br>17% CPU |
| 0010 | 206.6k | 1.1x | 0.9% | +0.4% | 52% Client:<br>&nbsp;&nbsp;ClientRead<br>26% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>22% CPU |
| 0011 | 218.6k | 1.1x | 0.3% | −0.0% | 74% Client:<br>&nbsp;&nbsp;ClientRead<br>20% CPU<br>4% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 861/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4882/5010 | 886/0/690/3310/0 | 4000 | −8% | 0% | 2.4MB / 0 |
| 0011 | 4900/5027 | 878/0/690/3310/0 | 4000 | −8% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ####################################         194.7k
         fifth 2   ####################################         194.8k  +0.1%
         fifth 3   ####################################         196.0k  +0.7%
         fifth 4   ####################################         195.7k  +0.5%
         fifth 5   ####################################         195.1k  +0.2%
0010     fifth 1   ######################################       206.0k
         fifth 2   ######################################       207.0k  +0.5%
         fifth 3   ######################################       207.0k  +0.5%
         fifth 4   ######################################       206.8k  +0.3%
         fifth 5   ######################################       206.9k  +0.4%
0011     fifth 1   ########################################     218.8k
         fifth 2   ########################################     218.9k  +0.1%
         fifth 3   ########################################     218.7k  -0.0%
         fifth 4   ########################################     218.5k  -0.1%
         fifth 5   ########################################     218.7k  -0.0%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  861
          0010     #######                                  886
          0011     #######                                  878
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.2xlarge · hotcold_100m, 64 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 185.2k | 1.0x | 0.5% | −0.0% | 69% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>24% Client:<br>&nbsp;&nbsp;ClientRead<br>7% CPU |
| 0010 | 177.4k | 1.0x | 2.0% | −1.7% | 64% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>28% Client:<br>&nbsp;&nbsp;ClientRead<br>7% CPU |
| 0011 | 194.5k | 1.1x | 1.9% | +1.5% | 74% Client:<br>&nbsp;&nbsp;ClientRead<br>12% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>8% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 848/0/690/3310/0 | 4000 |  |  | 2.3MB / 0 |
| 0010 | 4895/5013 | 864/0/690/3310/0 | 4000 | −7% | 0% | 2.3MB / 0 |
| 0011 | 4932/5086 | 906/0/690/3310/0 | 4000 | −8% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ######################################       185.0k
         fifth 2   ######################################       185.4k  +0.2%
         fifth 3   ######################################       185.4k  +0.2%
         fifth 4   ######################################       185.4k  +0.2%
         fifth 5   ######################################       184.9k  -0.0%
0010     fifth 1   #####################################        181.3k
         fifth 2   ####################################         175.1k  -3.4%
         fifth 3   ####################################         176.1k  -2.9%
         fifth 4   ####################################         176.2k  -2.8%
         fifth 5   ####################################         178.2k  -1.7%
0011     fifth 1   #######################################      192.7k
         fifth 2   #######################################      192.8k  +0.1%
         fifth 3   ########################################     195.2k  +1.3%
         fifth 4   ########################################     196.5k  +2.0%
         fifth 5   ########################################     195.6k  +1.5%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  848
          0010     #######                                  864
          0011     #######                                  906
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.2xlarge · hotcold_100m, 128 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 163.1k | 1.0x | 0.4% | −0.1% | 76% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>17% Client:<br>&nbsp;&nbsp;ClientRead<br>6% CPU |
| 0010 | 166.7k | 1.0x | 0.3% | +0.0% | 85% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>11% Client:<br>&nbsp;&nbsp;ClientRead<br>3% CPU |
| 0011 | 183.3k | 1.1x | 1.3% | +0.3% | 45% Client:<br>&nbsp;&nbsp;ClientRead<br>45% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>4% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 864/0/690/3310/0 | 4000 |  |  | 2.3MB / 0 |
| 0010 | 4917/5181 | 874/0/690/3310/0 | 4000 | −8% | 0% | 2.4MB / 0 |
| 0011 | 4938/5176 | 965/0/690/3310/0 | 4000 | −10% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ####################################         163.2k
         fifth 2   ####################################         163.3k  +0.1%
         fifth 3   ####################################         163.1k  -0.1%
         fifth 4   ###################################          162.9k  -0.2%
         fifth 5   ####################################         163.1k  -0.1%
0010     fifth 1   ####################################         166.5k
         fifth 2   ####################################         166.8k  +0.1%
         fifth 3   ####################################         166.7k  +0.1%
         fifth 4   ####################################         166.8k  +0.2%
         fifth 5   ####################################         166.6k  +0.0%
0011     fifth 1   ########################################     183.1k
         fifth 2   ########################################     183.2k  +0.1%
         fifth 3   ########################################     183.6k  +0.3%
         fifth 4   ########################################     183.1k  -0.0%
         fifth 5   ########################################     183.7k  +0.3%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  864
          0010     #######                                  874
          0011     ########                                 965
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.2xlarge · hotcold_100m, 256 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 163.3k | 1.0x | 0.6% | −0.2% | 83% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>14% Client:<br>&nbsp;&nbsp;ClientRead<br>3% CPU |
| 0010 | 165.3k | 1.0x | 0.6% | +0.2% | 92% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>5% Client:<br>&nbsp;&nbsp;ClientRead<br>2% CPU |
| 0011 | 173.7k | 1.1x | 0.8% | −0.7% | 60% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>24% LWLock:<br>&nbsp;&nbsp;pg_stat_statements_dealloc<br>13% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 844/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4943/5253 | 913/0/690/3310/0 | 4000 | −13% | 0% | 2.3MB / 0 |
| 0011 | 4986/5251 | 971/0/690/3310/0 | 4000 | −21% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #####################################        163.5k
         fifth 2   #####################################        163.3k  -0.2%
         fifth 3   #####################################        163.3k  -0.1%
         fifth 4   #####################################        163.2k  -0.2%
         fifth 5   #####################################        163.3k  -0.2%
0010     fifth 1   ######################################       164.9k
         fifth 2   ######################################       165.8k  +0.5%
         fifth 3   ######################################       165.1k  +0.1%
         fifth 4   ######################################       165.5k  +0.4%
         fifth 5   ######################################       165.3k  +0.2%
0011     fifth 1   ########################################     173.9k
         fifth 2   ########################################     173.6k  -0.2%
         fifth 3   ########################################     173.5k  -0.2%
         fifth 4   ########################################     174.6k  +0.4%
         fifth 5   ########################################     172.7k  -0.7%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  844
          0010     #######                                  913
          0011     ########                                 971
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.2xlarge · hotcold_100m, 512 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 155.2k | 1.0x | 1.9% | −0.8% | 90% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>8% Client:<br>&nbsp;&nbsp;ClientRead<br>2% CPU |
| 0010 | 157.2k | 1.0x | 0.9% | +0.2% | 93% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>3% Client:<br>&nbsp;&nbsp;ClientRead<br>2% LWLock:<br>&nbsp;&nbsp;pg_stat_statements_dealloc |
| 0011 | 167.0k | 1.1x | 0.8% | +1.2% | 70% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>22% LWLock:<br>&nbsp;&nbsp;pg_stat_statements_dealloc<br>7% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 836/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4916/5309 | 945/0/690/3310/0 | 4000 | −17% | 0% | 2.4MB / 0 |
| 0011 | 5086/5327 | 1024/0/714/3286/0 | 4000 | −28% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #####################################        155.6k
         fifth 2   #####################################        154.4k  -0.8%
         fifth 3   #####################################        155.9k  +0.2%
         fifth 4   #####################################        155.8k  +0.1%
         fifth 5   #####################################        154.4k  -0.8%
0010     fifth 1   ######################################       157.3k
         fifth 2   #####################################        157.1k  -0.2%
         fifth 3   #####################################        157.1k  -0.1%
         fifth 4   ######################################       157.2k  -0.1%
         fifth 5   ######################################       157.6k  +0.2%
0011     fifth 1   ########################################     165.6k
         fifth 2   ########################################     167.4k  +1.0%
         fifth 3   ########################################     167.3k  +1.0%
         fifth 4   ########################################     167.3k  +1.0%
         fifth 5   ########################################     167.6k  +1.2%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  836
          0010     ########                                 945
          0011     ########                                 1024
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   714
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3286
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.2xlarge · hotcold_1500, 1 client

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 34.1k | 1.0x | 8.4% | +1.2% | 78% CPU<br>22% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 33.3k | 1.0x | 6.7% | +2.4% | 83% CPU<br>17% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 33.8k | 1.0x | 7.3% | −2.8% | 86% CPU<br>14% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 160/0/819/3931/0 | 3997 |  |  | 2.4MB / 0 |
| 0010 | 4888/4991 | 125/0/820/3930/0 | 3997 | +0% | 0% | 2.4MB / 0 |
| 0011 | 4918/5001 | 160/0/820/3930/0 | 4000 | −1% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ######################################        33.3k
         fifth 2   ########################################      34.4k  +3.3%
         fifth 3   ########################################      34.7k  +4.4%
         fifth 4   ########################################      34.4k  +3.4%
         fifth 5   #######################################       33.7k  +1.2%
0010     fifth 1   ######################################        32.9k
         fifth 2   #######################################       34.3k  +4.2%
         fifth 3   ######################################        32.9k  +0.2%
         fifth 4   ######################################        32.9k  +0.2%
         fifth 5   #######################################       33.7k  +2.4%
0011     fifth 1   ########################################      34.5k
         fifth 2   #######################################       33.7k  -2.5%
         fifth 3   #######################################       33.9k  -1.8%
         fifth 4   ######################################        33.4k  -3.3%
         fifth 5   #######################################       33.6k  -2.8%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        160
          0010     #                                        125
          0011     #                                        160
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream #######                                  819
          0010     #######                                  820
          0011     #######                                  820
1-5min    upstream ###############################          3931
          0010     ###############################          3930
          0011     ###############################          3930
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.2xlarge · hotcold_1500, 2 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 65.0k | 1.0x | 5.2% | −0.6% | 63% CPU<br>37% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 64.3k | 1.0x | 5.6% | −0.6% | 69% CPU<br>30% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 65.1k | 1.0x | 5.4% | +0.4% | 66% CPU<br>34% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 148/1/820/3929/0 | 4000 |  |  | 2.3MB / 0 |
| 0010 | 4918/5085 | 149/1/821/3925/0 | 4000 | +0% | 0% | 2.4MB / 0 |
| 0011 | 4925/5017 | 131/2/822/3924/0 | 4000 | +0% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################      65.1k
         fifth 2   ########################################      65.7k  +1.0%
         fifth 3   #######################################       64.0k  -1.7%
         fifth 4   ########################################      65.6k  +0.8%
         fifth 5   #######################################       64.7k  -0.6%
0010     fifth 1   #######################################       63.9k
         fifth 2   #######################################       64.3k  +0.5%
         fifth 3   #######################################       64.8k  +1.3%
         fifth 4   #######################################       64.7k  +1.2%
         fifth 5   #######################################       63.6k  -0.6%
0011     fifth 1   ########################################      65.3k
         fifth 2   #######################################       64.3k  -1.6%
         fifth 3   ########################################      65.1k  -0.3%
         fifth 4   ########################################      65.3k  -0.1%
         fifth 5   ########################################      65.6k  +0.4%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        148
          0010     #                                        149
          0011     #                                        131
1-10s     upstream                                          1
          0010                                              1
          0011                                              2
10s-1min  upstream #######                                  820
          0010     #######                                  821
          0011     #######                                  822
1-5min    upstream ###############################          3929
          0010     ###############################          3925
          0011     ###############################          3924
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.2xlarge · hotcold_1500, 4 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 111.2k | 1.0x | 1.6% | −0.8% | 49% CPU<br>49% Client:<br>&nbsp;&nbsp;ClientRead<br>2% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 113.2k | 1.0x | 1.7% | −0.4% | 56% CPU<br>44% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 113.1k | 1.0x | 1.6% | +0.4% | 51% CPU<br>49% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 123/1/821/3928/0 | 3999 |  |  | 2.3MB / 0 |
| 0010 | 4960/5073 | 148/2/824/3918/0 | 4000 | −1% | 0% | 2.4MB / 0 |
| 0011 | 4969/5108 | 165/2/824/3919/0 | 4000 | −1% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################      111.6k
         fifth 2   #######################################      111.1k  -0.4%
         fifth 3   #######################################      111.0k  -0.5%
         fifth 4   #######################################      111.5k  -0.0%
         fifth 5   #######################################      110.7k  -0.8%
0010     fifth 1   ########################################     113.2k
         fifth 2   ########################################     112.8k  -0.3%
         fifth 3   ########################################     113.3k  +0.1%
         fifth 4   ########################################     113.9k  +0.6%
         fifth 5   ########################################     112.8k  -0.4%
0011     fifth 1   ########################################     112.7k
         fifth 2   ########################################     113.4k  +0.5%
         fifth 3   ########################################     113.2k  +0.4%
         fifth 4   ########################################     113.2k  +0.4%
         fifth 5   ########################################     113.2k  +0.4%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        123
          0010     #                                        148
          0011     #                                        165
1-10s     upstream                                          1
          0010                                              2
          0011                                              2
10s-1min  upstream #######                                  821
          0010     #######                                  824
          0011     #######                                  824
1-5min    upstream ###############################          3928
          0010     ###############################          3918
          0011     ###############################          3919
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.2xlarge · hotcold_1500, 8 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 191.6k | 1.0x | 8.5% | +1.5% | 74% CPU<br>19% Client:<br>&nbsp;&nbsp;ClientRead<br>7% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 250.0k | 1.3x | 6.6% | −2.9% | 94% CPU<br>5% Client:<br>&nbsp;&nbsp;ClientRead<br>1% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0011 | 271.7k | 1.4x | 0.9% | −0.1% | 98% CPU<br>1% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 123/1/821/3927/0 | 4000 |  |  | 2.3MB / 0 |
| 0010 | 5115/5241 | 117/6/842/3888/0 | 4000 | −3% | 0% | 2.2MB / 0 |
| 0011 | 5137/5270 | 168/5/836/3896/0 | 4000 | −3% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ############################                 190.4k
         fifth 2   ###########################                  186.7k  -1.9%
         fifth 3   #############################                195.4k  +2.6%
         fifth 4   ############################                 191.9k  +0.8%
         fifth 5   ############################                 193.2k  +1.5%
0010     fifth 1   #####################################        252.7k
         fifth 2   #####################################        251.8k  -0.4%
         fifth 3   #####################################        250.9k  -0.7%
         fifth 4   #####################################        252.2k  -0.2%
         fifth 5   ####################################         245.5k  -2.9%
0011     fifth 1   ########################################     272.4k
         fifth 2   ########################################     272.0k  -0.1%
         fifth 3   ########################################     271.1k  -0.5%
         fifth 4   ########################################     272.7k  +0.1%
         fifth 5   ########################################     272.0k  -0.1%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        123
          0010     #                                        117
          0011     #                                        168
1-10s     upstream                                          1
          0010                                              6
          0011                                              5
10s-1min  upstream #######                                  821
          0010     #######                                  842
          0011     #######                                  836
1-5min    upstream ###############################          3927
          0010     ###############################          3888
          0011     ###############################          3896
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.2xlarge · hotcold_1500, 16 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 221.9k | 1.0x | 1.1% | +0.6% | 42% CPU<br>40% Client:<br>&nbsp;&nbsp;ClientRead<br>18% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 234.3k | 1.1x | 0.7% | +0.5% | 60% CPU<br>39% Client:<br>&nbsp;&nbsp;ClientRead<br>2% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0011 | 237.9k | 1.1x | 0.3% | +0.1% | 58% CPU<br>41% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 117/1/821/3927/0 | 3999 |  |  | 2.4MB / 0 |
| 0010 | 5156/5310 | 154/10/853/3874/0 | 4000 | −3% | 0% | 2.3MB / 0 |
| 0011 | 5185/5365 | 159/9/848/3879/0 | 4000 | −3% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #####################################        220.8k
         fifth 2   #####################################        222.5k  +0.8%
         fifth 3   #####################################        222.6k  +0.8%
         fifth 4   #####################################        222.0k  +0.5%
         fifth 5   #####################################        222.2k  +0.6%
0010     fifth 1   #######################################      234.2k
         fifth 2   #######################################      234.9k  +0.3%
         fifth 3   #######################################      233.7k  -0.2%
         fifth 4   #######################################      234.5k  +0.1%
         fifth 5   #######################################      235.3k  +0.5%
0011     fifth 1   ########################################     238.2k
         fifth 2   ########################################     238.0k  -0.1%
         fifth 3   ########################################     237.8k  -0.2%
         fifth 4   ########################################     237.6k  -0.3%
         fifth 5   ########################################     238.5k  +0.1%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        117
          0010     #                                        154
          0011     #                                        159
1-10s     upstream                                          1
          0010                                              10
          0011                                              9
10s-1min  upstream #######                                  821
          0010     #######                                  853
          0011     #######                                  848
1-5min    upstream ###############################          3927
          0010     ###############################          3874
          0011     ###############################          3879
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.2xlarge · hotcold_1500, 32 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 212.1k | 1.0x | 0.6% | +0.3% | 48% Client:<br>&nbsp;&nbsp;ClientRead<br>35% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>18% CPU |
| 0010 | 216.5k | 1.0x | 0.4% | −0.0% | 76% Client:<br>&nbsp;&nbsp;ClientRead<br>20% CPU<br>4% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0011 | 222.0k | 1.0x | 0.3% | −0.1% | 80% Client:<br>&nbsp;&nbsp;ClientRead<br>18% CPU<br>2% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 111/1/822/3926/0 | 4000 |  |  | 2.3MB / 0 |
| 0010 | 5224/5416 | 132/21/890/3815/0 | 4000 | −3% | 0% | 2.4MB / 0 |
| 0011 | 5214/5409 | 160/21/886/3822/0 | 4000 | −3% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ######################################       211.8k
         fifth 2   ######################################       212.3k  +0.2%
         fifth 3   ######################################       212.4k  +0.3%
         fifth 4   ######################################       212.3k  +0.2%
         fifth 5   ######################################       212.3k  +0.3%
0010     fifth 1   #######################################      216.6k
         fifth 2   #######################################      217.1k  +0.3%
         fifth 3   #######################################      216.4k  -0.1%
         fifth 4   #######################################      216.4k  -0.1%
         fifth 5   #######################################      216.6k  -0.0%
0011     fifth 1   ########################################     222.3k
         fifth 2   ########################################     222.0k  -0.1%
         fifth 3   ########################################     222.0k  -0.1%
         fifth 4   ########################################     222.2k  -0.1%
         fifth 5   ########################################     222.0k  -0.1%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        111
          0010     #                                        132
          0011     #                                        160
1-10s     upstream                                          1
          0010                                              21
          0011                                              21
10s-1min  upstream #######                                  822
          0010     #######                                  890
          0011     #######                                  886
1-5min    upstream ###############################          3926
          0010     ###############################          3815
          0011     ###############################          3822
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.2xlarge · hotcold_1500, 64 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 179.4k | 1.0x | 0.8% | +0.0% | 47% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>44% Client:<br>&nbsp;&nbsp;ClientRead<br>9% CPU |
| 0010 | 180.1k | 1.0x | 1.0% | +0.2% | 67% Client:<br>&nbsp;&nbsp;ClientRead<br>22% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>11% CPU |
| 0011 | 207.0k | 1.2x | 0.6% | −0.1% | 85% Client:<br>&nbsp;&nbsp;ClientRead<br>8% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>6% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 90/1/822/3926/0 | 4000 |  |  | 2.3MB / 0 |
| 0010 | 5185/5393 | 161/28/902/3796/0 | 4000 | −3% | 0% | 2.4MB / 0 |
| 0011 | 5204/5439 | 162/38/916/3770/0 | 4000 | −3% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ###################################          179.6k
         fifth 2   ###################################          179.0k  -0.3%
         fifth 3   ###################################          179.4k  -0.1%
         fifth 4   ###################################          179.0k  -0.3%
         fifth 5   ###################################          179.6k  +0.0%
0010     fifth 1   ###################################          179.9k
         fifth 2   ###################################          179.5k  -0.3%
         fifth 3   ###################################          179.9k  -0.0%
         fifth 4   ###################################          180.2k  +0.1%
         fifth 5   ###################################          180.3k  +0.2%
0011     fifth 1   ########################################     206.9k
         fifth 2   ########################################     207.2k  +0.1%
         fifth 3   ########################################     207.0k  +0.0%
         fifth 4   ########################################     207.1k  +0.1%
         fifth 5   ########################################     206.8k  -0.1%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        90
          0010     #                                        161
          0011     #                                        162
1-10s     upstream                                          1
          0010                                              28
          0011                                              38
10s-1min  upstream #######                                  822
          0010     #######                                  902
          0011     #######                                  916
1-5min    upstream ###############################          3926
          0010     ##############################           3796
          0011     ##############################           3770
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.2xlarge · hotcold_1500, 128 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 171.7k | 1.0x | 0.4% | +0.2% | 67% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>29% Client:<br>&nbsp;&nbsp;ClientRead<br>4% CPU |
| 0010 | 172.9k | 1.0x | 0.9% | +0.0% | 61% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>36% Client:<br>&nbsp;&nbsp;ClientRead<br>3% CPU |
| 0011 | 191.4k | 1.1x | 0.4% | −0.1% | 68% Client:<br>&nbsp;&nbsp;ClientRead<br>25% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>5% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 87/1/823/3925/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5211/5382 | 176/45/921/3746/0 | 4000 | −3% | 0% | 2.4MB / 0 |
| 0011 | 5234/5418 | 197/49/962/3697/0 | 4000 | −2% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ####################################         171.4k
         fifth 2   ####################################         171.8k  +0.2%
         fifth 3   ####################################         171.7k  +0.2%
         fifth 4   ####################################         171.6k  +0.1%
         fifth 5   ####################################         171.8k  +0.2%
0010     fifth 1   ####################################         172.9k
         fifth 2   ####################################         172.5k  -0.2%
         fifth 3   ####################################         173.1k  +0.1%
         fifth 4   ####################################         173.1k  +0.1%
         fifth 5   ####################################         172.9k  +0.0%
0011     fifth 1   ########################################     191.6k
         fifth 2   ########################################     191.5k  -0.0%
         fifth 3   ########################################     191.5k  -0.1%
         fifth 4   ########################################     191.2k  -0.2%
         fifth 5   ########################################     191.5k  -0.1%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        87
          0010     #                                        176
          0011     ##                                       197
1-10s     upstream                                          1
          0010                                              45
          0011                                              49
10s-1min  upstream #######                                  823
          0010     #######                                  921
          0011     ########                                 962
1-5min    upstream ###############################          3925
          0010     ##############################           3746
          0011     ##############################           3697
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.2xlarge · hotcold_1500, 256 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 173.7k | 1.0x | 0.5% | +0.3% | 83% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>14% Client:<br>&nbsp;&nbsp;ClientRead<br>3% CPU |
| 0010 | 175.7k | 1.0x | 1.2% | +0.5% | 85% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>13% Client:<br>&nbsp;&nbsp;ClientRead<br>2% CPU |
| 0011 | 189.9k | 1.1x | 0.6% | +0.3% | 58% Client:<br>&nbsp;&nbsp;ClientRead<br>38% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>2% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 97/7/845/3895/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5238/5384 | 201/62/935/3703/0 | 4000 | −4% | 0% | 2.4MB / 0 |
| 0011 | 5259/5423 | 246/74/1003/3617/0 | 4000 | −3% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #####################################        173.7k
         fifth 2   ####################################         173.4k  -0.2%
         fifth 3   #####################################        174.0k  +0.2%
         fifth 4   #####################################        173.7k  +0.0%
         fifth 5   #####################################        174.2k  +0.3%
0010     fifth 1   #####################################        175.2k
         fifth 2   #####################################        175.9k  +0.4%
         fifth 3   #####################################        175.6k  +0.2%
         fifth 4   #####################################        175.7k  +0.3%
         fifth 5   #####################################        176.0k  +0.5%
0011     fifth 1   ########################################     189.4k
         fifth 2   ########################################     190.2k  +0.4%
         fifth 3   ########################################     190.1k  +0.4%
         fifth 4   ########################################     190.1k  +0.4%
         fifth 5   ########################################     190.0k  +0.3%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        97
          0010     ##                                       201
          0011     ##                                       246
1-10s     upstream                                          7
          0010                                              62
          0011     #                                        74
10s-1min  upstream #######                                  845
          0010     #######                                  935
          0011     ########                                 1003
1-5min    upstream ###############################          3895
          0010     ##############################           3703
          0011     #############################            3617
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.2xlarge · hotcold_1500, 512 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 171.1k | 1.0x | 1.5% | −0.2% | 87% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>12% Client:<br>&nbsp;&nbsp;ClientRead<br>1% CPU |
| 0010 | 174.4k | 1.0x | 1.5% | +1.0% | 90% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>9% Client:<br>&nbsp;&nbsp;ClientRead<br>1% CPU |
| 0011 | 184.5k | 1.1x | 0.9% | +0.9% | 64% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>33% Client:<br>&nbsp;&nbsp;ClientRead<br>1% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 103/18/869/3856/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5331/5390 | 225/77/989/3603/0 | 4000 | −6% | 0% | 2.3MB / 0 |
| 0011 | 5277/5400 | 248/90/1014/3598/0 | 4000 | −4% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #####################################        171.1k
         fifth 2   #####################################        171.3k  +0.2%
         fifth 3   #####################################        171.2k  +0.1%
         fifth 4   #####################################        171.7k  +0.4%
         fifth 5   #####################################        170.6k  -0.2%
0010     fifth 1   ######################################       174.6k
         fifth 2   #####################################        173.8k  -0.4%
         fifth 3   ######################################       174.0k  -0.3%
         fifth 4   ######################################       174.0k  -0.3%
         fifth 5   ######################################       176.4k  +1.0%
0011     fifth 1   ########################################     183.8k
         fifth 2   ########################################     184.4k  +0.3%
         fifth 3   ########################################     185.0k  +0.7%
         fifth 4   ########################################     184.9k  +0.6%
         fifth 5   ########################################     185.4k  +0.9%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        103
          0010     ##                                       225
          0011     ##                                       248
1-10s     upstream                                          18
          0010     #                                        77
          0011     #                                        90
10s-1min  upstream #######                                  869
          0010     ########                                 989
          0011     ########                                 1014
1-5min    upstream ###############################          3856
          0010     #############################            3603
          0011     #############################            3598
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.2xlarge · select_only, 1 client

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 35.4k | 1.0x | 8.6% | +1.8% | 68% CPU<br>27% Client:<br>&nbsp;&nbsp;ClientRead<br>5% IO:DataFileRead |
| 0010 | 35.0k | 1.0x | 7.3% | +1.5% | 65% CPU<br>29% Client:<br>&nbsp;&nbsp;ClientRead<br>6% IO:DataFileRead |
| 0011 | 34.8k | 1.0x | 6.4% | −1.6% | 68% CPU<br>27% Client:<br>&nbsp;&nbsp;ClientRead<br>5% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ######################################        34.9k
         fifth 2   ########################################      36.5k  +4.6%
         fifth 3   ########################################      36.2k  +3.7%
         fifth 4   #####################################         33.9k  -2.7%
         fifth 5   #######################################       35.5k  +1.8%
0010     fifth 1   #######################################       35.3k
         fifth 2   #####################################         34.2k  -3.1%
         fifth 3   #######################################       35.3k  +0.0%
         fifth 4   ######################################        34.6k  -1.8%
         fifth 5   #######################################       35.8k  +1.5%
0011     fifth 1   ######################################        34.8k
         fifth 2   ######################################        34.5k  -1.0%
         fifth 3   #######################################       35.3k  +1.4%
         fifth 4   ######################################        35.0k  +0.4%
         fifth 5   ######################################        34.3k  -1.6%
```

#### c7i.2xlarge · select_only, 2 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 67.5k | 1.0x | 5.0% | −1.2% | 54% CPU<br>44% Client:<br>&nbsp;&nbsp;ClientRead<br>3% IO:DataFileRead |
| 0010 | 67.1k | 1.0x | 5.0% | +2.5% | 59% CPU<br>37% Client:<br>&nbsp;&nbsp;ClientRead<br>4% IO:DataFileRead |
| 0011 | 66.3k | 1.0x | 4.3% | −0.8% | 56% CPU<br>41% Client:<br>&nbsp;&nbsp;ClientRead<br>3% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################      68.1k
         fifth 2   ########################################      67.3k  -1.1%
         fifth 3   ########################################      68.1k  +0.0%
         fifth 4   #######################################       67.1k  -1.4%
         fifth 5   ########################################      67.3k  -1.2%
0010     fifth 1   #######################################       65.8k
         fifth 2   ########################################      67.6k  +2.7%
         fifth 3   #######################################       67.0k  +1.8%
         fifth 4   ########################################      67.3k  +2.2%
         fifth 5   ########################################      67.5k  +2.5%
0011     fifth 1   #######################################       66.7k
         fifth 2   ######################################        65.0k  -2.5%
         fifth 3   #######################################       66.9k  +0.3%
         fifth 4   #######################################       66.7k  +0.0%
         fifth 5   #######################################       66.2k  -0.8%
```

#### c7i.2xlarge · select_only, 4 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 120.9k | 1.0x | 1.4% | −0.2% | 52% Client:<br>&nbsp;&nbsp;ClientRead<br>46% CPU<br>2% IO:DataFileRead |
| 0010 | 119.8k | 1.0x | 1.2% | −0.2% | 50% Client:<br>&nbsp;&nbsp;ClientRead<br>49% CPU<br>1% IO:DataFileRead |
| 0011 | 120.9k | 1.0x | 1.1% | −0.0% | 50% Client:<br>&nbsp;&nbsp;ClientRead<br>48% CPU<br>2% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################     121.2k
         fifth 2   ########################################     120.9k  -0.3%
         fifth 3   ########################################     120.4k  -0.7%
         fifth 4   ########################################     121.0k  -0.2%
         fifth 5   ########################################     121.0k  -0.2%
0010     fifth 1   ########################################     120.2k
         fifth 2   #######################################      119.5k  -0.5%
         fifth 3   ########################################     120.0k  -0.1%
         fifth 4   #######################################      119.7k  -0.4%
         fifth 5   ########################################     119.9k  -0.2%
0011     fifth 1   ########################################     121.1k
         fifth 2   ########################################     120.9k  -0.2%
         fifth 3   ########################################     120.5k  -0.5%
         fifth 4   ########################################     121.2k  +0.1%
         fifth 5   ########################################     121.1k  -0.0%
```

#### c7i.2xlarge · select_only, 8 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 307.2k | 1.0x | 0.8% | +0.2% | 95% CPU<br>3% IO:DataFileRead<br>2% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 305.8k | 1.0x | 2.2% | −1.3% | 95% CPU<br>3% IO:DataFileRead<br>2% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 306.6k | 1.0x | 1.1% | +0.3% | 97% CPU<br>2% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################     307.1k
         fifth 2   ########################################     307.3k  +0.0%
         fifth 3   ########################################     307.3k  +0.1%
         fifth 4   ########################################     307.1k  -0.0%
         fifth 5   ########################################     307.8k  +0.2%
0010     fifth 1   ########################################     307.3k
         fifth 2   ########################################     307.1k  -0.1%
         fifth 3   ########################################     304.2k  -1.0%
         fifth 4   ########################################     307.4k  +0.0%
         fifth 5   #######################################      303.3k  -1.3%
0011     fifth 1   ########################################     306.0k
         fifth 2   ########################################     306.0k  +0.0%
         fifth 3   ########################################     306.6k  +0.2%
         fifth 4   ########################################     307.7k  +0.6%
         fifth 5   ########################################     307.0k  +0.3%
```

#### c7i.2xlarge · select_only, 16 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 274.7k | 1.0x | 0.6% | +0.8% | 68% Client:<br>&nbsp;&nbsp;ClientRead<br>29% CPU<br>2% IO:DataFileRead |
| 0010 | 272.8k | 1.0x | 0.5% | −0.5% | 73% Client:<br>&nbsp;&nbsp;ClientRead<br>25% CPU<br>1% IO:DataFileRead |
| 0011 | 273.3k | 1.0x | 0.5% | −0.2% | 70% Client:<br>&nbsp;&nbsp;ClientRead<br>29% CPU<br>2% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################     273.4k
         fifth 2   ########################################     274.9k  +0.6%
         fifth 3   ########################################     275.1k  +0.6%
         fifth 4   ########################################     275.2k  +0.7%
         fifth 5   ########################################     275.6k  +0.8%
0010     fifth 1   ########################################     273.4k
         fifth 2   ########################################     272.4k  -0.4%
         fifth 3   ########################################     273.7k  +0.1%
         fifth 4   ########################################     273.0k  -0.1%
         fifth 5   #######################################      272.1k  -0.5%
0011     fifth 1   ########################################     273.4k
         fifth 2   ########################################     273.2k  -0.1%
         fifth 3   ########################################     273.5k  +0.0%
         fifth 4   ########################################     273.8k  +0.2%
         fifth 5   ########################################     273.0k  -0.2%
```

#### c7i.2xlarge · select_only, 32 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 252.4k | 1.0x | 0.6% | −0.3% | 79% Client:<br>&nbsp;&nbsp;ClientRead<br>18% CPU<br>2% LWLock:<br>&nbsp;&nbsp;BufferMapping |
| 0010 | 255.7k | 1.0x | 0.5% | −0.4% | 76% Client:<br>&nbsp;&nbsp;ClientRead<br>20% CPU<br>4% LWLock:<br>&nbsp;&nbsp;BufferMapping |
| 0011 | 255.5k | 1.0x | 0.5% | −0.2% | 77% Client:<br>&nbsp;&nbsp;ClientRead<br>21% CPU<br>2% LWLock:<br>&nbsp;&nbsp;BufferMapping |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################     253.5k
         fifth 2   #######################################      252.7k  -0.3%
         fifth 3   #######################################      251.6k  -0.7%
         fifth 4   #######################################      252.2k  -0.5%
         fifth 5   #######################################      252.7k  -0.3%
0010     fifth 1   ########################################     256.1k
         fifth 2   ########################################     255.7k  -0.2%
         fifth 3   ########################################     256.4k  +0.1%
         fifth 4   ########################################     256.1k  -0.0%
         fifth 5   ########################################     255.0k  -0.4%
0011     fifth 1   ########################################     255.5k
         fifth 2   ########################################     256.5k  +0.4%
         fifth 3   ########################################     255.6k  +0.0%
         fifth 4   ########################################     255.9k  +0.1%
         fifth 5   ########################################     255.1k  -0.2%
```

#### c7i.2xlarge · select_only, 64 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 233.6k | 1.0x | 1.2% | +0.7% | 93% Client:<br>&nbsp;&nbsp;ClientRead<br>3% CPU<br>3% Timeout:<br>&nbsp;&nbsp;SpinDelay |
| 0010 | 235.9k | 1.0x | 1.1% | +0.0% | 94% Client:<br>&nbsp;&nbsp;ClientRead<br>5% CPU |
| 0011 | 235.9k | 1.0x | 1.0% | +1.2% | 96% Client:<br>&nbsp;&nbsp;ClientRead<br>4% CPU |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################      233.5k
         fifth 2   #######################################      233.1k  -0.2%
         fifth 3   #######################################      233.2k  -0.1%
         fifth 4   #######################################      234.3k  +0.3%
         fifth 5   ########################################     235.2k  +0.7%
0010     fifth 1   ########################################     235.2k
         fifth 2   ########################################     236.6k  +0.6%
         fifth 3   ########################################     237.6k  +1.0%
         fifth 4   ########################################     235.8k  +0.3%
         fifth 5   ########################################     235.3k  +0.0%
0011     fifth 1   #######################################      234.1k
         fifth 2   ########################################     237.1k  +1.3%
         fifth 3   ########################################     236.7k  +1.1%
         fifth 4   ########################################     235.9k  +0.8%
         fifth 5   ########################################     236.9k  +1.2%
```

#### c7i.2xlarge · select_only, 128 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 214.9k | 1.0x | 1.4% | +2.0% | 88% Client:<br>&nbsp;&nbsp;ClientRead<br>10% LWLock:<br>&nbsp;&nbsp;BufferMapping<br>2% CPU |
| 0010 | 212.9k | 1.0x | 1.4% | +2.4% | 90% Client:<br>&nbsp;&nbsp;ClientRead<br>7% LWLock:<br>&nbsp;&nbsp;BufferMapping<br>2% CPU |
| 0011 | 213.0k | 1.0x | 1.5% | +1.9% | 86% Client:<br>&nbsp;&nbsp;ClientRead<br>11% LWLock:<br>&nbsp;&nbsp;BufferMapping<br>2% CPU |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################      212.5k
         fifth 2   ########################################     215.9k  +1.6%
         fifth 3   ########################################     215.7k  +1.5%
         fifth 4   ########################################     215.5k  +1.4%
         fifth 5   ########################################     216.7k  +2.0%
0010     fifth 1   #######################################      209.5k
         fifth 2   ########################################     214.3k  +2.3%
         fifth 3   ########################################     214.1k  +2.2%
         fifth 4   #######################################      213.7k  +2.0%
         fifth 5   ########################################     214.5k  +2.4%
0011     fifth 1   #######################################      209.8k
         fifth 2   #######################################      213.9k  +2.0%
         fifth 3   ########################################     214.4k  +2.2%
         fifth 4   ########################################     214.4k  +2.2%
         fifth 5   #######################################      213.8k  +1.9%
```

#### c7i.2xlarge · select_only, 256 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 202.3k | 1.0x | 1.8% | +3.4% | 81% Client:<br>&nbsp;&nbsp;ClientRead<br>18% LWLock:<br>&nbsp;&nbsp;BufferMapping |
| 0010 | 203.2k | 1.0x | 1.9% | +3.2% | 92% Client:<br>&nbsp;&nbsp;ClientRead<br>8% LWLock:<br>&nbsp;&nbsp;BufferMapping |
| 0011 | 201.1k | 1.0x | 2.0% | +3.8% | 88% Client:<br>&nbsp;&nbsp;ClientRead<br>11% LWLock:<br>&nbsp;&nbsp;BufferMapping |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ######################################       197.6k
         fifth 2   ########################################     203.9k  +3.2%
         fifth 3   ########################################     204.2k  +3.3%
         fifth 4   ########################################     203.7k  +3.1%
         fifth 5   ########################################     204.2k  +3.4%
0010     fifth 1   #######################################      198.0k
         fifth 2   ########################################     204.7k  +3.4%
         fifth 3   ########################################     205.4k  +3.7%
         fifth 4   ########################################     205.2k  +3.6%
         fifth 5   ########################################     204.3k  +3.2%
0011     fifth 1   ######################################       195.7k
         fifth 2   #######################################      202.5k  +3.5%
         fifth 3   ########################################     202.9k  +3.7%
         fifth 4   ########################################     203.1k  +3.8%
         fifth 5   ########################################     203.1k  +3.8%
```

#### c7i.2xlarge · select_only, 512 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 194.8k | 1.0x | 2.6% | +5.9% | 58% Client:<br>&nbsp;&nbsp;ClientRead<br>41% LWLock:<br>&nbsp;&nbsp;BufferMapping |
| 0010 | 192.7k | 1.0x | 2.7% | +6.7% | 73% Client:<br>&nbsp;&nbsp;ClientRead<br>27% LWLock:<br>&nbsp;&nbsp;BufferMapping |
| 0011 | 193.8k | 1.0x | 2.7% | +6.5% | 82% Client:<br>&nbsp;&nbsp;ClientRead<br>17% LWLock:<br>&nbsp;&nbsp;BufferMapping |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ######################################       187.0k
         fifth 2   ########################################     196.2k  +4.9%
         fifth 3   ########################################     197.8k  +5.8%
         fifth 4   ########################################     198.0k  +5.9%
         fifth 5   ########################################     198.0k  +5.9%
0010     fifth 1   #####################################        184.7k
         fifth 2   #######################################      193.1k  +4.5%
         fifth 3   #######################################      195.1k  +5.6%
         fifth 4   ########################################     195.8k  +6.0%
         fifth 5   ########################################     197.0k  +6.7%
0011     fifth 1   #####################################        185.5k
         fifth 2   #######################################      195.2k  +5.2%
         fifth 3   ########################################     196.1k  +5.7%
         fifth 4   ########################################     197.5k  +6.5%
         fifth 5   ########################################     197.6k  +6.5%
```

## c7i.8xlarge, c7i.24xlarge, c7i.48xlarge, 5 min per build, min/max reset every 5 s

Fleet `pgss-v7csb1g-5min-large-20261208T0115Z`.

### c7i.8xlarge, 32 vCPUs

#### c7i.8xlarge · hotcold_100m, 1 client

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 33.4k | 1.0x | 0.8% | +0.5% | 87% CPU<br>13% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 33.1k | 1.0x | 2.6% | +2.0% | 93% CPU<br>7% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 33.4k | 1.0x | 3.9% | +0.7% | 94% CPU<br>6% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 864/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4876/4993 | 881/0/690/3310/0 | 4000 | +0% | 0% | 2.4MB / 0 |
| 0011 | 4865/4967 | 891/0/690/3310/0 | 4000 | +0% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################       33.3k
         fifth 2   #######################################       33.4k  +0.1%
         fifth 3   #######################################       33.4k  +0.4%
         fifth 4   #######################################       33.5k  +0.5%
         fifth 5   #######################################       33.5k  +0.5%
0010     fifth 1   ######################################        32.7k
         fifth 2   ######################################        32.7k  +0.1%
         fifth 3   #######################################       33.6k  +2.8%
         fifth 4   #######################################       33.2k  +1.7%
         fifth 5   #######################################       33.3k  +2.0%
0011     fifth 1   #######################################       33.0k
         fifth 2   #######################################       33.5k  +1.5%
         fifth 3   ########################################      34.2k  +3.6%
         fifth 4   #######################################       33.3k  +1.0%
         fifth 5   #######################################       33.2k  +0.7%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  864
          0010     #######                                  881
          0011     #######                                  891
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.8xlarge · hotcold_100m, 2 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 65.1k | 1.0x | 2.9% | +1.1% | 54% CPU<br>43% Client:<br>&nbsp;&nbsp;ClientRead<br>3% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 65.1k | 1.0x | 3.0% | −0.9% | 83% CPU<br>17% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 65.5k | 1.0x | 2.4% | +0.1% | 77% CPU<br>23% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 881/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4866/4998 | 878/0/690/3310/0 | 4000 | −1% | 0% | 2.3MB / 0 |
| 0011 | 4905/4995 | 850/0/690/3310/0 | 4000 | −1% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################       64.8k
         fifth 2   #######################################       64.9k  +0.2%
         fifth 3   ########################################      65.8k  +1.5%
         fifth 4   #######################################       64.7k  -0.1%
         fifth 5   ########################################      65.5k  +1.1%
0010     fifth 1   ########################################      65.2k
         fifth 2   ########################################      65.5k  +0.6%
         fifth 3   #######################################       64.6k  -0.8%
         fifth 4   ########################################      65.4k  +0.4%
         fifth 5   #######################################       64.6k  -0.9%
0011     fifth 1   ########################################      65.6k
         fifth 2   ########################################      65.4k  -0.4%
         fifth 3   ########################################      65.3k  -0.5%
         fifth 4   ########################################      65.4k  -0.4%
         fifth 5   ########################################      65.7k  +0.1%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  881
          0010     #######                                  878
          0011     #######                                  850
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.8xlarge · hotcold_100m, 4 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 124.3k | 1.0x | 2.2% | −1.0% | 53% Client:<br>&nbsp;&nbsp;ClientRead<br>37% CPU<br>10% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 127.2k | 1.0x | 1.6% | +0.7% | 62% CPU<br>38% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 130.1k | 1.0x | 2.9% | −1.9% | 53% CPU<br>47% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 863/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4906/5006 | 872/0/690/3310/0 | 4000 | −3% | 0% | 2.2MB / 0 |
| 0011 | 4858/4985 | 885/0/690/3310/0 | 4000 | −3% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ######################################       124.9k
         fifth 2   ######################################       125.5k  +0.5%
         fifth 3   #####################################        123.6k  -1.1%
         fifth 4   #####################################        123.4k  -1.2%
         fifth 5   #####################################        123.7k  -1.0%
0010     fifth 1   ######################################       126.7k
         fifth 2   #######################################      128.3k  +1.3%
         fifth 3   ######################################       126.7k  +0.0%
         fifth 4   ######################################       126.8k  +0.1%
         fifth 5   #######################################      127.6k  +0.7%
0011     fifth 1   ########################################     131.2k
         fifth 2   #######################################      129.3k  -1.4%
         fifth 3   #######################################      128.7k  -1.9%
         fifth 4   ########################################     132.5k  +1.0%
         fifth 5   #######################################      128.7k  -1.9%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  863
          0010     #######                                  872
          0011     #######                                  885
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.8xlarge · hotcold_100m, 8 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 226.7k | 1.0x | 1.7% | −0.8% | 56% Client:<br>&nbsp;&nbsp;ClientRead<br>30% CPU<br>14% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 244.4k | 1.1x | 1.8% | +0.5% | 53% Client:<br>&nbsp;&nbsp;ClientRead<br>47% CPU |
| 0011 | 250.7k | 1.1x | 2.1% | −0.6% | 61% Client:<br>&nbsp;&nbsp;ClientRead<br>39% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 841/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4881/4987 | 883/0/690/3310/0 | 4000 | −7% | 0% | 2.4MB / 0 |
| 0011 | 4887/5002 | 870/0/690/3310/0 | 4000 | −7% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ####################################         227.7k
         fifth 2   ####################################         226.6k  -0.5%
         fifth 3   ####################################         227.1k  -0.2%
         fifth 4   ####################################         226.4k  -0.6%
         fifth 5   ####################################         225.9k  -0.8%
0010     fifth 1   #######################################      243.3k
         fifth 2   #######################################      244.0k  +0.3%
         fifth 3   #######################################      246.5k  +1.3%
         fifth 4   #######################################      243.5k  +0.1%
         fifth 5   #######################################      244.5k  +0.5%
0011     fifth 1   ########################################     250.8k
         fifth 2   ########################################     251.1k  +0.1%
         fifth 3   ########################################     250.8k  +0.0%
         fifth 4   ########################################     251.5k  +0.3%
         fifth 5   ########################################     249.3k  -0.6%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  841
          0010     #######                                  883
          0011     #######                                  870
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.8xlarge · hotcold_100m, 16 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 379.0k | 1.0x | 1.2% | +0.8% | 50% CPU<br>29% Client:<br>&nbsp;&nbsp;ClientRead<br>20% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 433.4k | 1.1x | 1.2% | +0.1% | 51% CPU<br>48% Client:<br>&nbsp;&nbsp;ClientRead<br>1% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0011 | 447.3k | 1.2x | 1.5% | +0.3% | 54% CPU<br>46% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 849/0/690/3310/0 | 4000 |  |  | 2.2MB / 0 |
| 0010 | 4906/5028 | 865/0/690/3310/0 | 4000 | −14% | 0% | 2.2MB / 0 |
| 0011 | 4913/5033 | 903/0/690/3310/0 | 4000 | −14% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ##################################           376.7k
         fifth 2   ##################################           380.0k  +0.9%
         fifth 3   ##################################           379.2k  +0.7%
         fifth 4   ##################################           379.8k  +0.8%
         fifth 5   ##################################           379.5k  +0.8%
0010     fifth 1   #######################################      432.7k
         fifth 2   #######################################      433.3k  +0.2%
         fifth 3   #######################################      433.5k  +0.2%
         fifth 4   #######################################      434.6k  +0.4%
         fifth 5   #######################################      433.2k  +0.1%
0011     fifth 1   ########################################     445.6k
         fifth 2   ########################################     448.3k  +0.6%
         fifth 3   ########################################     447.5k  +0.4%
         fifth 4   ########################################     448.4k  +0.6%
         fifth 5   ########################################     446.9k  +0.3%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  849
          0010     #######                                  865
          0011     #######                                  903
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.8xlarge · hotcold_100m, 32 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 526.6k | 1.0x | 0.5% | +0.0% | 41% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>40% CPU<br>19% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 664.9k | 1.3x | 0.7% | +0.2% | 61% CPU<br>24% Client:<br>&nbsp;&nbsp;ClientRead<br>15% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0011 | 1.08M | 2.1x | 0.7% | −0.2% | 94% CPU<br>3% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>2% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 846/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4915/5056 | 830/0/690/3310/0 | 4000 | −21% | 0% | 2.3MB / 0 |
| 0011 | 4963/5090 | 940/0/690/3310/0 | 4000 | −33% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ###################                          526.6k
         fifth 2   ###################                          526.7k  +0.0%
         fifth 3   ###################                          526.5k  -0.0%
         fifth 4   ###################                          526.7k  +0.0%
         fifth 5   ###################                          526.6k  +0.0%
0010     fifth 1   #########################                    664.4k
         fifth 2   #########################                    664.9k  +0.1%
         fifth 3   #########################                    665.5k  +0.2%
         fifth 4   #########################                    664.6k  +0.0%
         fifth 5   #########################                    665.7k  +0.2%
0011     fifth 1   ########################################    1083.9k
         fifth 2   ########################################    1083.4k  -0.0%
         fifth 3   ########################################    1084.2k  +0.0%
         fifth 4   ########################################    1081.2k  -0.3%
         fifth 5   ########################################    1081.4k  -0.2%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  846
          0010     #######                                  830
          0011     ########                                 940
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.8xlarge · hotcold_100m, 64 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 551.6k | 1.0x | 0.5% | −0.0% | 52% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>24% CPU<br>18% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 645.7k | 1.2x | 0.4% | +0.2% | 65% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>22% CPU<br>13% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 961.4k | 1.7x | 0.4% | +0.0% | 42% Client:<br>&nbsp;&nbsp;ClientRead<br>39% CPU<br>17% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 851/0/690/3310/0 | 4000 |  |  | 2.3MB / 0 |
| 0010 | 4923/5062 | 866/0/690/3310/0 | 4000 | −20% | 0% | 2.4MB / 0 |
| 0011 | 4980/5169 | 987/0/690/3310/0 | 4000 | −31% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################                      551.7k
         fifth 2   #######################                      551.7k  -0.0%
         fifth 3   #######################                      551.5k  -0.0%
         fifth 4   #######################                      551.7k  +0.0%
         fifth 5   #######################                      551.6k  -0.0%
0010     fifth 1   ###########################                  644.8k
         fifth 2   ###########################                  645.9k  +0.2%
         fifth 3   ###########################                  646.2k  +0.2%
         fifth 4   ###########################                  646.3k  +0.2%
         fifth 5   ###########################                  646.3k  +0.2%
0011     fifth 1   ########################################     961.1k
         fifth 2   ########################################     961.6k  +0.1%
         fifth 3   ########################################     961.9k  +0.1%
         fifth 4   ########################################     962.4k  +0.1%
         fifth 5   ########################################     961.1k  +0.0%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  851
          0010     #######                                  866
          0011     ########                                 987
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.8xlarge · hotcold_100m, 128 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 547.1k | 1.0x | 0.6% | +0.1% | 68% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>16% Client:<br>&nbsp;&nbsp;ClientRead<br>11% CPU |
| 0010 | 622.3k | 1.1x | 0.4% | +0.2% | 84% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>10% CPU<br>6% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 898.8k | 1.6x | 0.4% | +0.2% | 68% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>17% Client:<br>&nbsp;&nbsp;ClientRead<br>12% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 877/0/690/3310/0 | 4000 |  |  | 2.3MB / 0 |
| 0010 | 4944/5050 | 894/0/690/3310/0 | 4000 | −20% | 0% | 2.4MB / 0 |
| 0011 | 4980/5251 | 967/0/690/3310/0 | 4000 | −31% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################                     546.6k
         fifth 2   ########################                     547.7k  +0.2%
         fifth 3   ########################                     547.2k  +0.1%
         fifth 4   ########################                     547.3k  +0.1%
         fifth 5   ########################                     547.3k  +0.1%
0010     fifth 1   ############################                 621.8k
         fifth 2   ############################                 622.4k  +0.1%
         fifth 3   ############################                 622.5k  +0.1%
         fifth 4   ############################                 622.8k  +0.2%
         fifth 5   ############################                 622.8k  +0.2%
0011     fifth 1   ########################################     897.2k
         fifth 2   ########################################     899.2k  +0.2%
         fifth 3   ########################################     899.1k  +0.2%
         fifth 4   ########################################     900.2k  +0.3%
         fifth 5   ########################################     899.0k  +0.2%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  877
          0010     #######                                  894
          0011     ########                                 967
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.8xlarge · hotcold_100m, 256 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 520.9k | 1.0x | 0.9% | +0.2% | 81% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>12% Client:<br>&nbsp;&nbsp;ClientRead<br>6% CPU |
| 0010 | 611.1k | 1.2x | 0.5% | +0.1% | 92% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>5% CPU<br>3% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 738.7k | 1.4x | 0.6% | −0.1% | 89% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>8% Client:<br>&nbsp;&nbsp;ClientRead<br>3% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 864/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4902/5037 | 867/0/690/3310/0 | 4000 | −20% | 0% | 2.4MB / 0 |
| 0011 | 4965/5221 | 970/0/690/3310/0 | 4000 | −26% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ############################                 520.1k
         fifth 2   ############################                 522.0k  +0.4%
         fifth 3   ############################                 521.0k  +0.2%
         fifth 4   ############################                 521.1k  +0.2%
         fifth 5   ############################                 521.3k  +0.2%
0010     fifth 1   #################################            610.7k
         fifth 2   #################################            611.8k  +0.2%
         fifth 3   #################################            611.1k  +0.1%
         fifth 4   #################################            612.4k  +0.3%
         fifth 5   #################################            611.1k  +0.1%
0011     fifth 1   ########################################     739.3k
         fifth 2   ########################################     740.1k  +0.1%
         fifth 3   ########################################     738.9k  -0.1%
         fifth 4   ########################################     737.8k  -0.2%
         fifth 5   ########################################     738.7k  -0.1%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  864
          0010     #######                                  867
          0011     ########                                 970
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.8xlarge · hotcold_100m, 512 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 459.5k | 1.0x | 1.9% | +0.5% | 84% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>11% Client:<br>&nbsp;&nbsp;ClientRead<br>3% CPU |
| 0010 | 550.0k | 1.2x | 1.4% | +1.8% | 95% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>2% Client:<br>&nbsp;&nbsp;ClientRead<br>2% CPU |
| 0011 | 698.6k | 1.5x | 0.6% | +0.3% | 95% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>3% Client:<br>&nbsp;&nbsp;ClientRead<br>1% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 874/0/690/3310/0 | 4000 |  |  | 2.3MB / 0 |
| 0010 | 4927/5040 | 860/0/690/3310/0 | 4000 | −18% | 0% | 2.4MB / 0 |
| 0011 | 4948/5176 | 916/0/690/3310/0 | 4000 | −23% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ##########################                   458.6k
         fifth 2   ##########################                   461.1k  +0.5%
         fifth 3   ##########################                   460.6k  +0.4%
         fifth 4   ##########################                   457.8k  -0.2%
         fifth 5   ##########################                   460.8k  +0.5%
0010     fifth 1   ###############################              545.1k
         fifth 2   ################################             557.1k  +2.2%
         fifth 3   ################################             552.1k  +1.3%
         fifth 4   ###############################              543.2k  -0.4%
         fifth 5   ################################             554.7k  +1.8%
0011     fifth 1   ########################################     697.3k
         fifth 2   ########################################     699.9k  +0.4%
         fifth 3   ########################################     699.3k  +0.3%
         fifth 4   ########################################     699.0k  +0.2%
         fifth 5   ########################################     699.6k  +0.3%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  874
          0010     #######                                  860
          0011     #######                                  916
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.8xlarge · hotcold_1500, 1 client

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 34.6k | 1.0x | 6.3% | +8.2% | 79% CPU<br>21% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 33.4k | 1.0x | 3.2% | −0.1% | 96% CPU<br>4% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 33.6k | 1.0x | 2.3% | +0.4% | 95% CPU<br>5% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 134/0/820/3930/0 | 3999 |  |  | 2.4MB / 0 |
| 0010 | 4886/5000 | 132/0/820/3930/0 | 3999 | +0% | 0% | 2.4MB / 0 |
| 0011 | 4885/4998 | 140/0/820/3930/0 | 4000 | +0% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #####################################         34.0k
         fifth 2   #####################################         34.0k  -0.1%
         fifth 3   #####################################         34.2k  +0.7%
         fifth 4   #####################################         34.2k  +0.7%
         fifth 5   ########################################      36.8k  +8.2%
0010     fifth 1   ####################################          33.2k
         fifth 2   #####################################         34.2k  +2.9%
         fifth 3   ####################################          33.3k  +0.1%
         fifth 4   ####################################          33.2k  -0.2%
         fifth 5   ####################################          33.2k  -0.1%
0011     fifth 1   ####################################          33.5k
         fifth 2   #####################################         33.7k  +0.7%
         fifth 3   ####################################          33.5k  +0.1%
         fifth 4   #####################################         33.7k  +0.8%
         fifth 5   #####################################         33.6k  +0.4%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        134
          0010     #                                        132
          0011     #                                        140
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream #######                                  820
          0010     #######                                  820
          0011     #######                                  820
1-5min    upstream ###############################          3930
          0010     ###############################          3930
          0011     ###############################          3930
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.8xlarge · hotcold_1500, 2 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 66.0k | 1.0x | 0.9% | −0.0% | 54% CPU<br>46% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 66.2k | 1.0x | 1.2% | +0.0% | 75% CPU<br>25% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 66.4k | 1.0x | 0.9% | +0.6% | 70% CPU<br>30% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 120/0/820/3929/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4903/5023 | 128/1/821/3926/0 | 4000 | +0% | 0% | 2.4MB / 0 |
| 0011 | 4910/5026 | 148/1/821/3926/0 | 4000 | +0% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################      65.9k
         fifth 2   ########################################      65.9k  -0.0%
         fifth 3   ########################################      66.1k  +0.3%
         fifth 4   ########################################      66.0k  +0.2%
         fifth 5   ########################################      65.9k  -0.0%
0010     fifth 1   ########################################      66.2k
         fifth 2   ########################################      66.3k  +0.2%
         fifth 3   ########################################      66.1k  -0.1%
         fifth 4   ########################################      66.4k  +0.4%
         fifth 5   ########################################      66.2k  +0.0%
0011     fifth 1   ########################################      66.1k
         fifth 2   ########################################      66.3k  +0.4%
         fifth 3   ########################################      66.5k  +0.6%
         fifth 4   ########################################      66.5k  +0.6%
         fifth 5   ########################################      66.5k  +0.6%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        120
          0010     #                                        128
          0011     #                                        148
1-10s     upstream                                          0
          0010                                              1
          0011                                              1
10s-1min  upstream #######                                  820
          0010     #######                                  821
          0011     #######                                  821
1-5min    upstream ###############################          3929
          0010     ###############################          3926
          0011     ###############################          3926
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.8xlarge · hotcold_1500, 4 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 128.4k | 1.0x | 1.7% | +0.5% | 64% Client:<br>&nbsp;&nbsp;ClientRead<br>33% CPU<br>3% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 130.5k | 1.0x | 2.1% | +0.4% | 59% CPU<br>41% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 131.0k | 1.0x | 2.4% | +2.0% | 52% CPU<br>48% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 162/1/822/3927/0 | 4000 |  |  | 2.2MB / 0 |
| 0010 | 4966/5131 | 144/2/824/3918/0 | 4000 | −1% | 0% | 2.3MB / 0 |
| 0011 | 4963/5089 | 134/2/825/3918/0 | 4000 | −1% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################      128.2k
         fifth 2   #######################################      127.8k  -0.4%
         fifth 3   #######################################      128.8k  +0.4%
         fifth 4   #######################################      128.3k  +0.1%
         fifth 5   #######################################      128.9k  +0.5%
0010     fifth 1   #######################################      130.2k
         fifth 2   ########################################     130.5k  +0.3%
         fifth 3   #######################################      130.3k  +0.1%
         fifth 4   ########################################     130.8k  +0.5%
         fifth 5   ########################################     130.7k  +0.4%
0011     fifth 1   #######################################      129.5k
         fifth 2   ########################################     131.3k  +1.3%
         fifth 3   ########################################     130.8k  +1.0%
         fifth 4   ########################################     131.2k  +1.3%
         fifth 5   ########################################     132.1k  +2.0%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        162
          0010     #                                        144
          0011     #                                        134
1-10s     upstream                                          1
          0010                                              2
          0011                                              2
10s-1min  upstream #######                                  822
          0010     #######                                  824
          0011     #######                                  825
1-5min    upstream ###############################          3927
          0010     ###############################          3918
          0011     ###############################          3918
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.8xlarge · hotcold_1500, 8 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 240.8k | 1.0x | 1.8% | −0.4% | 70% Client:<br>&nbsp;&nbsp;ClientRead<br>23% CPU<br>6% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 251.7k | 1.0x | 2.0% | −0.2% | 55% Client:<br>&nbsp;&nbsp;ClientRead<br>45% CPU |
| 0011 | 253.6k | 1.1x | 2.1% | −0.6% | 65% Client:<br>&nbsp;&nbsp;ClientRead<br>35% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 125/1/821/3927/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5046/5233 | 155/4/833/3903/0 | 4000 | −2% | 0% | 2.4MB / 0 |
| 0011 | 5054/5247 | 118/4/834/3902/0 | 4000 | −2% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ######################################       241.9k
         fifth 2   ######################################       240.0k  -0.8%
         fifth 3   ######################################       240.0k  -0.8%
         fifth 4   ######################################       241.5k  -0.2%
         fifth 5   ######################################       241.0k  -0.4%
0010     fifth 1   #######################################      251.6k
         fifth 2   #######################################      250.6k  -0.4%
         fifth 3   ########################################     253.2k  +0.6%
         fifth 4   ########################################     252.1k  +0.2%
         fifth 5   #######################################      251.1k  -0.2%
0011     fifth 1   ########################################     255.0k
         fifth 2   ########################################     252.7k  -0.9%
         fifth 3   ########################################     253.7k  -0.5%
         fifth 4   ########################################     253.1k  -0.8%
         fifth 5   ########################################     253.6k  -0.6%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        125
          0010     #                                        155
          0011     #                                        118
1-10s     upstream                                          1
          0010                                              4
          0011                                              4
10s-1min  upstream #######                                  821
          0010     #######                                  833
          0011     #######                                  834
1-5min    upstream ###############################          3927
          0010     ###############################          3903
          0011     ###############################          3902
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.8xlarge · hotcold_1500, 16 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 417.6k | 1.0x | 1.4% | −0.5% | 54% CPU<br>34% Client:<br>&nbsp;&nbsp;ClientRead<br>12% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 448.9k | 1.1x | 1.4% | +0.5% | 51% CPU<br>49% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 452.3k | 1.1x | 1.5% | −0.6% | 57% CPU<br>43% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 144/2/827/3920/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5171/5395 | 153/8/852/3871/0 | 4000 | −5% | 0% | 1.4MB / 0 |
| 0011 | 5189/5416 | 169/10/855/3865/0 | 4000 | −5% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #####################################        419.2k
         fifth 2   #####################################        417.4k  -0.4%
         fifth 3   #####################################        419.2k  -0.0%
         fifth 4   #####################################        414.9k  -1.0%
         fifth 5   #####################################        417.0k  -0.5%
0010     fifth 1   #######################################      448.1k
         fifth 2   ########################################     449.5k  +0.3%
         fifth 3   ########################################     449.8k  +0.4%
         fifth 4   #######################################      447.0k  -0.2%
         fifth 5   ########################################     450.2k  +0.5%
0011     fifth 1   ########################################     453.6k
         fifth 2   ########################################     452.9k  -0.2%
         fifth 3   ########################################     450.4k  -0.7%
         fifth 4   ########################################     453.9k  +0.1%
         fifth 5   ########################################     450.7k  -0.6%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        144
          0010     #                                        153
          0011     #                                        169
1-10s     upstream                                          2
          0010                                              8
          0011                                              10
10s-1min  upstream #######                                  827
          0010     #######                                  852
          0011     #######                                  855
1-5min    upstream ###############################          3920
          0010     ###############################          3871
          0011     ###############################          3865
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.8xlarge · hotcold_1500, 32 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 815.3k | 1.0x | 0.7% | −0.1% | 62% CPU<br>29% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>9% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 1.03M | 1.3x | 0.5% | +0.3% | 90% CPU<br>7% Client:<br>&nbsp;&nbsp;ClientRead<br>3% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0011 | 1.14M | 1.4x | 0.3% | −0.0% | 99% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 103/6/845/3896/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5376/5499 | 167/30/927/3748/0 | 4000 | −13% | 0% | 2.4MB / 0 |
| 0011 | 5436/5501 | 223/28/923/3749/0 | 4000 | −14% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #############################                815.8k
         fifth 2   #############################                816.7k  +0.1%
         fifth 3   #############################                816.5k  +0.1%
         fifth 4   ############################                 813.3k  -0.3%
         fifth 5   #############################                814.6k  -0.1%
0010     fifth 1   ####################################        1032.8k
         fifth 2   ####################################        1034.1k  +0.1%
         fifth 3   ####################################        1034.8k  +0.2%
         fifth 4   ####################################        1035.1k  +0.2%
         fifth 5   ####################################        1035.8k  +0.3%
0011     fifth 1   ########################################    1141.7k
         fifth 2   ########################################    1142.1k  +0.0%
         fifth 3   ########################################    1141.2k  -0.0%
         fifth 4   ########################################    1141.0k  -0.1%
         fifth 5   ########################################    1141.5k  -0.0%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        103
          0010     #                                        167
          0011     ##                                       223
1-10s     upstream                                          6
          0010                                              30
          0011                                              28
10s-1min  upstream #######                                  845
          0010     #######                                  927
          0011     #######                                  923
1-5min    upstream ###############################          3896
          0010     ##############################           3748
          0011     ##############################           3749
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.8xlarge · hotcold_1500, 64 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 786.4k | 1.0x | 0.5% | +0.1% | 40% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>32% Client:<br>&nbsp;&nbsp;ClientRead<br>27% CPU |
| 0010 | 956.7k | 1.2x | 0.6% | +0.4% | 49% Client:<br>&nbsp;&nbsp;ClientRead<br>42% CPU<br>9% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0011 | 1.03M | 1.3x | 0.4% | +0.4% | 62% Client:<br>&nbsp;&nbsp;ClientRead<br>38% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 115/10/859/3878/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5398/5503 | 188/80/1043/3570/0 | 4000 | −12% | 0% | 2.4MB / 0 |
| 0011 | 5454/5502 | 220/91/1068/3525/0 | 4000 | −13% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ###############################              786.1k
         fifth 2   ###############################              787.1k  +0.1%
         fifth 3   ###############################              786.1k  -0.0%
         fifth 4   ###############################              786.5k  +0.0%
         fifth 5   ###############################              787.0k  +0.1%
0010     fifth 1   #####################################        954.7k
         fifth 2   #####################################        958.6k  +0.4%
         fifth 3   #####################################        956.0k  +0.1%
         fifth 4   #####################################        957.2k  +0.3%
         fifth 5   #####################################        958.5k  +0.4%
0011     fifth 1   ########################################    1023.6k
         fifth 2   ########################################    1027.1k  +0.3%
         fifth 3   ########################################    1025.6k  +0.2%
         fifth 4   ########################################    1026.9k  +0.3%
         fifth 5   ########################################    1027.5k  +0.4%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        115
          0010     ##                                       188
          0011     ##                                       220
1-10s     upstream                                          10
          0010     #                                        80
          0011     #                                        91
10s-1min  upstream #######                                  859
          0010     ########                                 1043
          0011     #########                                1068
1-5min    upstream ###############################          3878
          0010     #############################            3570
          0011     ############################             3525
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.8xlarge · hotcold_1500, 128 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 768.7k | 1.0x | 0.5% | −0.2% | 53% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>35% Client:<br>&nbsp;&nbsp;ClientRead<br>12% CPU |
| 0010 | 777.6k | 1.0x | 0.5% | +0.1% | 45% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>40% Client:<br>&nbsp;&nbsp;ClientRead<br>14% CPU |
| 0011 | 965.5k | 1.3x | 0.3% | −0.0% | 78% Client:<br>&nbsp;&nbsp;ClientRead<br>18% CPU<br>2% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 104/16/884/3843/0 | 4000 |  |  | 2.3MB / 0 |
| 0010 | 5420/5503 | 175/79/1048/3577/0 | 4000 | −10% | 0% | 2.4MB / 0 |
| 0011 | 5453/5501 | 292/168/1107/3400/0 | 4000 | −12% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ################################             769.3k
         fifth 2   ################################             768.7k  -0.1%
         fifth 3   ################################             769.2k  -0.0%
         fifth 4   ################################             768.9k  -0.0%
         fifth 5   ################################             768.1k  -0.2%
0010     fifth 1   ################################             776.6k
         fifth 2   ################################             777.2k  +0.1%
         fifth 3   ################################             777.1k  +0.1%
         fifth 4   ################################             777.2k  +0.1%
         fifth 5   ################################             777.3k  +0.1%
0011     fifth 1   ########################################     966.7k
         fifth 2   ########################################     965.7k  -0.1%
         fifth 3   ########################################     965.4k  -0.1%
         fifth 4   ########################################     965.5k  -0.1%
         fifth 5   ########################################     966.6k  -0.0%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        104
          0010     #                                        175
          0011     ##                                       292
1-10s     upstream                                          16
          0010     #                                        79
          0011     #                                        168
10s-1min  upstream #######                                  884
          0010     ########                                 1048
          0011     #########                                1107
1-5min    upstream ###############################          3843
          0010     #############################            3577
          0011     ###########################              3400
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.8xlarge · hotcold_1500, 256 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 676.2k | 1.0x | 0.5% | −0.1% | 55% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>37% Client:<br>&nbsp;&nbsp;ClientRead<br>7% CPU |
| 0010 | 754.6k | 1.1x | 0.5% | −0.3% | 83% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>13% Client:<br>&nbsp;&nbsp;ClientRead<br>4% CPU |
| 0011 | 915.9k | 1.4x | 0.3% | +0.1% | 86% Client:<br>&nbsp;&nbsp;ClientRead<br>10% CPU<br>2% LWLock:<br>&nbsp;&nbsp;pg_stat_statements_qtext |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 140/38/955/3742/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5501/5502 | 176/110/1089/3497/0 | 4000 | −14% | 0% | 2.4MB / 0 |
| 0011 | 5479/5502 | 328/140/1108/3449/0 | 4000 | −10% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #############################                676.0k
         fifth 2   ##############################               677.7k  +0.3%
         fifth 3   ##############################               677.6k  +0.2%
         fifth 4   #############################                675.7k  -0.0%
         fifth 5   #############################                675.5k  -0.1%
0010     fifth 1   #################################            755.9k
         fifth 2   #################################            755.3k  -0.1%
         fifth 3   #################################            755.3k  -0.1%
         fifth 4   #################################            754.6k  -0.2%
         fifth 5   #################################            753.7k  -0.3%
0011     fifth 1   ########################################     915.9k
         fifth 2   ########################################     918.0k  +0.2%
         fifth 3   ########################################     916.0k  +0.0%
         fifth 4   ########################################     915.9k  -0.0%
         fifth 5   ########################################     916.6k  +0.1%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        140
          0010     #                                        176
          0011     ###                                      328
1-10s     upstream                                          38
          0010     #                                        110
          0011     #                                        140
10s-1min  upstream ########                                 955
          0010     #########                                1089
          0011     #########                                1108
1-5min    upstream ##############################           3742
          0010     ############################             3497
          0011     ############################             3449
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.8xlarge · hotcold_1500, 512 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 639.9k | 1.0x | 0.6% | +0.3% | 66% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>29% Client:<br>&nbsp;&nbsp;ClientRead<br>4% CPU |
| 0010 | 723.0k | 1.1x | 0.5% | −0.0% | 95% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>4% Client:<br>&nbsp;&nbsp;ClientRead<br>1% CPU |
| 0011 | 824.5k | 1.3x | 0.3% | −0.1% | 74% Client:<br>&nbsp;&nbsp;ClientRead<br>18% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>5% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 165/60/1020/3638/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5499/5501 | 166/59/1003/3649/0 | 4000 | −12% | 0% | 2.4MB / 0 |
| 0011 | 5490/5502 | 312/149/1106/3438/0 | 4000 | −8% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ###############################              639.6k
         fifth 2   ###############################              639.7k  +0.0%
         fifth 3   ###############################              639.8k  +0.0%
         fifth 4   ###############################              640.7k  +0.2%
         fifth 5   ###############################              641.4k  +0.3%
0010     fifth 1   ###################################          723.6k
         fifth 2   ###################################          723.6k  -0.0%
         fifth 3   ###################################          723.5k  -0.0%
         fifth 4   ###################################          723.8k  +0.0%
         fifth 5   ###################################          723.4k  -0.0%
0011     fifth 1   ########################################     825.4k
         fifth 2   ########################################     825.3k  -0.0%
         fifth 3   ########################################     825.5k  +0.0%
         fifth 4   ########################################     825.0k  -0.0%
         fifth 5   ########################################     824.9k  -0.1%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        165
          0010     #                                        166
          0011     ##                                       312
1-10s     upstream                                          60
          0010                                              59
          0011     #                                        149
10s-1min  upstream ########                                 1020
          0010     ########                                 1003
          0011     #########                                1106
1-5min    upstream #############################            3638
          0010     #############################            3649
          0011     ############################             3438
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.8xlarge · select_only, 1 client

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 34.2k | 1.0x | 2.5% | +0.9% | 73% CPU<br>17% Client:<br>&nbsp;&nbsp;ClientRead<br>9% IO:DataFileRead |
| 0010 | 34.6k | 1.0x | 4.7% | +1.6% | 78% CPU<br>13% Client:<br>&nbsp;&nbsp;ClientRead<br>10% IO:DataFileRead |
| 0011 | 34.3k | 1.0x | 0.7% | +0.2% | 84% CPU<br>9% IO:DataFileRead<br>7% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################       34.1k
         fifth 2   #######################################       34.6k  +1.5%
         fifth 3   #######################################       34.0k  -0.3%
         fifth 4   #######################################       34.1k  -0.1%
         fifth 5   #######################################       34.4k  +0.9%
0010     fifth 1   #######################################       34.0k
         fifth 2   ########################################      35.2k  +3.5%
         fifth 3   #######################################       34.6k  +1.9%
         fifth 4   #######################################       34.7k  +2.1%
         fifth 5   #######################################       34.5k  +1.6%
0011     fifth 1   #######################################       34.2k
         fifth 2   #######################################       34.3k  +0.2%
         fifth 3   #######################################       34.2k  -0.2%
         fifth 4   #######################################       34.4k  +0.3%
         fifth 5   #######################################       34.3k  +0.2%
```

#### c7i.8xlarge · select_only, 2 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 67.3k | 1.0x | 3.4% | −2.2% | 52% Client:<br>&nbsp;&nbsp;ClientRead<br>41% CPU<br>7% IO:DataFileRead |
| 0010 | 68.2k | 1.0x | 3.4% | −1.8% | 56% CPU<br>37% Client:<br>&nbsp;&nbsp;ClientRead<br>7% IO:DataFileRead |
| 0011 | 68.0k | 1.0x | 4.0% | +1.7% | 67% CPU<br>26% Client:<br>&nbsp;&nbsp;ClientRead<br>7% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################      68.4k
         fifth 2   #######################################       67.0k  -2.1%
         fifth 3   #######################################       68.0k  -0.6%
         fifth 4   #######################################       66.7k  -2.5%
         fifth 5   #######################################       66.9k  -2.2%
0010     fifth 1   ########################################      68.9k
         fifth 2   #######################################       68.1k  -1.1%
         fifth 3   ########################################      68.4k  -0.6%
         fifth 4   #######################################       68.1k  -1.1%
         fifth 5   #######################################       67.7k  -1.8%
0011     fifth 1   #######################################       67.3k
         fifth 2   ########################################      69.1k  +2.7%
         fifth 3   #######################################       67.8k  +0.7%
         fifth 4   #######################################       67.2k  -0.2%
         fifth 5   ########################################      68.5k  +1.7%
```

#### c7i.8xlarge · select_only, 4 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 134.2k | 1.0x | 3.4% | +0.3% | 67% Client:<br>&nbsp;&nbsp;ClientRead<br>32% CPU |
| 0010 | 133.2k | 1.0x | 2.6% | −1.4% | 61% Client:<br>&nbsp;&nbsp;ClientRead<br>37% CPU<br>2% IO:DataFileRead |
| 0011 | 133.6k | 1.0x | 2.0% | +1.5% | 50% Client:<br>&nbsp;&nbsp;ClientRead<br>49% CPU<br>1% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################      133.0k
         fifth 2   ########################################     135.7k  +2.0%
         fifth 3   ########################################     135.6k  +1.9%
         fifth 4   #######################################      133.2k  +0.1%
         fifth 5   #######################################      133.4k  +0.3%
0010     fifth 1   ########################################     134.8k
         fifth 2   #######################################      133.9k  -0.7%
         fifth 3   #######################################      132.4k  -1.8%
         fifth 4   #######################################      132.2k  -1.9%
         fifth 5   #######################################      132.8k  -1.4%
0011     fifth 1   #######################################      133.4k
         fifth 2   #######################################      133.4k  -0.1%
         fifth 3   #######################################      132.9k  -0.4%
         fifth 4   #######################################      132.9k  -0.4%
         fifth 5   ########################################     135.4k  +1.5%
```

#### c7i.8xlarge · select_only, 8 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 259.6k | 1.0x | 1.9% | −0.5% | 66% Client:<br>&nbsp;&nbsp;ClientRead<br>32% CPU<br>2% IO:DataFileRead |
| 0010 | 260.9k | 1.0x | 2.5% | −0.4% | 70% Client:<br>&nbsp;&nbsp;ClientRead<br>30% CPU |
| 0011 | 259.7k | 1.0x | 1.8% | +1.2% | 68% Client:<br>&nbsp;&nbsp;ClientRead<br>30% CPU<br>2% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################     260.7k
         fifth 2   ########################################     259.6k  -0.4%
         fifth 3   ########################################     259.9k  -0.3%
         fifth 4   #######################################      259.2k  -0.6%
         fifth 5   #######################################      259.3k  -0.5%
0010     fifth 1   ########################################     261.6k
         fifth 2   ########################################     260.8k  -0.3%
         fifth 3   #######################################      259.2k  -0.9%
         fifth 4   ########################################     262.8k  +0.4%
         fifth 5   ########################################     260.5k  -0.4%
0011     fifth 1   #######################################      257.4k
         fifth 2   ########################################     260.6k  +1.2%
         fifth 3   ########################################     259.5k  +0.8%
         fifth 4   ########################################     260.1k  +1.0%
         fifth 5   ########################################     260.6k  +1.2%
```

#### c7i.8xlarge · select_only, 16 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 482.6k | 1.0x | 1.4% | −0.5% | 57% CPU<br>40% Client:<br>&nbsp;&nbsp;ClientRead<br>3% IO:DataFileRead |
| 0010 | 474.9k | 1.0x | 1.3% | +0.0% | 64% CPU<br>32% Client:<br>&nbsp;&nbsp;ClientRead<br>4% IO:DataFileRead |
| 0011 | 477.2k | 1.0x | 1.4% | +0.3% | 62% CPU<br>34% Client:<br>&nbsp;&nbsp;ClientRead<br>3% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################     484.9k
         fifth 2   ########################################     483.5k  -0.3%
         fifth 3   ########################################     481.0k  -0.8%
         fifth 4   ########################################     482.0k  -0.6%
         fifth 5   ########################################     482.4k  -0.5%
0010     fifth 1   #######################################      473.7k
         fifth 2   #######################################      474.5k  +0.2%
         fifth 3   #######################################      476.7k  +0.6%
         fifth 4   #######################################      476.3k  +0.6%
         fifth 5   #######################################      473.9k  +0.0%
0011     fifth 1   #######################################      476.4k
         fifth 2   #######################################      478.4k  +0.4%
         fifth 3   #######################################      477.6k  +0.3%
         fifth 4   #######################################      476.9k  +0.1%
         fifth 5   #######################################      477.8k  +0.3%
```

#### c7i.8xlarge · select_only, 32 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 1.25M | 1.0x | 0.4% | +0.1% | 95% CPU<br>3% IO:DataFileRead<br>1% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 1.26M | 1.0x | 0.4% | +0.0% | 95% CPU<br>4% IO:DataFileRead |
| 0011 | 1.27M | 1.0x | 0.3% | −0.1% | 96% CPU<br>4% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################     1247.5k
         fifth 2   #######################################     1248.2k  +0.1%
         fifth 3   #######################################     1248.3k  +0.1%
         fifth 4   #######################################     1247.8k  +0.0%
         fifth 5   #######################################     1248.3k  +0.1%
0010     fifth 1   ########################################    1263.4k
         fifth 2   ########################################    1264.2k  +0.1%
         fifth 3   ########################################    1264.1k  +0.1%
         fifth 4   ########################################    1264.7k  +0.1%
         fifth 5   ########################################    1263.6k  +0.0%
0011     fifth 1   ########################################    1270.2k
         fifth 2   ########################################    1269.4k  -0.1%
         fifth 3   ########################################    1269.0k  -0.1%
         fifth 4   ########################################    1270.2k  +0.0%
         fifth 5   ########################################    1269.4k  -0.1%
```

#### c7i.8xlarge · select_only, 64 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 1.11M | 1.0x | 3.0% | −2.3% | 49% Client:<br>&nbsp;&nbsp;ClientRead<br>36% CPU<br>11% Timeout:<br>&nbsp;&nbsp;SpinDelay |
| 0010 | 853.5k | 0.8x | 1.7% | −0.9% | 57% Client:<br>&nbsp;&nbsp;ClientRead<br>33% CPU<br>7% LWLock:<br>&nbsp;&nbsp;BufferMapping |
| 0011 | 852.5k | 0.8x | 1.4% | −0.8% | 59% Client:<br>&nbsp;&nbsp;ClientRead<br>34% CPU<br>4% LWLock:<br>&nbsp;&nbsp;BufferMapping |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################    1127.2k
         fifth 2   ########################################    1120.6k  -0.6%
         fifth 3   ########################################    1118.0k  -0.8%
         fifth 4   #######################################     1099.4k  -2.5%
         fifth 5   #######################################     1101.6k  -2.3%
0010     fifth 1   ##############################               858.2k
         fifth 2   ##############################               850.2k  -0.9%
         fifth 3   ##############################               852.3k  -0.7%
         fifth 4   ##############################               851.6k  -0.8%
         fifth 5   ##############################               850.1k  -0.9%
0011     fifth 1   ##############################               858.8k
         fifth 2   ##############################               849.2k  -1.1%
         fifth 3   ##############################               848.6k  -1.2%
         fifth 4   ##############################               850.4k  -1.0%
         fifth 5   ##############################               851.7k  -0.8%
```

#### c7i.8xlarge · select_only, 128 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 894.4k | 1.0x | 6.9% | **−9.5%** | 60% Client:<br>&nbsp;&nbsp;ClientRead<br>20% Timeout:<br>&nbsp;&nbsp;SpinDelay<br>15% CPU |
| 0010 | 1.07M | 1.2x | 4.3% | +6.6% | 75% Client:<br>&nbsp;&nbsp;ClientRead<br>20% CPU<br>4% LWLock:<br>&nbsp;&nbsp;BufferMapping |
| 0011 | 1.06M | 1.2x | 4.1% | +4.8% | 76% Client:<br>&nbsp;&nbsp;ClientRead<br>19% CPU<br>4% LWLock:<br>&nbsp;&nbsp;BufferMapping |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ###################################          966.4k
         fifth 2   ################################             879.2k  -9.0%
         fifth 3   ################################             877.0k  -9.3%
         fifth 4   ################################             874.9k  -9.5%
         fifth 5   ################################             874.5k  -9.5%
0010     fifth 1   ####################################        1011.6k
         fifth 2   ######################################      1043.5k  +3.2%
         fifth 3   ########################################    1109.4k  +9.7%
         fifth 4   ########################################    1104.0k  +9.1%
         fifth 5   #######################################     1078.8k  +6.6%
0011     fifth 1   ######################################      1054.2k
         fifth 2   #####################################       1014.1k  -3.8%
         fifth 3   #######################################     1079.6k  +2.4%
         fifth 4   #####################################       1037.5k  -1.6%
         fifth 5   ########################################    1105.3k  +4.8%
```

#### c7i.8xlarge · select_only, 256 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 1.04M | 1.0x | 1.0% | +0.8% | 85% Client:<br>&nbsp;&nbsp;ClientRead<br>8% CPU<br>4% Timeout:<br>&nbsp;&nbsp;SpinDelay |
| 0010 | 1.03M | 1.0x | 0.8% | +0.9% | 90% Client:<br>&nbsp;&nbsp;ClientRead<br>8% CPU |
| 0011 | 1.03M | 1.0x | 0.9% | +0.8% | 91% Client:<br>&nbsp;&nbsp;ClientRead<br>8% CPU |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################    1032.9k
         fifth 2   ########################################    1040.8k  +0.8%
         fifth 3   ########################################    1043.4k  +1.0%
         fifth 4   ########################################    1041.2k  +0.8%
         fifth 5   ########################################    1041.1k  +0.8%
0010     fifth 1   #######################################     1029.0k
         fifth 2   ########################################    1035.4k  +0.6%
         fifth 3   ########################################    1037.5k  +0.8%
         fifth 4   ########################################    1037.2k  +0.8%
         fifth 5   ########################################    1038.5k  +0.9%
0011     fifth 1   #######################################     1028.0k
         fifth 2   ########################################    1036.7k  +0.8%
         fifth 3   ########################################    1035.8k  +0.8%
         fifth 4   ########################################    1036.8k  +0.9%
         fifth 5   ########################################    1036.4k  +0.8%
```

#### c7i.8xlarge · select_only, 512 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 887.7k | 1.0x | 1.4% | +1.8% | 88% Client:<br>&nbsp;&nbsp;ClientRead<br>6% CPU<br>5% LWLock:<br>&nbsp;&nbsp;BufferMapping |
| 0010 | 884.0k | 1.0x | 1.4% | +2.0% | 92% Client:<br>&nbsp;&nbsp;ClientRead<br>6% CPU<br>2% LWLock:<br>&nbsp;&nbsp;BufferMapping |
| 0011 | 879.5k | 1.0x | 1.4% | +1.9% | 89% Client:<br>&nbsp;&nbsp;ClientRead<br>6% CPU<br>5% LWLock:<br>&nbsp;&nbsp;BufferMapping |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################      876.1k
         fifth 2   ########################################     892.4k  +1.9%
         fifth 3   ########################################     892.7k  +1.9%
         fifth 4   ########################################     893.4k  +2.0%
         fifth 5   ########################################     892.1k  +1.8%
0010     fifth 1   #######################################      872.0k
         fifth 2   ########################################     889.5k  +2.0%
         fifth 3   ########################################     887.3k  +1.8%
         fifth 4   ########################################     888.2k  +1.9%
         fifth 5   ########################################     889.3k  +2.0%
0011     fifth 1   #######################################      867.3k
         fifth 2   ########################################     884.1k  +1.9%
         fifth 3   ########################################     884.5k  +2.0%
         fifth 4   ########################################     884.4k  +2.0%
         fifth 5   ########################################     883.9k  +1.9%
```

### c7i.24xlarge, 96 vCPUs

#### c7i.24xlarge · hotcold_100m, 1 client

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 33.8k | 1.0x | 2.3% | +0.7% | 77% Client:<br>&nbsp;&nbsp;ClientRead<br>22% CPU<br>1% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 33.1k | 1.0x | 0.8% | +0.1% | 87% Client:<br>&nbsp;&nbsp;ClientRead<br>13% CPU |
| 0011 | 33.7k | 1.0x | 0.6% | −0.0% | 82% Client:<br>&nbsp;&nbsp;ClientRead<br>18% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 885/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4890/5001 | 898/0/690/3310/0 | 4000 | +0% | 0% | 2.4MB / 0 |
| 0011 | 4868/4994 | 844/0/690/3310/0 | 4000 | +0% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################       33.5k
         fifth 2   ########################################      34.3k  +2.6%
         fifth 3   #######################################       33.5k  +0.2%
         fifth 4   #######################################       33.7k  +0.7%
         fifth 5   #######################################       33.7k  +0.7%
0010     fifth 1   ######################################        33.0k
         fifth 2   #######################################       33.1k  +0.3%
         fifth 3   #######################################       33.3k  +0.8%
         fifth 4   #######################################       33.2k  +0.7%
         fifth 5   ######################################        33.0k  +0.1%
0011     fifth 1   #######################################       33.7k
         fifth 2   #######################################       33.7k  +0.1%
         fifth 3   #######################################       33.8k  +0.3%
         fifth 4   #######################################       33.7k  +0.2%
         fifth 5   #######################################       33.7k  -0.0%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  885
          0010     #######                                  898
          0011     #######                                  844
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.24xlarge · hotcold_100m, 2 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 64.5k | 1.0x | 0.7% | −0.5% | 51% CPU<br>46% Client:<br>&nbsp;&nbsp;ClientRead<br>4% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 65.9k | 1.0x | 2.6% | +0.7% | 57% Client:<br>&nbsp;&nbsp;ClientRead<br>43% CPU |
| 0011 | 66.2k | 1.0x | 1.7% | +0.6% | 69% Client:<br>&nbsp;&nbsp;ClientRead<br>31% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 885/0/690/3310/0 | 4000 |  |  | 2.3MB / 0 |
| 0010 | 4896/4997 | 855/0/690/3310/0 | 4000 | −1% | 0% | 2.4MB / 0 |
| 0011 | 4883/4995 | 888/0/690/3310/0 | 4000 | −1% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################       64.7k
         fifth 2   ######################################        64.6k  -0.2%
         fifth 3   ######################################        64.6k  -0.2%
         fifth 4   ######################################        64.5k  -0.3%
         fifth 5   ######################################        64.4k  -0.5%
0010     fifth 1   #######################################       65.4k
         fifth 2   ########################################      67.1k  +2.7%
         fifth 3   #######################################       65.6k  +0.3%
         fifth 4   #######################################       65.8k  +0.6%
         fifth 5   #######################################       65.8k  +0.7%
0011     fifth 1   #######################################       65.8k
         fifth 2   ########################################      66.5k  +1.1%
         fifth 3   #######################################       66.0k  +0.3%
         fifth 4   ########################################      66.3k  +0.8%
         fifth 5   #######################################       66.2k  +0.6%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  885
          0010     #######                                  855
          0011     #######                                  888
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.24xlarge · hotcold_100m, 4 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 126.6k | 1.0x | 2.6% | −0.4% | 62% CPU<br>32% Client:<br>&nbsp;&nbsp;ClientRead<br>6% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 129.6k | 1.0x | 0.5% | −0.1% | 60% CPU<br>40% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 132.0k | 1.0x | 1.7% | +0.2% | 65% CPU<br>35% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 872/0/690/3310/0 | 4000 |  |  | 2.3MB / 0 |
| 0010 | 4875/5000 | 861/0/690/3310/0 | 4000 | −3% | 0% | 2.4MB / 0 |
| 0011 | 4889/5007 | 876/0/690/3310/0 | 4000 | −3% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ######################################       126.0k
         fifth 2   ######################################       127.2k  +1.0%
         fifth 3   ######################################       125.5k  -0.4%
         fifth 4   #######################################      128.7k  +2.2%
         fifth 5   ######################################       125.5k  -0.4%
0010     fifth 1   #######################################      129.6k
         fifth 2   #######################################      129.9k  +0.2%
         fifth 3   #######################################      129.8k  +0.2%
         fifth 4   #######################################      129.5k  -0.1%
         fifth 5   #######################################      129.4k  -0.1%
0011     fifth 1   ########################################     131.5k
         fifth 2   ########################################     132.1k  +0.5%
         fifth 3   ########################################     132.9k  +1.1%
         fifth 4   ########################################     131.5k  +0.0%
         fifth 5   ########################################     131.7k  +0.2%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  872
          0010     #######                                  861
          0011     #######                                  876
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.24xlarge · hotcold_100m, 8 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 236.1k | 1.0x | 1.4% | −0.1% | 66% CPU<br>17% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>17% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 256.6k | 1.1x | 0.9% | +0.6% | 84% CPU<br>16% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 264.1k | 1.1x | 1.8% | +2.1% | 83% CPU<br>17% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 881/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4884/5022 | 875/0/690/3310/0 | 4000 | −6% | 0% | 2.4MB / 0 |
| 0011 | 4872/5009 | 884/0/690/3310/0 | 4000 | −7% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ###################################          235.6k
         fifth 2   ###################################          237.0k  +0.6%
         fifth 3   ###################################          236.9k  +0.5%
         fifth 4   ###################################          235.6k  -0.0%
         fifth 5   ###################################          235.4k  -0.1%
0010     fifth 1   ######################################       255.4k
         fifth 2   ######################################       257.4k  +0.8%
         fifth 3   ######################################       256.6k  +0.5%
         fifth 4   ######################################       256.7k  +0.5%
         fifth 5   ######################################       256.8k  +0.6%
0011     fifth 1   #######################################      262.1k
         fifth 2   #######################################      264.0k  +0.7%
         fifth 3   #######################################      263.7k  +0.6%
         fifth 4   #######################################      263.0k  +0.3%
         fifth 5   ########################################     267.6k  +2.1%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  881
          0010     #######                                  875
          0011     #######                                  884
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.24xlarge · hotcold_100m, 16 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 404.7k | 1.0x | 2.2% | +0.3% | 40% Client:<br>&nbsp;&nbsp;ClientRead<br>35% CPU<br>25% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 495.7k | 1.2x | 1.0% | −0.2% | 67% Client:<br>&nbsp;&nbsp;ClientRead<br>30% CPU<br>4% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0011 | 518.0k | 1.3x | 1.1% | +0.1% | 71% Client:<br>&nbsp;&nbsp;ClientRead<br>29% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 841/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4899/5029 | 869/0/690/3310/0 | 4000 | −13% | 0% | 2.3MB / 0 |
| 0011 | 4902/5030 | 890/0/690/3310/0 | 4000 | −13% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ###############################              403.3k
         fifth 2   ###############################              404.7k  +0.3%
         fifth 3   ###############################              408.1k  +1.2%
         fifth 4   ###############################              403.1k  -0.1%
         fifth 5   ###############################              404.4k  +0.3%
0010     fifth 1   ######################################       495.7k
         fifth 2   ######################################       495.0k  -0.1%
         fifth 3   ######################################       496.8k  +0.2%
         fifth 4   ######################################       496.6k  +0.2%
         fifth 5   ######################################       494.8k  -0.2%
0011     fifth 1   ########################################     517.5k
         fifth 2   ########################################     517.2k  -0.0%
         fifth 3   ########################################     519.1k  +0.3%
         fifth 4   ########################################     518.4k  +0.2%
         fifth 5   ########################################     518.0k  +0.1%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  841
          0010     #######                                  869
          0011     #######                                  890
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.24xlarge · hotcold_100m, 32 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 579.7k | 1.0x | 2.2% | −0.5% | 45% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>30% CPU<br>25% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 843.3k | 1.5x | 1.0% | −0.3% | 60% CPU<br>32% Client:<br>&nbsp;&nbsp;ClientRead<br>8% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0011 | 936.6k | 1.6x | 1.2% | +0.2% | 67% CPU<br>32% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 844/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4930/5062 | 884/0/690/3310/0 | 4000 | −25% | 0% | 2.4MB / 0 |
| 0011 | 4949/5088 | 925/0/690/3310/0 | 4000 | −26% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #########################                    580.8k
         fifth 2   #########################                    579.3k  -0.3%
         fifth 3   #########################                    579.1k  -0.3%
         fifth 4   #########################                    582.2k  +0.2%
         fifth 5   #########################                    577.7k  -0.5%
0010     fifth 1   ####################################         842.1k
         fifth 2   ####################################         844.9k  +0.3%
         fifth 3   ####################################         846.3k  +0.5%
         fifth 4   ####################################         844.8k  +0.3%
         fifth 5   ####################################         839.5k  -0.3%
0011     fifth 1   ########################################     935.2k
         fifth 2   ########################################     941.6k  +0.7%
         fifth 3   ########################################     935.4k  +0.0%
         fifth 4   ########################################     935.0k  -0.0%
         fifth 5   ########################################     937.0k  +0.2%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  844
          0010     #######                                  884
          0011     #######                                  925
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.24xlarge · hotcold_100m, 64 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 583.5k | 1.0x | 2.6% | −0.1% | 71% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>17% CPU<br>12% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 937.5k | 1.6x | 1.9% | +0.2% | 57% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>26% CPU<br>17% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 1.54M | 2.6x | 0.3% | +0.3% | 56% CPU<br>40% Client:<br>&nbsp;&nbsp;ClientRead<br>4% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 844/0/690/3310/0 | 4000 |  |  | 2.0MB / 0 |
| 0010 | 4940/5090 | 856/0/690/3310/0 | 4000 | −29% | 0% | 2.4MB / 0 |
| 0011 | 5000/5176 | 1010/0/690/3310/0 | 4000 | −43% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ###############                              584.4k
         fifth 2   ###############                              584.7k  +0.1%
         fifth 3   ###############                              584.0k  -0.1%
         fifth 4   ###############                              582.3k  -0.4%
         fifth 5   ###############                              584.1k  -0.1%
0010     fifth 1   ########################                     936.0k
         fifth 2   ########################                     940.3k  +0.5%
         fifth 3   ########################                     937.7k  +0.2%
         fifth 4   ########################                     938.9k  +0.3%
         fifth 5   ########################                     938.2k  +0.2%
0011     fifth 1   ########################################    1535.9k
         fifth 2   ########################################    1535.8k  -0.0%
         fifth 3   ########################################    1538.6k  +0.2%
         fifth 4   ########################################    1538.7k  +0.2%
         fifth 5   ########################################    1539.9k  +0.3%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  844
          0010     #######                                  856
          0011     ########                                 1010
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.24xlarge · hotcold_100m, 128 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 565.9k | 1.0x | 0.8% | +0.1% | 84% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>10% CPU<br>6% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 831.5k | 1.5x | 1.3% | +0.9% | 83% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>10% CPU<br>7% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 1.37M | 2.4x | 0.4% | −0.2% | 61% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>21% CPU<br>18% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 841/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4917/5065 | 860/0/690/3310/0 | 4000 | −26% | 0% | 2.2MB / 0 |
| 0011 | 5008/5158 | 999/0/690/3310/0 | 4000 | −40% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #################                            565.0k
         fifth 2   #################                            566.4k  +0.3%
         fifth 3   #################                            566.0k  +0.2%
         fifth 4   #################                            568.4k  +0.6%
         fifth 5   #################                            565.7k  +0.1%
0010     fifth 1   ########################                     826.0k
         fifth 2   ########################                     833.5k  +0.9%
         fifth 3   ########################                     832.2k  +0.7%
         fifth 4   ########################                     835.7k  +1.2%
         fifth 5   ########################                     833.4k  +0.9%
0011     fifth 1   ########################################    1367.8k
         fifth 2   ########################################    1366.0k  -0.1%
         fifth 3   ########################################    1367.8k  -0.0%
         fifth 4   ########################################    1365.7k  -0.2%
         fifth 5   ########################################    1364.9k  -0.2%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  841
          0010     #######                                  860
          0011     ########                                 999
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.24xlarge · hotcold_100m, 256 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 491.0k | 1.0x | 2.1% | +1.4% | 90% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>6% CPU<br>4% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 806.1k | 1.6x | 1.3% | +1.0% | 91% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>5% CPU<br>4% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 1.35M | 2.8x | 0.5% | −0.6% | 82% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>10% CPU<br>8% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 868/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4927/5077 | 862/0/690/3310/0 | 4000 | −25% | 0% | 2.4MB / 0 |
| 0011 | 4990/5159 | 1000/0/690/3310/0 | 4000 | −40% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ##############                               490.2k
         fifth 2   ##############                               490.4k  +0.0%
         fifth 3   ##############                               489.9k  -0.1%
         fifth 4   ##############                               490.0k  -0.0%
         fifth 5   ###############                              497.1k  +1.4%
0010     fifth 1   ########################                     801.8k
         fifth 2   ########################                     807.9k  +0.8%
         fifth 3   ########################                     807.9k  +0.8%
         fifth 4   ########################                     807.3k  +0.7%
         fifth 5   ########################                     810.2k  +1.0%
0011     fifth 1   ########################################    1355.2k
         fifth 2   ########################################    1355.7k  +0.0%
         fifth 3   ########################################    1353.2k  -0.1%
         fifth 4   ########################################    1349.2k  -0.4%
         fifth 5   ########################################    1346.9k  -0.6%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  868
          0010     #######                                  862
          0011     ########                                 1000
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.24xlarge · hotcold_100m, 512 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 438.2k | 1.0x | 4.6% | −0.2% | 95% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>3% Client:<br>&nbsp;&nbsp;ClientRead<br>2% CPU |
| 0010 | 785.1k | 1.8x | 1.5% | +1.6% | 94% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>3% CPU<br>2% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 1.31M | 3.0x | 0.4% | −0.5% | 90% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>5% CPU<br>5% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 859/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4949/5079 | 864/0/690/3310/0 | 4000 | −25% | 0% | 2.4MB / 0 |
| 0011 | 4991/5164 | 994/0/690/3310/0 | 4000 | −39% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #############                                438.5k
         fifth 2   #############                                438.2k  -0.1%
         fifth 3   #############                                438.0k  -0.1%
         fifth 4   #############                                440.4k  +0.4%
         fifth 5   #############                                437.6k  -0.2%
0010     fifth 1   ########################                     778.9k
         fifth 2   ########################                     784.1k  +0.7%
         fifth 3   ########################                     787.6k  +1.1%
         fifth 4   ########################                     788.4k  +1.2%
         fifth 5   ########################                     791.2k  +1.6%
0011     fifth 1   ########################################    1312.9k
         fifth 2   ########################################    1313.2k  +0.0%
         fifth 3   ########################################    1311.2k  -0.1%
         fifth 4   ########################################    1309.0k  -0.3%
         fifth 5   ########################################    1306.9k  -0.5%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  859
          0010     #######                                  864
          0011     ########                                 994
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.24xlarge · hotcold_1500, 1 client

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 34.0k | 1.0x | 0.7% | +0.1% | 84% Client:<br>&nbsp;&nbsp;ClientRead<br>16% CPU |
| 0010 | 33.7k | 1.0x | 0.6% | −0.8% | 90% Client:<br>&nbsp;&nbsp;ClientRead<br>10% CPU |
| 0011 | 34.0k | 1.0x | 0.6% | −0.2% | 87% Client:<br>&nbsp;&nbsp;ClientRead<br>13% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 140/0/819/3931/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4882/5000 | 118/0/820/3930/0 | 3998 | +0% | 0% | 2.4MB / 0 |
| 0011 | 4897/4997 | 150/0/820/3930/0 | 3998 | +1% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################      33.9k
         fifth 2   ########################################      33.9k  -0.0%
         fifth 3   ########################################      34.1k  +0.4%
         fifth 4   ########################################      33.9k  -0.1%
         fifth 5   ########################################      34.0k  +0.1%
0010     fifth 1   ########################################      33.9k
         fifth 2   ########################################      33.8k  -0.3%
         fifth 3   ########################################      33.7k  -0.5%
         fifth 4   ########################################      33.8k  -0.3%
         fifth 5   #######################################       33.6k  -0.8%
0011     fifth 1   ########################################      34.0k
         fifth 2   ########################################      33.9k  -0.3%
         fifth 3   ########################################      33.9k  -0.3%
         fifth 4   ########################################      34.0k  +0.0%
         fifth 5   ########################################      34.0k  -0.2%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        140
          0010     #                                        118
          0011     #                                        150
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream #######                                  819
          0010     #######                                  820
          0011     #######                                  820
1-5min    upstream ###############################          3931
          0010     ###############################          3930
          0011     ###############################          3930
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.24xlarge · hotcold_1500, 2 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 66.7k | 1.0x | 0.9% | +0.5% | 54% CPU<br>43% Client:<br>&nbsp;&nbsp;ClientRead<br>3% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 66.4k | 1.0x | 0.5% | −0.2% | 70% Client:<br>&nbsp;&nbsp;ClientRead<br>30% CPU |
| 0011 | 67.5k | 1.0x | 0.4% | +0.2% | 62% Client:<br>&nbsp;&nbsp;ClientRead<br>38% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 117/1/820/3929/0 | 3996 |  |  | 2.4MB / 0 |
| 0010 | 4930/5018 | 132/1/821/3926/0 | 4000 | +0% | 0% | 2.4MB / 0 |
| 0011 | 4893/5006 | 133/1/820/3926/0 | 4000 | +0% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################       66.6k
         fifth 2   #######################################       66.5k  -0.1%
         fifth 3   #######################################       66.6k  +0.0%
         fifth 4   #######################################       66.7k  +0.2%
         fifth 5   ########################################      67.0k  +0.5%
0010     fifth 1   #######################################       66.4k
         fifth 2   #######################################       66.3k  -0.1%
         fifth 3   #######################################       66.5k  +0.2%
         fifth 4   #######################################       66.4k  -0.0%
         fifth 5   #######################################       66.3k  -0.2%
0011     fifth 1   ########################################      67.5k
         fifth 2   ########################################      67.6k  +0.0%
         fifth 3   ########################################      67.5k  -0.1%
         fifth 4   ########################################      67.4k  -0.2%
         fifth 5   ########################################      67.7k  +0.2%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        117
          0010     #                                        132
          0011     #                                        133
1-10s     upstream                                          1
          0010                                              1
          0011                                              1
10s-1min  upstream #######                                  820
          0010     #######                                  821
          0011     #######                                  820
1-5min    upstream ###############################          3929
          0010     ###############################          3926
          0011     ###############################          3926
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.24xlarge · hotcold_1500, 4 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 130.6k | 1.0x | 0.6% | −0.0% | 66% CPU<br>33% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 132.0k | 1.0x | 1.5% | −1.1% | 63% CPU<br>37% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 134.0k | 1.0x | 0.3% | +0.2% | 63% CPU<br>37% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 115/1/821/3928/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4930/5057 | 153/2/824/3919/0 | 4000 | −1% | 0% | 2.4MB / 0 |
| 0011 | 4951/5099 | 117/2/823/3919/0 | 4000 | −1% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################      130.6k
         fifth 2   #######################################      130.5k  -0.1%
         fifth 3   #######################################      130.5k  -0.1%
         fifth 4   #######################################      130.7k  +0.1%
         fifth 5   #######################################      130.6k  -0.0%
0010     fifth 1   ########################################     133.3k
         fifth 2   #######################################      132.0k  -1.0%
         fifth 3   #######################################      131.4k  -1.4%
         fifth 4   #######################################      131.8k  -1.1%
         fifth 5   #######################################      131.8k  -1.1%
0011     fifth 1   ########################################     133.8k
         fifth 2   ########################################     133.9k  +0.1%
         fifth 3   ########################################     134.1k  +0.2%
         fifth 4   ########################################     134.0k  +0.2%
         fifth 5   ########################################     134.0k  +0.2%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        115
          0010     #                                        153
          0011     #                                        117
1-10s     upstream                                          1
          0010                                              2
          0011                                              2
10s-1min  upstream #######                                  821
          0010     #######                                  824
          0011     #######                                  823
1-5min    upstream ###############################          3928
          0010     ###############################          3919
          0011     ###############################          3919
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.24xlarge · hotcold_1500, 8 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 252.8k | 1.0x | 1.2% | +1.3% | 84% CPU<br>14% Client:<br>&nbsp;&nbsp;ClientRead<br>3% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 263.3k | 1.0x | 1.1% | −0.2% | 83% CPU<br>17% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 265.9k | 1.1x | 0.8% | −0.5% | 85% CPU<br>15% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 123/1/822/3927/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5030/5219 | 142/4/833/3903/0 | 4000 | −2% | 0% | 2.3MB / 0 |
| 0011 | 5044/5267 | 148/4/833/3903/0 | 4000 | −2% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ######################################       251.9k
         fifth 2   ######################################       252.5k  +0.2%
         fifth 3   ######################################       252.1k  +0.1%
         fifth 4   ######################################       252.2k  +0.1%
         fifth 5   ######################################       255.3k  +1.3%
0010     fifth 1   ########################################     264.3k
         fifth 2   #######################################      263.2k  -0.4%
         fifth 3   #######################################      262.7k  -0.6%
         fifth 4   #######################################      262.7k  -0.6%
         fifth 5   ########################################     263.7k  -0.2%
0011     fifth 1   ########################################     267.1k
         fifth 2   ########################################     266.0k  -0.4%
         fifth 3   ########################################     265.8k  -0.5%
         fifth 4   ########################################     265.1k  -0.7%
         fifth 5   ########################################     265.6k  -0.5%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        123
          0010     #                                        142
          0011     #                                        148
1-10s     upstream                                          1
          0010                                              4
          0011                                              4
10s-1min  upstream #######                                  822
          0010     #######                                  833
          0011     #######                                  833
1-5min    upstream ###############################          3927
          0010     ###############################          3903
          0011     ###############################          3903
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.24xlarge · hotcold_1500, 16 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 468.6k | 1.0x | 1.7% | +0.5% | 45% Client:<br>&nbsp;&nbsp;ClientRead<br>38% CPU<br>17% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 515.3k | 1.1x | 0.8% | +0.1% | 76% Client:<br>&nbsp;&nbsp;ClientRead<br>23% CPU |
| 0011 | 523.8k | 1.1x | 0.5% | +0.2% | 77% Client:<br>&nbsp;&nbsp;ClientRead<br>23% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 130/1/824/3923/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5183/5403 | 127/10/857/3864/0 | 4000 | −5% | 0% | 2.4MB / 0 |
| 0011 | 5196/5407 | 151/10/859/3862/0 | 4000 | −5% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ####################################         469.2k
         fifth 2   ###################################          465.6k  -0.8%
         fifth 3   ####################################         467.1k  -0.4%
         fifth 4   ####################################         470.0k  +0.2%
         fifth 5   ####################################         471.6k  +0.5%
0010     fifth 1   #######################################      514.7k
         fifth 2   #######################################      516.4k  +0.3%
         fifth 3   #######################################      516.0k  +0.2%
         fifth 4   #######################################      514.6k  -0.0%
         fifth 5   #######################################      515.5k  +0.1%
0011     fifth 1   ########################################     523.2k
         fifth 2   ########################################     523.9k  +0.1%
         fifth 3   ########################################     523.0k  -0.0%
         fifth 4   ########################################     524.7k  +0.3%
         fifth 5   ########################################     524.1k  +0.2%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        130
          0010     #                                        127
          0011     #                                        151
1-10s     upstream                                          1
          0010                                              10
          0011                                              10
10s-1min  upstream #######                                  824
          0010     #######                                  857
          0011     #######                                  859
1-5min    upstream ###############################          3923
          0010     ###############################          3864
          0011     ###############################          3862
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.24xlarge · hotcold_1500, 32 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 768.1k | 1.0x | 1.3% | −0.1% | 36% Client:<br>&nbsp;&nbsp;ClientRead<br>35% CPU<br>29% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 928.9k | 1.2x | 1.0% | −0.2% | 67% CPU<br>32% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 956.2k | 1.2x | 1.2% | −0.2% | 69% CPU<br>31% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 110/5/838/3905/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5320/5500 | 177/25/912/3775/0 | 4000 | −10% | 0% | 2.4MB / 0 |
| 0011 | 5326/5495 | 202/27/921/3763/0 | 4000 | −10% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ################################             770.1k
         fifth 2   ################################             769.2k  -0.1%
         fifth 3   ################################             766.9k  -0.4%
         fifth 4   ################################             766.7k  -0.4%
         fifth 5   ################################             769.0k  -0.1%
0010     fifth 1   #######################################      929.7k
         fifth 2   #######################################      928.2k  -0.2%
         fifth 3   #######################################      932.0k  +0.3%
         fifth 4   #######################################      928.7k  -0.1%
         fifth 5   #######################################      927.5k  -0.2%
0011     fifth 1   ########################################     955.0k
         fifth 2   ########################################     961.3k  +0.7%
         fifth 3   ########################################     961.6k  +0.7%
         fifth 4   ########################################     950.6k  -0.5%
         fifth 5   ########################################     953.0k  -0.2%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        110
          0010     #                                        177
          0011     ##                                       202
1-10s     upstream                                          5
          0010                                              25
          0011                                              27
10s-1min  upstream #######                                  838
          0010     #######                                  912
          0011     #######                                  921
1-5min    upstream ###############################          3905
          0010     ##############################           3775
          0011     ##############################           3763
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.24xlarge · hotcold_1500, 64 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 978.1k | 1.0x | 0.6% | +0.2% | 45% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>36% CPU<br>20% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 1.54M | 1.6x | 0.5% | −0.4% | 55% CPU<br>41% Client:<br>&nbsp;&nbsp;ClientRead<br>4% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0011 | 1.61M | 1.6x | 0.7% | −0.3% | 57% CPU<br>43% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 124/10/860/3876/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5436/5502 | 178/38/944/3706/0 | 4000 | −19% | 0% | 2.4MB / 0 |
| 0011 | 5447/5502 | 253/41/958/3687/0 | 4000 | −19% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################                     977.5k
         fifth 2   ########################                     977.7k  +0.0%
         fifth 3   ########################                     979.4k  +0.2%
         fifth 4   ########################                     978.6k  +0.1%
         fifth 5   ########################                     979.4k  +0.2%
0010     fifth 1   ######################################      1542.9k
         fifth 2   ######################################      1545.8k  +0.2%
         fifth 3   ######################################      1545.0k  +0.1%
         fifth 4   ######################################      1541.1k  -0.1%
         fifth 5   ######################################      1537.5k  -0.4%
0011     fifth 1   ########################################    1611.6k
         fifth 2   ########################################    1608.2k  -0.2%
         fifth 3   ########################################    1607.6k  -0.2%
         fifth 4   ########################################    1608.4k  -0.2%
         fifth 5   ########################################    1606.6k  -0.3%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        124
          0010     #                                        178
          0011     ##                                       253
1-10s     upstream                                          10
          0010                                              38
          0011                                              41
10s-1min  upstream #######                                  860
          0010     ########                                 944
          0011     ########                                 958
1-5min    upstream ###############################          3876
          0010     ##############################           3706
          0011     #############################            3687
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.24xlarge · hotcold_1500, 128 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 853.9k | 1.0x | 0.5% | +0.2% | 64% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>21% CPU<br>15% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 1.38M | 1.6x | 0.5% | +0.0% | 51% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>25% Client:<br>&nbsp;&nbsp;ClientRead<br>24% CPU |
| 0011 | 1.49M | 1.7x | 0.5% | −0.7% | 59% Client:<br>&nbsp;&nbsp;ClientRead<br>41% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 119/16/885/3840/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5468/5502 | 196/29/924/3736/0 | 4000 | −19% | 0% | 2.3MB / 0 |
| 0011 | 5459/5502 | 258/39/952/3698/0 | 4000 | −15% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################                      853.1k
         fifth 2   #######################                      854.1k  +0.1%
         fifth 3   #######################                      854.9k  +0.2%
         fifth 4   #######################                      855.1k  +0.2%
         fifth 5   #######################                      854.8k  +0.2%
0010     fifth 1   #####################################       1382.5k
         fifth 2   #####################################       1384.5k  +0.1%
         fifth 3   #####################################       1383.5k  +0.1%
         fifth 4   #####################################       1385.3k  +0.2%
         fifth 5   #####################################       1382.6k  +0.0%
0011     fifth 1   ########################################    1491.7k
         fifth 2   ########################################    1486.8k  -0.3%
         fifth 3   ########################################    1482.0k  -0.6%
         fifth 4   ########################################    1483.8k  -0.5%
         fifth 5   ########################################    1481.3k  -0.7%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        119
          0010     ##                                       196
          0011     ##                                       258
1-10s     upstream                                          16
          0010                                              29
          0011                                              39
10s-1min  upstream #######                                  885
          0010     #######                                  924
          0011     ########                                 952
1-5min    upstream ###############################          3840
          0010     ##############################           3736
          0011     ##############################           3698
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.24xlarge · hotcold_1500, 256 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 773.8k | 1.0x | 1.5% | +0.9% | 82% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>9% CPU<br>8% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 1.36M | 1.8x | 0.6% | +0.1% | 80% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>10% Client:<br>&nbsp;&nbsp;ClientRead<br>10% CPU |
| 0011 | 1.60M | 2.1x | 0.6% | +0.1% | 74% Client:<br>&nbsp;&nbsp;ClientRead<br>24% CPU<br>2% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 150/24/911/3796/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5501/5502 | 157/30/921/3747/0 | 4000 | −18% | 0% | 2.4MB / 0 |
| 0011 | 5498/5502 | 281/45/965/3671/0 | 4000 | −14% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ###################                          770.2k
         fifth 2   ###################                          774.7k  +0.6%
         fifth 3   ###################                          773.0k  +0.4%
         fifth 4   ###################                          778.0k  +1.0%
         fifth 5   ###################                          776.8k  +0.9%
0010     fifth 1   ##################################          1349.6k
         fifth 2   ##################################          1365.2k  +1.1%
         fifth 3   ##################################          1358.3k  +0.6%
         fifth 4   ##################################          1354.3k  +0.3%
         fifth 5   ##################################          1351.6k  +0.1%
0011     fifth 1   ########################################    1600.3k
         fifth 2   ########################################    1607.1k  +0.4%
         fifth 3   ########################################    1595.5k  -0.3%
         fifth 4   ########################################    1601.8k  +0.1%
         fifth 5   ########################################    1602.2k  +0.1%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        150
          0010     #                                        157
          0011     ##                                       281
1-10s     upstream                                          24
          0010                                              30
          0011                                              45
10s-1min  upstream #######                                  911
          0010     #######                                  921
          0011     ########                                 965
1-5min    upstream ##############################           3796
          0010     ##############################           3747
          0011     #############################            3671
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.24xlarge · hotcold_1500, 512 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 725.4k | 1.0x | 2.1% | −0.5% | 87% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>7% Client:<br>&nbsp;&nbsp;ClientRead<br>5% CPU |
| 0010 | 1.33M | 1.8x | 0.5% | −0.1% | 90% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>5% Client:<br>&nbsp;&nbsp;ClientRead<br>5% CPU |
| 0011 | 1.76M | 2.4x | 0.5% | −0.5% | 75% Client:<br>&nbsp;&nbsp;ClientRead<br>16% CPU<br>8% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 172/47/979/3691/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5501/5502 | 170/25/907/3768/0 | 4000 | −14% | 0% | 2.4MB / 0 |
| 0011 | 5501/5503 | 328/126/1083/3441/0 | 4000 | −16% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ################                             726.8k
         fifth 2   ################                             730.0k  +0.5%
         fifth 3   ################                             725.2k  -0.2%
         fifth 4   ################                             726.2k  -0.1%
         fifth 5   ################                             723.0k  -0.5%
0010     fifth 1   ##############################              1332.8k
         fifth 2   ##############################              1331.3k  -0.1%
         fifth 3   ##############################              1328.5k  -0.3%
         fifth 4   ##############################              1330.0k  -0.2%
         fifth 5   ##############################              1331.5k  -0.1%
0011     fifth 1   ########################################    1771.5k
         fifth 2   ########################################    1762.1k  -0.5%
         fifth 3   ########################################    1756.7k  -0.8%
         fifth 4   ########################################    1757.2k  -0.8%
         fifth 5   ########################################    1762.5k  -0.5%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        172
          0010     #                                        170
          0011     ###                                      328
1-10s     upstream                                          47
          0010                                              25
          0011     #                                        126
10s-1min  upstream ########                                 979
          0010     #######                                  907
          0011     #########                                1083
1-5min    upstream ##############################           3691
          0010     ##############################           3768
          0011     ############################             3441
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.24xlarge · select_only, 1 client

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 35.5k | 1.0x | 2.9% | −2.5% | 88% CPU<br>6% Client:<br>&nbsp;&nbsp;ClientRead<br>6% IO:DataFileRead |
| 0010 | 35.6k | 1.0x | 0.6% | −0.9% | 81% CPU<br>12% IO:DataFileRead<br>7% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 35.6k | 1.0x | 0.7% | −0.8% | 83% CPU<br>14% Client:<br>&nbsp;&nbsp;ClientRead<br>3% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################      36.1k
         fifth 2   #######################################       35.4k  -1.8%
         fifth 3   #######################################       35.4k  -1.9%
         fifth 4   #######################################       35.2k  -2.5%
         fifth 5   #######################################       35.2k  -2.5%
0010     fifth 1   ########################################      35.8k
         fifth 2   ########################################      35.8k  -0.0%
         fifth 3   #######################################       35.5k  -0.8%
         fifth 4   #######################################       35.5k  -0.8%
         fifth 5   #######################################       35.5k  -0.9%
0011     fifth 1   ########################################      35.8k
         fifth 2   ########################################      35.7k  -0.3%
         fifth 3   ########################################      35.6k  -0.5%
         fifth 4   #######################################       35.4k  -1.1%
         fifth 5   #######################################       35.5k  -0.8%
```

#### c7i.24xlarge · select_only, 2 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 69.1k | 1.0x | 0.6% | +0.9% | 62% CPU<br>31% Client:<br>&nbsp;&nbsp;ClientRead<br>7% IO:DataFileRead |
| 0010 | 69.2k | 1.0x | 0.6% | +0.0% | 72% CPU<br>23% Client:<br>&nbsp;&nbsp;ClientRead<br>5% IO:DataFileRead |
| 0011 | 69.0k | 1.0x | 0.4% | +0.3% | 81% CPU<br>16% Client:<br>&nbsp;&nbsp;ClientRead<br>4% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################      68.9k
         fifth 2   ########################################      68.7k  -0.2%
         fifth 3   ########################################      69.2k  +0.5%
         fifth 4   ########################################      69.4k  +0.9%
         fifth 5   ########################################      69.4k  +0.9%
0010     fifth 1   ########################################      69.0k
         fifth 2   ########################################      69.4k  +0.5%
         fifth 3   ########################################      69.4k  +0.6%
         fifth 4   ########################################      69.5k  +0.7%
         fifth 5   ########################################      69.0k  +0.0%
0011     fifth 1   ########################################      69.0k
         fifth 2   ########################################      69.0k  +0.1%
         fifth 3   ########################################      69.0k  +0.0%
         fifth 4   ########################################      69.0k  +0.1%
         fifth 5   ########################################      69.2k  +0.3%
```

#### c7i.24xlarge · select_only, 4 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 136.6k | 1.0x | 0.4% | +0.1% | 63% Client:<br>&nbsp;&nbsp;ClientRead<br>34% CPU<br>3% IO:DataFileRead |
| 0010 | 137.1k | 1.0x | 0.3% | +0.5% | 63% Client:<br>&nbsp;&nbsp;ClientRead<br>36% CPU<br>1% IO:DataFileRead |
| 0011 | 137.3k | 1.0x | 0.3% | +0.3% | 50% CPU<br>46% Client:<br>&nbsp;&nbsp;ClientRead<br>4% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################     136.7k
         fifth 2   ########################################     136.4k  -0.2%
         fifth 3   ########################################     136.5k  -0.1%
         fifth 4   ########################################     136.9k  +0.2%
         fifth 5   ########################################     136.8k  +0.1%
0010     fifth 1   ########################################     136.8k
         fifth 2   ########################################     137.0k  +0.1%
         fifth 3   ########################################     137.1k  +0.3%
         fifth 4   ########################################     137.2k  +0.3%
         fifth 5   ########################################     137.4k  +0.5%
0011     fifth 1   ########################################     137.1k
         fifth 2   ########################################     137.3k  +0.1%
         fifth 3   ########################################     137.1k  -0.0%
         fifth 4   ########################################     137.7k  +0.4%
         fifth 5   ########################################     137.6k  +0.3%
```

#### c7i.24xlarge · select_only, 8 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 271.5k | 1.0x | 0.3% | +0.3% | 79% Client:<br>&nbsp;&nbsp;ClientRead<br>21% CPU |
| 0010 | 272.4k | 1.0x | 0.4% | +0.2% | 85% Client:<br>&nbsp;&nbsp;ClientRead<br>15% CPU |
| 0011 | 273.1k | 1.0x | 0.6% | −0.4% | 82% Client:<br>&nbsp;&nbsp;ClientRead<br>17% CPU<br>1% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################     270.7k
         fifth 2   ########################################     271.8k  +0.4%
         fifth 3   ########################################     271.9k  +0.5%
         fifth 4   ########################################     271.8k  +0.4%
         fifth 5   ########################################     271.5k  +0.3%
0010     fifth 1   ########################################     272.4k
         fifth 2   ########################################     272.1k  -0.1%
         fifth 3   ########################################     272.7k  +0.1%
         fifth 4   ########################################     272.5k  +0.0%
         fifth 5   ########################################     272.8k  +0.2%
0011     fifth 1   ########################################     273.9k
         fifth 2   ########################################     273.4k  -0.2%
         fifth 3   ########################################     273.3k  -0.2%
         fifth 4   ########################################     272.6k  -0.5%
         fifth 5   ########################################     272.8k  -0.4%
```

#### c7i.24xlarge · select_only, 16 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 538.3k | 1.0x | 1.0% | −0.3% | 65% Client:<br>&nbsp;&nbsp;ClientRead<br>34% CPU |
| 0010 | 536.4k | 1.0x | 0.9% | +0.2% | 54% Client:<br>&nbsp;&nbsp;ClientRead<br>44% CPU<br>1% IO:DataFileRead |
| 0011 | 535.9k | 1.0x | 0.7% | −0.4% | 52% Client:<br>&nbsp;&nbsp;ClientRead<br>46% CPU<br>2% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################     540.1k
         fifth 2   ########################################     537.1k  -0.6%
         fifth 3   ########################################     539.0k  -0.2%
         fifth 4   ########################################     537.7k  -0.4%
         fifth 5   ########################################     538.4k  -0.3%
0010     fifth 1   ########################################     536.2k
         fifth 2   ########################################     535.8k  -0.1%
         fifth 3   ########################################     535.8k  -0.1%
         fifth 4   ########################################     537.2k  +0.2%
         fifth 5   ########################################     537.3k  +0.2%
0011     fifth 1   ########################################     537.5k
         fifth 2   ########################################     535.0k  -0.5%
         fifth 3   ########################################     535.8k  -0.3%
         fifth 4   ########################################     536.4k  -0.2%
         fifth 5   ########################################     535.5k  -0.4%
```

#### c7i.24xlarge · select_only, 32 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 990.5k | 1.0x | 1.0% | −0.8% | 62% CPU<br>34% Client:<br>&nbsp;&nbsp;ClientRead<br>4% IO:DataFileRead |
| 0010 | 991.9k | 1.0x | 1.1% | +0.5% | 64% CPU<br>32% Client:<br>&nbsp;&nbsp;ClientRead<br>4% IO:DataFileRead |
| 0011 | 993.3k | 1.0x | 0.9% | −0.5% | 62% CPU<br>33% Client:<br>&nbsp;&nbsp;ClientRead<br>5% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########################################     992.8k
         fifth 2   ########################################     990.7k  -0.2%
         fifth 3   ########################################     989.8k  -0.3%
         fifth 4   ########################################     995.4k  +0.3%
         fifth 5   ########################################     985.3k  -0.8%
0010     fifth 1   ########################################     992.8k
         fifth 2   ########################################     988.8k  -0.4%
         fifth 3   ########################################     994.5k  +0.2%
         fifth 4   ########################################     987.3k  -0.6%
         fifth 5   ########################################     997.5k  +0.5%
0011     fifth 1   ########################################     994.0k
         fifth 2   ########################################     994.2k  +0.0%
         fifth 3   ########################################     995.6k  +0.2%
         fifth 4   ########################################     995.2k  +0.1%
         fifth 5   ########################################     988.6k  -0.5%
```

#### c7i.24xlarge · select_only, 64 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 1.58M | 1.0x | 0.6% | −0.8% | 55% CPU<br>39% Client:<br>&nbsp;&nbsp;ClientRead<br>3% Timeout:<br>&nbsp;&nbsp;SpinDelay |
| 0010 | 1.71M | 1.1x | 0.7% | −0.3% | 54% CPU<br>43% Client:<br>&nbsp;&nbsp;ClientRead<br>3% IO:DataFileRead |
| 0011 | 1.71M | 1.1x | 0.7% | +0.2% | 53% CPU<br>44% Client:<br>&nbsp;&nbsp;ClientRead<br>3% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #####################################       1582.3k
         fifth 2   #####################################       1581.9k  -0.0%
         fifth 3   #####################################       1577.8k  -0.3%
         fifth 4   #####################################       1575.2k  -0.4%
         fifth 5   #####################################       1569.9k  -0.8%
0010     fifth 1   ########################################    1719.2k
         fifth 2   ########################################    1714.9k  -0.3%
         fifth 3   ########################################    1711.7k  -0.4%
         fifth 4   ########################################    1712.6k  -0.4%
         fifth 5   ########################################    1714.7k  -0.3%
0011     fifth 1   ########################################    1715.5k
         fifth 2   ########################################    1712.9k  -0.2%
         fifth 3   ########################################    1708.4k  -0.4%
         fifth 4   ########################################    1714.8k  -0.0%
         fifth 5   ########################################    1718.5k  +0.2%
```

#### c7i.24xlarge · select_only, 128 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 1.31M | 1.0x | 0.8% | −0.2% | 36% Client:<br>&nbsp;&nbsp;ClientRead<br>33% CPU<br>28% Timeout:<br>&nbsp;&nbsp;SpinDelay |
| 0010 | 1.59M | 1.2x | 0.4% | +0.1% | 57% Client:<br>&nbsp;&nbsp;ClientRead<br>36% CPU<br>4% LWLock:<br>&nbsp;&nbsp;BufferMapping |
| 0011 | 1.59M | 1.2x | 0.4% | +0.0% | 57% Client:<br>&nbsp;&nbsp;ClientRead<br>38% CPU<br>4% LWLock:<br>&nbsp;&nbsp;BufferMapping |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #################################           1315.6k
         fifth 2   #################################           1312.3k  -0.3%
         fifth 3   #################################           1306.3k  -0.7%
         fifth 4   #################################           1309.9k  -0.4%
         fifth 5   #################################           1313.3k  -0.2%
0010     fifth 1   ########################################    1589.8k
         fifth 2   ########################################    1587.8k  -0.1%
         fifth 3   ########################################    1588.1k  -0.1%
         fifth 4   ########################################    1589.9k  +0.0%
         fifth 5   ########################################    1590.9k  +0.1%
0011     fifth 1   ########################################    1590.3k
         fifth 2   ########################################    1590.9k  +0.0%
         fifth 3   ########################################    1592.3k  +0.1%
         fifth 4   ########################################    1593.1k  +0.2%
         fifth 5   ########################################    1591.0k  +0.0%
```

#### c7i.24xlarge · select_only, 256 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 805.3k | 1.0x | 0.8% | −0.1% | 48% Timeout:<br>&nbsp;&nbsp;SpinDelay<br>27% Client:<br>&nbsp;&nbsp;ClientRead<br>23% CPU |
| 0010 | 1.78M | 2.2x | 0.6% | +0.1% | 58% Client:<br>&nbsp;&nbsp;ClientRead<br>21% CPU<br>18% LWLock:<br>&nbsp;&nbsp;BufferMapping |
| 0011 | 1.79M | 2.2x | 0.6% | −0.3% | 59% Client:<br>&nbsp;&nbsp;ClientRead<br>21% CPU<br>17% LWLock:<br>&nbsp;&nbsp;BufferMapping |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ##################                           806.8k
         fifth 2   ##################                           803.3k  -0.4%
         fifth 3   ##################                           804.8k  -0.3%
         fifth 4   ##################                           805.0k  -0.2%
         fifth 5   ##################                           805.6k  -0.1%
0010     fifth 1   #######################################     1776.6k
         fifth 2   ########################################    1777.8k  +0.1%
         fifth 3   ########################################    1780.7k  +0.2%
         fifth 4   ########################################    1778.0k  +0.1%
         fifth 5   ########################################    1778.0k  +0.1%
0011     fifth 1   ########################################    1800.2k
         fifth 2   ########################################    1792.3k  -0.4%
         fifth 3   ########################################    1791.6k  -0.5%
         fifth 4   ########################################    1793.7k  -0.4%
         fifth 5   ########################################    1794.9k  -0.3%
```

#### c7i.24xlarge · select_only, 512 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 733.4k | 1.0x | 0.7% | +1.0% | 42% Client:<br>&nbsp;&nbsp;ClientRead<br>41% Timeout:<br>&nbsp;&nbsp;SpinDelay<br>16% CPU |
| 0010 | 1.76M | 2.4x | 0.9% | +0.1% | 49% Client:<br>&nbsp;&nbsp;ClientRead<br>34% LWLock:<br>&nbsp;&nbsp;BufferMapping<br>12% CPU |
| 0011 | 1.73M | 2.4x | 1.1% | +0.1% | 47% Client:<br>&nbsp;&nbsp;ClientRead<br>37% LWLock:<br>&nbsp;&nbsp;BufferMapping<br>12% CPU |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #################                            731.5k
         fifth 2   #################                            730.0k  -0.2%
         fifth 3   #################                            732.4k  +0.1%
         fifth 4   #################                            734.4k  +0.4%
         fifth 5   #################                            738.8k  +1.0%
0010     fifth 1   ########################################    1760.1k
         fifth 2   ########################################    1763.6k  +0.2%
         fifth 3   ########################################    1758.6k  -0.1%
         fifth 4   ########################################    1762.1k  +0.1%
         fifth 5   ########################################    1761.4k  +0.1%
0011     fifth 1   #######################################     1731.3k
         fifth 2   #######################################     1740.9k  +0.6%
         fifth 3   #######################################     1726.5k  -0.3%
         fifth 4   #######################################     1732.3k  +0.1%
         fifth 5   #######################################     1732.6k  +0.1%
```

### c7i.48xlarge, 192 vCPUs

#### c7i.48xlarge · hotcold_100m, 1 client

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 32.3k | 1.0x | 1.3% | −0.8% | 75% Client:<br>&nbsp;&nbsp;ClientRead<br>25% CPU |
| 0010 | 32.7k | 1.0x | 0.9% | +0.4% | 80% Client:<br>&nbsp;&nbsp;ClientRead<br>20% CPU |
| 0011 | 33.4k | 1.0x | 0.9% | −0.7% | 87% Client:<br>&nbsp;&nbsp;ClientRead<br>13% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 887/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4871/4999 | 851/0/690/3310/0 | 4000 | +0% | 0% | 2.4MB / 0 |
| 0011 | 4895/5000 | 872/0/690/3310/0 | 4000 | +0% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################       32.5k
         fifth 2   ######################################        32.2k  -1.0%
         fifth 3   #######################################       32.5k  -0.1%
         fifth 4   #######################################       32.3k  -0.6%
         fifth 5   #######################################       32.2k  -0.8%
0010     fifth 1   #######################################       32.7k
         fifth 2   #######################################       32.6k  -0.3%
         fifth 3   #######################################       32.7k  -0.0%
         fifth 4   #######################################       32.8k  +0.2%
         fifth 5   #######################################       32.8k  +0.4%
0011     fifth 1   ########################################      33.4k
         fifth 2   ########################################      33.4k  -0.1%
         fifth 3   ########################################      33.5k  +0.1%
         fifth 4   ########################################      33.3k  -0.3%
         fifth 5   ########################################      33.2k  -0.7%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  887
          0010     #######                                  851
          0011     #######                                  872
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.48xlarge · hotcold_100m, 2 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 63.8k | 1.0x | 1.1% | +0.6% | 71% Client:<br>&nbsp;&nbsp;ClientRead<br>27% CPU<br>1% Timeout:<br>&nbsp;&nbsp;SpinDelay |
| 0010 | 64.2k | 1.0x | 0.7% | −0.7% | 74% Client:<br>&nbsp;&nbsp;ClientRead<br>25% CPU |
| 0011 | 65.5k | 1.0x | 0.6% | +0.4% | 71% Client:<br>&nbsp;&nbsp;ClientRead<br>29% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 900/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4871/4996 | 873/0/690/3310/0 | 4000 | −1% | 0% | 2.4MB / 0 |
| 0011 | 4900/5000 | 885/0/690/3310/0 | 4000 | −1% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################       63.8k
         fifth 2   #######################################       63.7k  -0.2%
         fifth 3   #######################################       63.6k  -0.4%
         fifth 4   #######################################       63.7k  -0.1%
         fifth 5   #######################################       64.2k  +0.6%
0010     fifth 1   #######################################       64.5k
         fifth 2   #######################################       64.4k  -0.2%
         fifth 3   #######################################       64.2k  -0.4%
         fifth 4   #######################################       64.1k  -0.6%
         fifth 5   #######################################       64.0k  -0.7%
0011     fifth 1   ########################################      65.3k
         fifth 2   ########################################      65.5k  +0.2%
         fifth 3   ########################################      65.6k  +0.4%
         fifth 4   ########################################      65.7k  +0.5%
         fifth 5   ########################################      65.6k  +0.4%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  900
          0010     #######                                  873
          0011     #######                                  885
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.48xlarge · hotcold_100m, 4 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 116.9k | 1.0x | 1.4% | +0.2% | 59% CPU<br>37% Client:<br>&nbsp;&nbsp;ClientRead<br>4% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 122.4k | 1.0x | 1.4% | +1.1% | 62% Client:<br>&nbsp;&nbsp;ClientRead<br>38% CPU |
| 0011 | 125.2k | 1.1x | 2.2% | −0.2% | 59% Client:<br>&nbsp;&nbsp;ClientRead<br>41% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 865/0/690/3310/0 | 4000 |  |  | 2.3MB / 0 |
| 0010 | 4884/4998 | 895/0/690/3310/0 | 4000 | −3% | 0% | 2.4MB / 0 |
| 0011 | 4859/4983 | 902/0/690/3310/0 | 4000 | −3% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #####################################        116.0k
         fifth 2   #####################################        117.7k  +1.5%
         fifth 3   #####################################        117.6k  +1.4%
         fifth 4   #####################################        117.1k  +1.0%
         fifth 5   #####################################        116.2k  +0.2%
0010     fifth 1   ######################################       121.0k
         fifth 2   #######################################      122.5k  +1.2%
         fifth 3   #######################################      122.9k  +1.5%
         fifth 4   #######################################      123.3k  +1.9%
         fifth 5   #######################################      122.3k  +1.1%
0011     fifth 1   ########################################     125.8k
         fifth 2   ########################################     124.8k  -0.8%
         fifth 3   ########################################     124.9k  -0.7%
         fifth 4   ########################################     125.2k  -0.5%
         fifth 5   ########################################     125.5k  -0.2%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  865
          0010     #######                                  895
          0011     #######                                  902
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.48xlarge · hotcold_100m, 8 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 219.5k | 1.0x | 1.5% | +0.8% | 66% CPU<br>18% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>15% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 238.9k | 1.1x | 0.9% | +0.4% | 76% CPU<br>22% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 245.6k | 1.1x | 1.1% | −0.0% | 79% CPU<br>21% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 871/0/690/3310/0 | 4000 |  |  | 2.3MB / 0 |
| 0010 | 4858/5003 | 868/0/690/3310/0 | 4000 | −8% | 0% | 2.4MB / 0 |
| 0011 | 4912/5024 | 901/0/690/3310/0 | 4000 | −8% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ###################################          218.7k
         fifth 2   ####################################         219.4k  +0.3%
         fifth 3   ####################################         219.1k  +0.2%
         fifth 4   ####################################         219.7k  +0.5%
         fifth 5   ####################################         220.4k  +0.8%
0010     fifth 1   #######################################      238.3k
         fifth 2   #######################################      239.0k  +0.3%
         fifth 3   #######################################      239.0k  +0.3%
         fifth 4   #######################################      239.2k  +0.4%
         fifth 5   #######################################      239.3k  +0.4%
0011     fifth 1   ########################################     245.6k
         fifth 2   ########################################     245.2k  -0.2%
         fifth 3   ########################################     245.4k  -0.1%
         fifth 4   ########################################     246.5k  +0.4%
         fifth 5   ########################################     245.6k  -0.0%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  871
          0010     #######                                  868
          0011     #######                                  901
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.48xlarge · hotcold_100m, 16 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 379.7k | 1.0x | 1.7% | +0.7% | 41% CPU<br>30% Client:<br>&nbsp;&nbsp;ClientRead<br>26% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 465.0k | 1.2x | 1.5% | −0.3% | 62% Client:<br>&nbsp;&nbsp;ClientRead<br>37% CPU<br>1% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0011 | 487.1k | 1.3x | 0.7% | +0.4% | 60% CPU<br>39% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 845/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4909/5038 | 868/0/690/3310/0 | 4000 | −16% | 0% | 2.4MB / 0 |
| 0011 | 4902/5041 | 892/0/690/3310/0 | 4000 | −16% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ###############################              378.7k
         fifth 2   ###############################              380.1k  +0.4%
         fifth 3   ###############################              379.4k  +0.2%
         fifth 4   ###############################              379.2k  +0.1%
         fifth 5   ###############################              381.3k  +0.7%
0010     fifth 1   ######################################       464.4k
         fifth 2   ######################################       464.2k  -0.1%
         fifth 3   ######################################       469.8k  +1.2%
         fifth 4   ######################################       465.7k  +0.3%
         fifth 5   ######################################       463.1k  -0.3%
0011     fifth 1   ########################################     485.3k
         fifth 2   ########################################     489.5k  +0.9%
         fifth 3   ########################################     487.3k  +0.4%
         fifth 4   ########################################     486.5k  +0.2%
         fifth 5   ########################################     487.5k  +0.4%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  845
          0010     #######                                  868
          0011     #######                                  892
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.48xlarge · hotcold_100m, 32 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 444.9k | 1.0x | 3.8% | +2.4% | 45% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>29% Client:<br>&nbsp;&nbsp;ClientRead<br>26% CPU |
| 0010 | 685.1k | 1.5x | 4.8% | −0.8% | 48% CPU<br>28% Client:<br>&nbsp;&nbsp;ClientRead<br>24% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0011 | 956.6k | 2.2x | 1.1% | +1.0% | 56% CPU<br>42% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 874/0/690/3310/0 | 4000 |  |  | 2.2MB / 0 |
| 0010 | 4903/5045 | 863/0/690/3310/0 | 4000 | −23% | 0% | 2.4MB / 0 |
| 0011 | 4950/5101 | 945/0/690/3310/0 | 4000 | −29% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ##################                           437.8k
         fifth 2   ###################                          447.2k  +2.2%
         fifth 3   ##################                           443.1k  +1.2%
         fifth 4   ###################                          448.4k  +2.4%
         fifth 5   ###################                          448.2k  +2.4%
0010     fifth 1   #############################                687.2k
         fifth 2   #############################                689.1k  +0.3%
         fifth 3   ############################                 683.0k  -0.6%
         fifth 4   #############################                686.7k  -0.1%
         fifth 5   ############################                 681.8k  -0.8%
0011     fifth 1   ########################################     951.1k
         fifth 2   ########################################     961.6k  +1.1%
         fifth 3   ########################################     956.8k  +0.6%
         fifth 4   ########################################     956.4k  +0.6%
         fifth 5   ########################################     960.2k  +1.0%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  874
          0010     #######                                  863
          0011     ########                                 945
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.48xlarge · hotcold_100m, 64 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 387.4k | 1.0x | 7.2% | −2.3% | 69% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>17% Client:<br>&nbsp;&nbsp;ClientRead<br>14% CPU |
| 0010 | 447.3k | 1.2x | 6.5% | −3.2% | 75% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>14% Client:<br>&nbsp;&nbsp;ClientRead<br>11% CPU |
| 0011 | 1.39M | 3.6x | 2.7% | +0.1% | 40% CPU<br>37% Client:<br>&nbsp;&nbsp;ClientRead<br>22% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 870/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4912/5048 | 854/0/690/3310/0 | 4000 | −19% | 0% | 2.4MB / 0 |
| 0011 | 5056/5205 | 1018/0/690/3310/0 | 4000 | −43% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ###########                                  390.4k
         fifth 2   ###########                                  387.2k  -0.8%
         fifth 3   ###########                                  387.8k  -0.7%
         fifth 4   ###########                                  390.5k  +0.0%
         fifth 5   ###########                                  381.6k  -2.3%
0010     fifth 1   #############                                450.2k
         fifth 2   #############                                456.5k  +1.4%
         fifth 3   #############                                447.6k  -0.6%
         fifth 4   #############                                448.1k  -0.5%
         fifth 5   #############                                435.9k  -3.2%
0011     fifth 1   ########################################    1383.3k
         fifth 2   ########################################    1394.4k  +0.8%
         fifth 3   ########################################    1388.4k  +0.4%
         fifth 4   ########################################    1381.6k  -0.1%
         fifth 5   ########################################    1384.2k  +0.1%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  870
          0010     #######                                  854
          0011     ########                                 1018
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.48xlarge · hotcold_100m, 128 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 276.4k | 1.0x | 10.5% | +2.9% | 87% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>8% Client:<br>&nbsp;&nbsp;ClientRead<br>5% CPU |
| 0010 | 327.5k | 1.2x | 17.7% | +1.3% | 92% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>5% Client:<br>&nbsp;&nbsp;ClientRead<br>3% CPU |
| 0011 | 1.31M | 4.7x | 4.7% | +0.6% | 72% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>15% CPU<br>13% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 871/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4897/5054 | 879/0/690/3310/0 | 4000 | −16% | 0% | 2.4MB / 0 |
| 0011 | 5028/5213 | 996/0/690/3310/0 | 4000 | −45% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########                                     270.7k
         fifth 2   ########                                     274.0k  +1.2%
         fifth 3   ########                                     277.6k  +2.5%
         fifth 4   #########                                    281.6k  +4.0%
         fifth 5   ########                                     278.6k  +2.9%
0010     fifth 1   ##########                                   323.1k
         fifth 2   ##########                                   328.4k  +1.6%
         fifth 3   ##########                                   328.4k  +1.6%
         fifth 4   ##########                                   329.6k  +2.0%
         fifth 5   ##########                                   327.2k  +1.3%
0011     fifth 1   #######################################     1302.1k
         fifth 2   ########################################    1313.8k  +0.9%
         fifth 3   ########################################    1319.2k  +1.3%
         fifth 4   ########################################    1311.6k  +0.7%
         fifth 5   ########################################    1309.7k  +0.6%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  871
          0010     #######                                  879
          0011     ########                                 996
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.48xlarge · hotcold_100m, 256 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 244.8k | 1.0x | 7.2% | −0.1% | 94% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>4% Client:<br>&nbsp;&nbsp;ClientRead<br>2% CPU |
| 0010 | 333.7k | 1.4x | 13.0% | +0.5% | 96% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>2% Client:<br>&nbsp;&nbsp;ClientRead<br>2% CPU |
| 0011 | 1.23M | 5.0x | 3.4% | +1.8% | 87% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>7% CPU<br>6% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 872/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4900/5045 | 875/0/690/3310/0 | 4000 | −15% | 0% | 2.4MB / 0 |
| 0011 | 5038/5194 | 1022/0/690/3310/0 | 4000 | −43% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########                                     247.1k
         fifth 2   ########                                     239.9k  -2.9%
         fifth 3   ########                                     244.6k  -1.0%
         fifth 4   ########                                     247.2k  +0.1%
         fifth 5   ########                                     246.9k  -0.1%
0010     fifth 1   ###########                                  330.1k
         fifth 2   ###########                                  336.1k  +1.8%
         fifth 3   ###########                                  333.8k  +1.1%
         fifth 4   ###########                                  336.9k  +2.1%
         fifth 5   ###########                                  331.8k  +0.5%
0011     fifth 1   #######################################     1219.3k
         fifth 2   ########################################    1245.0k  +2.1%
         fifth 3   ########################################    1238.0k  +1.5%
         fifth 4   ########################################    1238.7k  +1.6%
         fifth 5   ########################################    1241.6k  +1.8%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  872
          0010     #######                                  875
          0011     ########                                 1022
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.48xlarge · hotcold_100m, 512 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 255.6k | 1.0x | 7.3% | **−5.8%** | 96% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>2% Client:<br>&nbsp;&nbsp;ClientRead<br>2% CPU |
| 0010 | 410.7k | 1.6x | 9.0% | +1.0% | 97% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>2% CPU<br>1% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 1.22M | 4.8x | 3.9% | +3.3% | 92% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>4% CPU<br>4% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 865/0/690/3310/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4908/5051 | 867/0/690/3310/0 | 4000 | −19% | 0% | 2.4MB / 0 |
| 0011 | 5005/5136 | 1022/0/690/3310/0 | 4000 | −44% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #########                                    269.3k
         fifth 2   ########                                     247.0k  -8.3%
         fifth 3   ########                                     257.9k  -4.2%
         fifth 4   ########                                     252.4k  -6.3%
         fifth 5   ########                                     253.6k  -5.8%
0010     fifth 1   #############                                406.8k
         fifth 2   #############                                414.3k  +1.8%
         fifth 3   #############                                410.8k  +1.0%
         fifth 4   #############                                414.7k  +1.9%
         fifth 5   #############                                410.8k  +1.0%
0011     fifth 1   ######################################      1188.5k
         fifth 2   ########################################    1235.2k  +3.9%
         fifth 3   ########################################    1236.0k  +4.0%
         fifth 4   ########################################    1227.3k  +3.3%
         fifth 5   ########################################    1227.9k  +3.3%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  865
          0010     #######                                  867
          0011     ########                                 1022
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream ######                                   690
          0010     ######                                   690
          0011     ######                                   690
1-5min    upstream ##########################               3310
          0010     ##########################               3310
          0011     ##########################               3310
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.48xlarge · hotcold_1500, 1 client

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 34.0k | 1.0x | 5.0% | +0.7% | 85% Client:<br>&nbsp;&nbsp;ClientRead<br>15% CPU |
| 0010 | 33.3k | 1.0x | 0.9% | −0.0% | 77% Client:<br>&nbsp;&nbsp;ClientRead<br>23% CPU |
| 0011 | 33.3k | 1.0x | 0.9% | −1.2% | 88% Client:<br>&nbsp;&nbsp;ClientRead<br>12% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 128/0/820/3930/0 | 3998 |  |  | 2.4MB / 0 |
| 0010 | 4899/4999 | 132/0/820/3930/0 | 3999 | +0% | 0% | 2.4MB / 0 |
| 0011 | 4873/4988 | 148/0/820/3930/0 | 3997 | +1% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################       33.8k
         fifth 2   #######################################       34.0k  +0.6%
         fifth 3   ########################################      34.8k  +3.0%
         fifth 4   #######################################       33.5k  -0.7%
         fifth 5   #######################################       34.0k  +0.7%
0010     fifth 1   ######################################        33.3k
         fifth 2   ######################################        33.1k  -0.5%
         fifth 3   ######################################        33.4k  +0.2%
         fifth 4   ######################################        33.4k  +0.3%
         fifth 5   ######################################        33.3k  -0.0%
0011     fifth 1   #######################################       33.6k
         fifth 2   ######################################        33.4k  -0.5%
         fifth 3   ######################################        33.2k  -1.1%
         fifth 4   ######################################        33.1k  -1.5%
         fifth 5   ######################################        33.2k  -1.2%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        128
          0010     #                                        132
          0011     #                                        148
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream #######                                  820
          0010     #######                                  820
          0011     #######                                  820
1-5min    upstream ###############################          3930
          0010     ###############################          3930
          0011     ###############################          3930
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.48xlarge · hotcold_1500, 2 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 64.7k | 1.0x | 0.6% | +0.1% | 61% Client:<br>&nbsp;&nbsp;ClientRead<br>38% CPU<br>1% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 65.6k | 1.0x | 0.8% | −0.1% | 78% Client:<br>&nbsp;&nbsp;ClientRead<br>22% CPU |
| 0011 | 66.5k | 1.0x | 0.4% | +0.4% | 74% Client:<br>&nbsp;&nbsp;ClientRead<br>26% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 130/1/820/3929/0 | 3998 |  |  | 2.4MB / 0 |
| 0010 | 4918/5044 | 147/1/821/3926/0 | 4000 | −1% | 0% | 2.4MB / 0 |
| 0011 | 4930/5021 | 121/1/821/3926/0 | 3999 | −1% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################       64.7k
         fifth 2   #######################################       64.7k  +0.0%
         fifth 3   #######################################       64.6k  -0.1%
         fifth 4   #######################################       64.7k  +0.0%
         fifth 5   #######################################       64.7k  +0.1%
0010     fifth 1   #######################################       65.6k
         fifth 2   #######################################       65.8k  +0.2%
         fifth 3   #######################################       65.4k  -0.3%
         fifth 4   #######################################       65.5k  -0.3%
         fifth 5   #######################################       65.5k  -0.1%
0011     fifth 1   ########################################      66.5k
         fifth 2   ########################################      66.5k  +0.0%
         fifth 3   ########################################      66.6k  +0.2%
         fifth 4   ########################################      66.5k  +0.1%
         fifth 5   ########################################      66.7k  +0.4%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        130
          0010     #                                        147
          0011     #                                        121
1-10s     upstream                                          1
          0010                                              1
          0011                                              1
10s-1min  upstream #######                                  820
          0010     #######                                  821
          0011     #######                                  821
1-5min    upstream ###############################          3929
          0010     ###############################          3926
          0011     ###############################          3926
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.48xlarge · hotcold_1500, 4 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 123.4k | 1.0x | 2.4% | +1.5% | 61% CPU<br>37% Client:<br>&nbsp;&nbsp;ClientRead<br>2% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 127.0k | 1.0x | 2.2% | +0.4% | 52% CPU<br>48% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 126.4k | 1.0x | 2.6% | +1.9% | 55% CPU<br>45% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 142/1/822/3927/0 | 3998 |  |  | 2.4MB / 0 |
| 0010 | 4959/5072 | 147/2/825/3917/0 | 4000 | −1% | 0% | 2.4MB / 0 |
| 0011 | 4985/5151 | 135/2/823/3920/0 | 4000 | −1% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ######################################       122.9k
         fifth 2   ######################################       122.8k  -0.1%
         fifth 3   ######################################       122.7k  -0.2%
         fifth 4   #######################################      124.1k  +1.0%
         fifth 5   #######################################      124.7k  +1.5%
0010     fifth 1   #######################################      126.2k
         fifth 2   ########################################     128.9k  +2.2%
         fifth 3   #######################################      126.9k  +0.6%
         fifth 4   #######################################      126.1k  -0.0%
         fifth 5   #######################################      126.7k  +0.4%
0011     fifth 1   #######################################      124.6k
         fifth 2   ########################################     128.7k  +3.3%
         fifth 3   #######################################      126.0k  +1.1%
         fifth 4   #######################################      125.5k  +0.7%
         fifth 5   #######################################      127.0k  +1.9%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        142
          0010     #                                        147
          0011     #                                        135
1-10s     upstream                                          1
          0010                                              2
          0011                                              2
10s-1min  upstream #######                                  822
          0010     #######                                  825
          0011     #######                                  823
1-5min    upstream ###############################          3927
          0010     ###############################          3917
          0011     ###############################          3920
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.48xlarge · hotcold_1500, 8 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 237.5k | 1.0x | 1.5% | −0.1% | 75% CPU<br>16% Client:<br>&nbsp;&nbsp;ClientRead<br>9% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 247.0k | 1.0x | 1.0% | −0.1% | 78% CPU<br>22% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 250.2k | 1.1x | 1.5% | +3.1% | 81% CPU<br>19% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 159/1/822/3927/0 | 3999 |  |  | 2.4MB / 0 |
| 0010 | 5048/5246 | 151/5/833/3901/0 | 4000 | −3% | 0% | 2.4MB / 0 |
| 0011 | 5061/5187 | 150/4/834/3900/0 | 4000 | −3% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #####################################        238.4k
         fifth 2   #####################################        237.9k  -0.2%
         fifth 3   #####################################        236.3k  -0.9%
         fifth 4   #####################################        237.1k  -0.6%
         fifth 5   #####################################        238.2k  -0.1%
0010     fifth 1   #######################################      247.2k
         fifth 2   #######################################      246.7k  -0.2%
         fifth 3   #######################################      247.0k  -0.1%
         fifth 4   #######################################      247.2k  -0.0%
         fifth 5   #######################################      246.9k  -0.1%
0011     fifth 1   #######################################      246.8k
         fifth 2   #######################################      249.0k  +0.9%
         fifth 3   #######################################      250.3k  +1.4%
         fifth 4   #######################################      250.6k  +1.5%
         fifth 5   ########################################     254.4k  +3.1%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        159
          0010     #                                        151
          0011     #                                        150
1-10s     upstream                                          1
          0010                                              5
          0011                                              4
10s-1min  upstream #######                                  822
          0010     #######                                  833
          0011     #######                                  834
1-5min    upstream ###############################          3927
          0010     ###############################          3901
          0011     ###############################          3900
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.48xlarge · hotcold_1500, 16 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 446.0k | 1.0x | 1.5% | +0.6% | 51% CPU<br>33% Client:<br>&nbsp;&nbsp;ClientRead<br>15% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 490.7k | 1.1x | 0.8% | +0.3% | 56% CPU<br>44% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 503.3k | 1.1x | 0.9% | +1.2% | 51% CPU<br>49% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 136/1/824/3923/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5192/5417 | 150/10/856/3864/0 | 4000 | −6% | 0% | 2.4MB / 0 |
| 0011 | 5198/5400 | 163/11/859/3860/0 | 4000 | −6% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ###################################          442.7k
         fifth 2   ###################################          447.9k  +1.2%
         fifth 3   ###################################          447.9k  +1.2%
         fifth 4   ###################################          446.6k  +0.9%
         fifth 5   ###################################          445.6k  +0.6%
0010     fifth 1   #######################################      489.7k
         fifth 2   #######################################      490.4k  +0.1%
         fifth 3   #######################################      492.2k  +0.5%
         fifth 4   #######################################      491.4k  +0.3%
         fifth 5   #######################################      491.2k  +0.3%
0011     fifth 1   ########################################     499.1k
         fifth 2   ########################################     503.4k  +0.9%
         fifth 3   ########################################     504.9k  +1.2%
         fifth 4   ########################################     504.5k  +1.1%
         fifth 5   ########################################     505.1k  +1.2%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        136
          0010     #                                        150
          0011     #                                        163
1-10s     upstream                                          1
          0010                                              10
          0011                                              11
10s-1min  upstream #######                                  824
          0010     #######                                  856
          0011     #######                                  859
1-5min    upstream ###############################          3923
          0010     ###############################          3864
          0011     ###############################          3860
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.48xlarge · hotcold_1500, 32 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 722.8k | 1.0x | 2.7% | +1.2% | 42% CPU<br>33% Client:<br>&nbsp;&nbsp;ClientRead<br>25% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0010 | 946.4k | 1.3x | 0.9% | −0.3% | 70% CPU<br>28% Client:<br>&nbsp;&nbsp;ClientRead<br>2% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0011 | 979.6k | 1.4x | 0.9% | +0.6% | 67% CPU<br>33% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 127/5/839/3904/0 | 4000 |  |  | 2.3MB / 0 |
| 0010 | 5356/5492 | 158/23/901/3789/0 | 4000 | −12% | 0% | 2.4MB / 0 |
| 0011 | 5351/5495 | 189/23/906/3782/0 | 4000 | −13% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #############################                714.9k
         fifth 2   ##############################               731.2k  +2.3%
         fifth 3   ##############################               725.6k  +1.5%
         fifth 4   #############################                720.1k  +0.7%
         fifth 5   #############################                723.6k  +1.2%
0010     fifth 1   #######################################      948.4k
         fifth 2   #######################################      948.0k  -0.0%
         fifth 3   ######################################       945.5k  -0.3%
         fifth 4   #######################################      948.3k  -0.0%
         fifth 5   ######################################       945.7k  -0.3%
0011     fifth 1   ########################################     975.1k
         fifth 2   ########################################     982.8k  +0.8%
         fifth 3   ########################################     980.5k  +0.5%
         fifth 4   ########################################     981.6k  +0.7%
         fifth 5   ########################################     980.7k  +0.6%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        127
          0010     #                                        158
          0011     ##                                       189
1-10s     upstream                                          5
          0010                                              23
          0011                                              23
10s-1min  upstream #######                                  839
          0010     #######                                  901
          0011     #######                                  906
1-5min    upstream ###############################          3904
          0010     ##############################           3789
          0011     ##############################           3782
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.48xlarge · hotcold_1500, 64 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 724.8k | 1.0x | 2.6% | +1.4% | 46% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>27% CPU<br>27% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 1.66M | 2.3x | 1.1% | +0.2% | 49% CPU<br>46% Client:<br>&nbsp;&nbsp;ClientRead<br>5% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| 0011 | 1.75M | 2.4x | 2.0% | +3.4% | 50% CPU<br>49% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 146/9/859/3878/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5463/5503 | 208/55/985/3640/0 | 4000 | −22% | 0% | 2.4MB / 0 |
| 0011 | 5455/5502 | 277/58/995/3625/0 | 4000 | −22% | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ################                             716.8k
         fifth 2   ################                             726.3k  +1.3%
         fifth 3   ################                             727.7k  +1.5%
         fifth 4   #################                            728.9k  +1.7%
         fifth 5   ################                             727.1k  +1.4%
0010     fifth 1   ######################################      1659.9k
         fifth 2   ######################################      1661.3k  +0.1%
         fifth 3   ######################################      1659.4k  -0.0%
         fifth 4   ######################################      1662.3k  +0.1%
         fifth 5   ######################################      1662.9k  +0.2%
0011     fifth 1   #######################################     1707.2k
         fifth 2   ########################################    1762.9k  +3.3%
         fifth 3   ########################################    1766.7k  +3.5%
         fifth 4   ########################################    1746.5k  +2.3%
         fifth 5   ########################################    1764.4k  +3.4%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        146
          0010     ##                                       208
          0011     ##                                       277
1-10s     upstream                                          9
          0010                                              55
          0011                                              58
10s-1min  upstream #######                                  859
          0010     ########                                 985
          0011     ########                                 995
1-5min    upstream ###############################          3878
          0010     #############################            3640
          0011     #############################            3625
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.48xlarge · hotcold_1500, 128 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 618.4k | 1.0x | 4.9% | +8.7% | 77% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>12% CPU<br>11% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 2.01M | 3.2x | 4.6% | +0.5% | 50% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>28% CPU<br>22% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 2.68M | 4.3x | 1.9% | +2.8% | 54% CPU<br>46% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 124/10/859/3874/0 | 4000 |  |  | 2.2MB / 0 |
| 0010 | 5493/5502 | 234/59/998/3589/0 | 4000 | −30% | 0% | 2.2MB / 0 |
| 0011 | 5496/5501 | 393/64/1003/3578/0 | 4000 | −33% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #########                                    587.9k
         fifth 2   #########                                    610.9k  +3.9%
         fifth 3   #########                                    621.0k  +5.6%
         fifth 4   #########                                    635.1k  +8.0%
         fifth 5   #########                                    638.9k  +8.7%
0010     fifth 1   #############################               2002.6k
         fifth 2   ##############################              2005.7k  +0.2%
         fifth 3   ##############################              2009.1k  +0.3%
         fifth 4   ##############################              2011.8k  +0.5%
         fifth 5   ##############################              2012.4k  +0.5%
0011     fifth 1   #######################################     2637.0k
         fifth 2   #######################################     2678.8k  +1.6%
         fifth 3   ########################################    2718.2k  +3.1%
         fifth 4   #######################################     2680.9k  +1.7%
         fifth 5   ########################################    2710.5k  +2.8%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        124
          0010     ##                                       234
          0011     ###                                      393
1-10s     upstream                                          10
          0010                                              59
          0011     #                                        64
10s-1min  upstream #######                                  859
          0010     ########                                 998
          0011     ########                                 1003
1-5min    upstream ###############################          3874
          0010     #############################            3589
          0011     #############################            3578
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.48xlarge · hotcold_1500, 256 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 604.0k | 1.0x | 5.9% | +0.8% | 86% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>7% CPU<br>6% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 1.79M | 3.0x | 1.3% | +0.2% | 80% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>11% CPU<br>10% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 2.24M | 3.7x | 1.2% | −2.6% | 60% Client:<br>&nbsp;&nbsp;ClientRead<br>40% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 138/19/893/3821/0 | 4000 |  |  | 2.3MB / 0 |
| 0010 | 5501/5503 | 203/42/951/3680/0 | 4000 | −26% | 0% | 2.4MB / 0 |
| 0011 | 5500/5504 | 340/68/1009/3575/0 | 4000 | −25% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ###########                                  603.1k
         fifth 2   ###########                                  598.6k  -0.7%
         fifth 3   ###########                                  598.7k  -0.7%
         fifth 4   ###########                                  614.2k  +1.8%
         fifth 5   ###########                                  608.0k  +0.8%
0010     fifth 1   ###############################             1789.3k
         fifth 2   ################################            1795.1k  +0.3%
         fifth 3   ###############################             1786.3k  -0.2%
         fifth 4   ################################            1794.3k  +0.3%
         fifth 5   ################################            1792.0k  +0.2%
0011     fifth 1   ########################################    2274.6k
         fifth 2   ########################################    2255.6k  -0.8%
         fifth 3   #######################################     2243.2k  -1.4%
         fifth 4   #######################################     2235.0k  -1.7%
         fifth 5   #######################################     2216.4k  -2.6%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        138
          0010     ##                                       203
          0011     ###                                      340
1-10s     upstream                                          19
          0010                                              42
          0011     #                                        68
10s-1min  upstream #######                                  893
          0010     ########                                 951
          0011     ########                                 1009
1-5min    upstream ###############################          3821
          0010     #############################            3680
          0011     #############################            3575
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.48xlarge · hotcold_1500, 512 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 606.7k | 1.0x | 6.4% | +2.2% | 92% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>4% Client:<br>&nbsp;&nbsp;ClientRead<br>4% CPU |
| 0010 | 1.72M | 2.8x | 1.9% | +1.8% | 89% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>5% CPU<br>5% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 1.97M | 3.3x | 2.8% | −0.5% | 73% Client:<br>&nbsp;&nbsp;ClientRead<br>26% CPU<br>1% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 154/34/935/3753/0 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5501/5502 | 194/39/936/3705/0 | 4000 | −21% | 0% | 2.4MB / 0 |
| 0011 | 5501/5503 | 379/73/1002/3576/0 | 4000 | −21% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ############                                 597.2k
         fifth 2   ############                                 606.6k  +1.6%
         fifth 3   ############                                 602.4k  +0.9%
         fifth 4   ############                                 620.1k  +3.8%
         fifth 5   ############                                 610.4k  +2.2%
0010     fifth 1   ##################################          1710.0k
         fifth 2   ###################################         1727.2k  +1.0%
         fifth 3   ###################################         1729.9k  +1.2%
         fifth 4   ###################################         1731.5k  +1.3%
         fifth 5   ###################################         1741.1k  +1.8%
0011     fifth 1   ########################################    1996.5k
         fifth 2   #######################################     1958.2k  -1.9%
         fifth 3   ########################################    1972.0k  -1.2%
         fifth 4   #######################################     1971.1k  -1.3%
         fifth 5   ########################################    1986.8k  -0.5%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        154
          0010     ##                                       194
          0011     ###                                      379
1-10s     upstream                                          34
          0010                                              39
          0011     #                                        73
10s-1min  upstream #######                                  935
          0010     #######                                  936
          0011     ########                                 1002
1-5min    upstream ##############################           3753
          0010     ##############################           3705
          0011     #############################            3576
>5min     upstream                                          0
          0010                                              0
          0011                                              0
```

#### c7i.48xlarge · select_only, 1 client

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 34.9k | 1.0x | 3.0% | +1.5% | 69% CPU<br>30% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 34.3k | 1.0x | 6.5% | −0.2% | 81% Client:<br>&nbsp;&nbsp;ClientRead<br>18% CPU<br>1% IO:DataFileRead |
| 0011 | 34.5k | 1.0x | 2.8% | +1.1% | 57% CPU<br>37% Client:<br>&nbsp;&nbsp;ClientRead<br>6% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #######################################       34.4k
         fifth 2   #######################################       34.7k  +1.0%
         fifth 3   ########################################      35.4k  +3.0%
         fifth 4   ########################################      35.3k  +2.7%
         fifth 5   #######################################       34.9k  +1.5%
0010     fifth 1   ######################################        34.1k
         fifth 2   ########################################      35.5k  +4.3%
         fifth 3   ######################################        34.2k  +0.2%
         fifth 4   ######################################        34.0k  -0.3%
         fifth 5   ######################################        34.0k  -0.2%
0011     fifth 1   ######################################        34.0k
         fifth 2   #######################################       35.1k  +3.2%
         fifth 3   #######################################       34.5k  +1.5%
         fifth 4   #######################################       34.6k  +1.8%
         fifth 5   #######################################       34.4k  +1.1%
```

#### c7i.48xlarge · select_only, 2 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 65.8k | 1.0x | 6.2% | +8.3% | 61% Client:<br>&nbsp;&nbsp;ClientRead<br>38% CPU<br>1% IO:DataFileRead |
| 0010 | 67.3k | 1.0x | 3.1% | +3.2% | 73% Client:<br>&nbsp;&nbsp;ClientRead<br>27% CPU |
| 0011 | 64.6k | 1.0x | 5.4% | +2.3% | 53% Client:<br>&nbsp;&nbsp;ClientRead<br>45% CPU<br>2% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #####################################         63.5k
         fifth 2   #####################################         63.2k  -0.5%
         fifth 3   ######################################        65.8k  +3.6%
         fifth 4   #######################################       67.5k  +6.3%
         fifth 5   ########################################      68.8k  +8.3%
0010     fifth 1   ######################################        65.6k
         fifth 2   ########################################      68.0k  +3.7%
         fifth 3   #######################################       67.6k  +3.1%
         fifth 4   #######################################       67.8k  +3.5%
         fifth 5   #######################################       67.6k  +3.2%
0011     fifth 1   ######################################        64.7k
         fifth 2   ######################################        66.0k  +2.1%
         fifth 3   #####################################         64.0k  -1.0%
         fifth 4   ####################################          62.3k  -3.7%
         fifth 5   ######################################        66.2k  +2.3%
```

#### c7i.48xlarge · select_only, 4 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 107.1k | 1.0x | 13.9% | +16.9% | 52% Client:<br>&nbsp;&nbsp;ClientRead<br>40% CPU<br>8% IO:DataFileRead |
| 0010 | 113.7k | 1.1x | 11.0% | +28.4% | 69% CPU<br>24% Client:<br>&nbsp;&nbsp;ClientRead<br>7% IO:DataFileRead |
| 0011 | 102.2k | 1.0x | 16.0% | +32.8% | 61% CPU<br>29% Client:<br>&nbsp;&nbsp;ClientRead<br>10% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ################################              99.8k
         fifth 2   ##################################           106.7k  +6.8%
         fifth 3   ##############################                92.1k  -7.8%
         fifth 4   #######################################      119.7k +19.9%
         fifth 5   ######################################       116.7k +16.9%
0010     fifth 1   ###############################               96.7k
         fifth 2   #####################################        116.2k +20.2%
         fifth 3   ####################################         111.5k +15.3%
         fifth 4   ######################################       119.3k +23.3%
         fifth 5   ########################################     124.2k +28.4%
0011     fifth 1   ############################                  86.6k
         fifth 2   ###############################               94.9k  +9.6%
         fifth 3   ##################################           105.1k +21.4%
         fifth 4   ###################################          107.5k +24.2%
         fifth 5   #####################################        115.0k +32.8%
```

#### c7i.48xlarge · select_only, 8 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 231.8k | 1.0x | 9.3% | +12.6% | 71% Client:<br>&nbsp;&nbsp;ClientRead<br>26% CPU<br>4% IO:DataFileRead |
| 0010 | 211.5k | 0.9x | 14.3% | +20.1% | 64% Client:<br>&nbsp;&nbsp;ClientRead<br>30% CPU<br>6% IO:DataFileRead |
| 0011 | 210.1k | 0.9x | 18.0% | +49.3% | 57% Client:<br>&nbsp;&nbsp;ClientRead<br>37% CPU<br>6% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ###################################          212.8k
         fifth 2   ########################################     246.4k +15.8%
         fifth 3   ########################################     244.3k +14.8%
         fifth 4   ###################################          214.7k  +0.9%
         fifth 5   #######################################      239.6k +12.6%
0010     fifth 1   ##############################               184.6k
         fifth 2   #######################################      238.8k +29.4%
         fifth 3   ################################             197.0k  +6.7%
         fifth 4   ###################################          214.1k +16.0%
         fifth 5   ####################################         221.6k +20.1%
0011     fifth 1   ##########################                   163.0k
         fifth 2   ######################################       233.8k +43.4%
         fifth 3   #################################            202.4k +24.1%
         fifth 4   ##################################           207.3k +27.2%
         fifth 5   ########################################     243.4k +49.3%
```

#### c7i.48xlarge · select_only, 16 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 468.1k | 1.0x | 8.9% | +12.5% | 69% Client:<br>&nbsp;&nbsp;ClientRead<br>29% CPU<br>3% IO:DataFileRead |
| 0010 | 476.8k | 1.0x | 7.8% | +8.3% | 63% CPU<br>32% Client:<br>&nbsp;&nbsp;ClientRead<br>5% IO:DataFileRead |
| 0011 | 462.8k | 1.0x | 10.0% | +16.7% | 53% CPU<br>43% Client:<br>&nbsp;&nbsp;ClientRead<br>4% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ###################################          427.3k
         fifth 2   #######################################      476.8k +11.6%
         fifth 3   #######################################      475.1k +11.2%
         fifth 4   #######################################      478.9k +12.1%
         fifth 5   #######################################      480.9k +12.5%
0010     fifth 1   ####################################         444.2k
         fifth 2   ########################################     485.0k  +9.2%
         fifth 3   ########################################     484.3k  +9.0%
         fifth 4   ########################################     488.8k +10.0%
         fifth 5   #######################################      480.9k  +8.3%
0011     fifth 1   #################################            401.1k
         fifth 2   #######################################      476.0k +18.7%
         fifth 3   ########################################     483.4k +20.5%
         fifth 4   ########################################     484.2k +20.7%
         fifth 5   ######################################       468.2k +16.7%
```

#### c7i.48xlarge · select_only, 32 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 863.6k | 1.0x | 6.6% | +7.2% | 62% CPU<br>32% Client:<br>&nbsp;&nbsp;ClientRead<br>6% IO:DataFileRead |
| 0010 | 895.6k | 1.0x | 11.8% | +10.4% | 57% CPU<br>37% Client:<br>&nbsp;&nbsp;ClientRead<br>6% IO:DataFileRead |
| 0011 | 918.6k | 1.1x | 9.2% | +12.8% | 52% CPU<br>42% Client:<br>&nbsp;&nbsp;ClientRead<br>6% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ##################################           822.8k
         fifth 2   #####################################        881.3k  +7.1%
         fifth 3   ####################################         860.3k  +4.6%
         fifth 4   ####################################         868.8k  +5.6%
         fifth 5   #####################################        882.3k  +7.2%
0010     fifth 1   ################################             773.3k
         fifth 2   #######################################      935.8k +21.0%
         fifth 3   ########################################     955.3k +23.5%
         fifth 4   ########################################     951.9k +23.1%
         fifth 5   ####################################         853.9k +10.4%
0011     fifth 1   ###################################          837.0k
         fifth 2   ########################################     947.2k +13.2%
         fifth 3   ######################################       917.7k  +9.6%
         fifth 4   ########################################     944.8k +12.9%
         fifth 5   ########################################     944.1k +12.8%
```

#### c7i.48xlarge · select_only, 64 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 955.1k | 1.0x | 3.0% | +2.5% | 52% CPU<br>35% Client:<br>&nbsp;&nbsp;ClientRead<br>10% Timeout:<br>&nbsp;&nbsp;SpinDelay |
| 0010 | 1.63M | 1.7x | 8.0% | +9.1% | 49% CPU<br>45% Client:<br>&nbsp;&nbsp;ClientRead<br>4% IO:DataFileRead |
| 0011 | 1.60M | 1.7x | 11.5% | +28.3% | 49% CPU<br>45% Client:<br>&nbsp;&nbsp;ClientRead<br>5% IO:DataFileRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ######################                       937.6k
         fifth 2   ######################                       957.6k  +2.1%
         fifth 3   ######################                       958.6k  +2.2%
         fifth 4   ######################                       961.3k  +2.5%
         fifth 5   ######################                       960.8k  +2.5%
0010     fifth 1   ####################################        1541.8k
         fifth 2   #######################################     1681.9k  +9.1%
         fifth 3   #####################################       1563.9k  +1.4%
         fifth 4   #######################################     1680.0k  +9.0%
         fifth 5   #######################################     1681.7k  +9.1%
0011     fifth 1   ###############################             1335.5k
         fifth 2   #######################################     1671.5k +25.2%
         fifth 3   #####################################       1584.1k +18.6%
         fifth 4   ########################################    1706.1k +27.7%
         fifth 5   ########################################    1712.9k +28.3%
```

#### c7i.48xlarge · select_only, 128 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 581.7k | 1.0x | 5.1% | +4.7% | 44% CPU<br>38% Timeout:<br>&nbsp;&nbsp;SpinDelay<br>16% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 1.75M | 3.0x | 1.5% | −0.0% | 44% CPU<br>29% LWLock:<br>&nbsp;&nbsp;BufferMapping<br>24% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 1.77M | 3.0x | 2.1% | −0.6% | 42% CPU<br>30% LWLock:<br>&nbsp;&nbsp;BufferMapping<br>25% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   #############                                565.3k
         fifth 2   #############                                585.0k  +3.5%
         fifth 3   #############                                579.8k  +2.6%
         fifth 4   #############                                585.5k  +3.6%
         fifth 5   #############                                592.1k  +4.7%
0010     fifth 1   #######################################     1752.6k
         fifth 2   #######################################     1751.7k  -0.1%
         fifth 3   #######################################     1750.1k  -0.1%
         fifth 4   #######################################     1752.9k  +0.0%
         fifth 5   #######################################     1752.1k  -0.0%
0011     fifth 1   #######################################     1758.3k
         fifth 2   #######################################     1758.2k  -0.0%
         fifth 3   #######################################     1761.4k  +0.2%
         fifth 4   ########################################    1803.3k  +2.6%
         fifth 5   #######################################     1747.5k  -0.6%
```

#### c7i.48xlarge · select_only, 256 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 368.0k | 1.0x | 1.4% | +3.6% | 62% Timeout:<br>&nbsp;&nbsp;SpinDelay<br>31% CPU<br>5% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 1.68M | 4.6x | 0.9% | +0.2% | 57% LWLock:<br>&nbsp;&nbsp;BufferMapping<br>23% CPU<br>19% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 1.80M | 4.9x | 1.0% | +1.0% | 53% LWLock:<br>&nbsp;&nbsp;BufferMapping<br>24% CPU<br>21% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########                                     362.6k
         fifth 2   ########                                     366.4k  +1.0%
         fifth 3   ########                                     366.0k  +0.9%
         fifth 4   ########                                     369.5k  +1.9%
         fifth 5   ########                                     375.5k  +3.6%
0010     fifth 1   #####################################       1675.2k
         fifth 2   #####################################       1680.5k  +0.3%
         fifth 3   #####################################       1682.9k  +0.5%
         fifth 4   #####################################       1668.9k  -0.4%
         fifth 5   #####################################       1677.8k  +0.2%
0011     fifth 1   ########################################    1794.9k
         fifth 2   ########################################    1811.6k  +0.9%
         fifth 3   ########################################    1815.0k  +1.1%
         fifth 4   ########################################    1794.7k  -0.0%
         fifth 5   ########################################    1812.0k  +1.0%
```

#### c7i.48xlarge · select_only, 512 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 347.2k | 1.0x | 1.1% | +2.7% | 72% Timeout:<br>&nbsp;&nbsp;SpinDelay<br>21% CPU<br>6% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 1.61M | 4.6x | 1.1% | +1.0% | 70% LWLock:<br>&nbsp;&nbsp;BufferMapping<br>16% Client:<br>&nbsp;&nbsp;ClientRead<br>13% CPU |
| 0011 | 1.63M | 4.7x | 1.1% | +0.5% | 72% LWLock:<br>&nbsp;&nbsp;BufferMapping<br>15% Client:<br>&nbsp;&nbsp;ClientRead<br>12% CPU |

*Eviction*

| build | allocated<br>avg/max | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|
| upstream |  |  | 0.0MB / 0 |
| 0010 | 8/8 | 0% | 0.0MB / 0 |
| 0011 | 9/9 | 0% | 1.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ########                                     340.9k
         fifth 2   ########                                     347.4k  +1.9%
         fifth 3   #########                                    349.3k  +2.4%
         fifth 4   #########                                    349.6k  +2.6%
         fifth 5   #########                                    350.2k  +2.7%
0010     fifth 1   #######################################     1601.5k
         fifth 2   ########################################    1624.9k  +1.5%
         fifth 3   #######################################     1613.1k  +0.7%
         fifth 4   #######################################     1618.0k  +1.0%
         fifth 5   #######################################     1616.9k  +1.0%
0011     fifth 1   ########################################    1632.8k
         fifth 2   ########################################    1636.2k  +0.2%
         fifth 3   ########################################    1631.2k  -0.1%
         fifth 4   ########################################    1633.2k  +0.0%
         fifth 5   ########################################    1641.4k  +0.5%
```

## c7i.2xlarge, c7i.24xlarge, 20 min per build, min/max reset every 5 s

Fleet `pgss-v7csb1g-long20-20261208T0115Z`.

### c7i.2xlarge, 8 vCPUs

#### c7i.2xlarge · hotcold_100m, 256 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 180.4k | 1.0x | 0.7% | −1.1% | 86% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>11% Client:<br>&nbsp;&nbsp;ClientRead<br>3% CPU |
| 0010 | 182.6k | 1.0x | 0.4% | −0.1% | 92% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>4% Client:<br>&nbsp;&nbsp;ClientRead<br>2% CPU |
| 0011 | 189.4k | 1.0x | 1.7% | +0.3% | 61% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>25% LWLock:<br>&nbsp;&nbsp;pg_stat_statements_dealloc<br>11% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 849/0/169/814/3017 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4930/5270 | 891/0/169/814/3017 | 4000 | −14% | 0% | 2.4MB / 0 |
| 0011 | 5020/5258 | 990/0/171/821/3009 | 4000 | −21% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ######################################       180.8k
         fifth 2   ######################################       180.8k  +0.0%
         fifth 3   ######################################       180.6k  -0.1%
         fifth 4   ######################################       180.8k  -0.0%
         fifth 5   ######################################       178.9k  -1.1%
0010     fifth 1   ######################################       182.8k
         fifth 2   ######################################       182.6k  -0.1%
         fifth 3   ######################################       182.5k  -0.1%
         fifth 4   ######################################       182.5k  -0.2%
         fifth 5   ######################################       182.6k  -0.1%
0011     fifth 1   ########################################     189.3k
         fifth 2   ########################################     190.0k  +0.3%
         fifth 3   ########################################     190.7k  +0.7%
         fifth 4   #######################################      187.3k  -1.1%
         fifth 5   ########################################     189.8k  +0.3%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  849
          0010     #######                                  891
          0011     ########                                 990
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream #                                        169
          0010     #                                        169
          0011     #                                        171
1-5min    upstream #######                                  814
          0010     #######                                  814
          0011     #######                                  821
>5min     upstream ########################                 3017
          0010     ########################                 3017
          0011     ########################                 3009
```

#### c7i.2xlarge · hotcold_1500, 256 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 175.2k | 1.0x | 10.1% | **−17.5%** | 86% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>12% Client:<br>&nbsp;&nbsp;ClientRead<br>2% CPU |
| 0010 | 191.6k | 1.1x | 1.4% | +1.2% | 87% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>11% Client:<br>&nbsp;&nbsp;ClientRead<br>2% CPU |
| 0011 | 211.7k | 1.2x | 0.4% | −0.1% | 68% Client:<br>&nbsp;&nbsp;ClientRead<br>27% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>2% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 96/10/244/1096/3395 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5305/5391 | 189/66/384/1181/3065 | 4000 | −4% | 0% | 2.4MB / 0 |
| 0011 | 5303/5445 | 225/81/428/1122/3069 | 4000 | −3% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ####################################         192.3k
         fifth 2   ####################################         191.9k  -0.2%
         fifth 3   ##################################           179.9k  -6.5%
         fifth 4   #############################                153.6k -20.1%
         fifth 5   ##############################               158.6k -17.5%
0010     fifth 1   ####################################         190.2k
         fifth 2   ####################################         191.2k  +0.5%
         fifth 3   ####################################         192.5k  +1.2%
         fifth 4   ####################################         191.9k  +0.9%
         fifth 5   ####################################         192.4k  +1.2%
0011     fifth 1   ########################################     211.8k
         fifth 2   ########################################     212.0k  +0.1%
         fifth 3   ########################################     211.9k  +0.0%
         fifth 4   ########################################     211.4k  -0.2%
         fifth 5   ########################################     211.6k  -0.1%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        96
          0010     ##                                       189
          0011     ##                                       225
1-10s     upstream                                          10
          0010     #                                        66
          0011     #                                        81
10s-1min  upstream ##                                       244
          0010     ###                                      384
          0011     ###                                      428
1-5min    upstream #########                                1096
          0010     #########                                1181
          0011     #########                                1122
>5min     upstream ###########################              3395
          0010     #########################                3065
          0011     #########################                3069
```

### c7i.24xlarge, 96 vCPUs

#### c7i.24xlarge · hotcold_100m, 256 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 491.9k | 1.0x | 2.7% | +0.7% | 91% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>5% CPU<br>4% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 814.0k | 1.7x | 1.0% | +0.7% | 91% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>6% CPU<br>4% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 1.33M | 2.7x | 0.8% | −1.7% | 82% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>9% CPU<br>8% Client:<br>&nbsp;&nbsp;ClientRead |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 869/0/168/807/3025 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 4948/5095 | 856/0/168/807/3025 | 4000 | −25% | 0% | 2.4MB / 0 |
| 0011 | 4972/5160 | 997/0/168/807/3025 | 4000 | −40% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ###############                              489.3k
         fifth 2   ###############                              491.7k  +0.5%
         fifth 3   ###############                              492.4k  +0.6%
         fifth 4   ###############                              493.8k  +0.9%
         fifth 5   ###############                              492.9k  +0.7%
0010     fifth 1   ########################                     809.9k
         fifth 2   ########################                     815.3k  +0.7%
         fifth 3   ########################                     814.8k  +0.6%
         fifth 4   ########################                     815.7k  +0.7%
         fifth 5   ########################                     815.5k  +0.7%
0011     fifth 1   ########################################    1348.4k
         fifth 2   #######################################     1326.9k  -1.6%
         fifth 3   #######################################     1326.5k  -1.6%
         fifth 4   #######################################     1328.2k  -1.5%
         fifth 5   #######################################     1325.9k  -1.7%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #######                                  869
          0010     #######                                  856
          0011     ########                                 997
1-10s     upstream                                          0
          0010                                              0
          0011                                              0
10s-1min  upstream #                                        168
          0010     #                                        168
          0011     #                                        168
1-5min    upstream ######                                   807
          0010     ######                                   807
          0011     ######                                   807
>5min     upstream ########################                 3025
          0010     ########################                 3025
          0011     ########################                 3025
```

#### c7i.24xlarge · hotcold_1500, 256 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 753.2k | 1.0x | 1.2% | −0.0% | 80% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>10% CPU<br>9% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 1.35M | 1.8x | 0.6% | −0.3% | 81% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>10% Client:<br>&nbsp;&nbsp;ClientRead<br>9% CPU |
| 0011 | 1.60M | 2.1x | 0.5% | +0.1% | 75% Client:<br>&nbsp;&nbsp;ClientRead<br>24% CPU<br>2% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 144/23/307/1185/3217 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5501/5503 | 181/26/320/1181/3170 | 4000 | −18% | 0% | 2.4MB / 0 |
| 0011 | 5498/5504 | 279/47/392/1172/3071 | 4000 | −15% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ###################                          753.8k
         fifth 2   ###################                          751.8k  -0.3%
         fifth 3   ###################                          753.1k  -0.1%
         fifth 4   ###################                          754.5k  +0.1%
         fifth 5   ###################                          753.7k  -0.0%
0010     fifth 1   ##################################          1349.2k
         fifth 2   ##################################          1347.1k  -0.2%
         fifth 3   ##################################          1347.6k  -0.1%
         fifth 4   ##################################          1348.0k  -0.1%
         fifth 5   ##################################          1344.8k  -0.3%
0011     fifth 1   ########################################    1593.2k
         fifth 2   ########################################    1597.9k  +0.3%
         fifth 3   ########################################    1598.3k  +0.3%
         fifth 4   ########################################    1595.5k  +0.1%
         fifth 5   ########################################    1594.2k  +0.1%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        144
          0010     #                                        181
          0011     ##                                       279
1-10s     upstream                                          23
          0010                                              26
          0011                                              47
10s-1min  upstream ##                                       307
          0010     ###                                      320
          0011     ###                                      392
1-5min    upstream #########                                1185
          0010     #########                                1181
          0011     #########                                1172
>5min     upstream ##########################               3217
          0010     #########################                3170
          0011     #########################                3071
```

## c7i.48xlarge, 45 min per build, min/max reset every 5 s

Fleet `pgss-v7csb1g-long45-20261208T0115Z`.

### c7i.48xlarge, 192 vCPUs

#### c7i.48xlarge · hotcold_1500, 256 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 617.8k | 1.0x | 3.0% | +3.7% | 86% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>7% CPU<br>6% Client:<br>&nbsp;&nbsp;ClientRead |
| 0010 | 1.76M | 2.9x | 1.6% | +0.6% | 80% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>10% CPU<br>10% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 2.22M | 3.6x | 6.7% | +4.5% | 57% Client:<br>&nbsp;&nbsp;ClientRead<br>42% CPU |

*Eviction*

| build | allocated<br>avg/max | recency<br>&lt;1s/1-10s/10s-1m/<br>1-5m/&gt;5m | popular<br>kept | evictions<br>vs<br>upstream | back-<br>stop | text /<br>no-text |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream |  | 136/24/204/721/3785 | 4000 |  |  | 2.4MB / 0 |
| 0010 | 5501/5502 | 197/39/263/722/3649 | 4000 | −26% | 0% | 2.4MB / 0 |
| 0011 | 5501/5502 | 366/63/334/665/3590 | 4000 | −26% | 0% | 3.0MB<br>memory / 0 |

TPS over the run, by fifth (change from the first fifth):

```
upstream fifth 1   ###########                                  612.8k
         fifth 2   ###########                                  612.6k  -0.0%
         fifth 3   ###########                                  614.2k  +0.2%
         fifth 4   ###########                                  614.5k  +0.3%
         fifth 5   ###########                                  635.5k  +3.7%
0010     fifth 1   ##############################              1755.4k
         fifth 2   ##############################              1762.2k  +0.4%
         fifth 3   ##############################              1767.9k  +0.7%
         fifth 4   ##############################              1758.7k  +0.2%
         fifth 5   ##############################              1765.9k  +0.6%
0011     fifth 1   ######################################      2228.1k
         fifth 2   ###################################         2012.7k  -9.7%
         fifth 3   ######################################      2215.0k  -0.6%
         fifth 4   ########################################    2324.0k  +4.3%
         fifth 5   ########################################    2327.5k  +4.5%
```

Entries of the view by how long ago they were created (40 # = 5000):

```
<1s       upstream #                                        136
          0010     ##                                       197
          0011     ###                                      366
1-10s     upstream                                          24
          0010                                              39
          0011     #                                        63
10s-1min  upstream ##                                       204
          0010     ##                                       263
          0011     ###                                      334
1-5min    upstream ######                                   721
          0010     ######                                   722
          0011     #####                                    665
>5min     upstream ##############################           3785
          0010     #############################            3649
          0011     #############################            3590
```

## Builds back to back on one instance, with and without pg_stat_statements

#### c7i.24xlarge · hotcold_1500, 256 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | % of<br>no-pgss | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 772.5k | 1.0x | 42% | 1.2% | +0.5% | 81% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>10% CPU<br>8% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 1.68M | 2.2x | 92% | 0.6% | +0.7% | 74% Client:<br>&nbsp;&nbsp;ClientRead<br>24% CPU<br>2% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| no pgss | 1.83M |  | 100% | 0.9% | −2.0% | 78% Client:<br>&nbsp;&nbsp;ClientRead<br>22% CPU |

*Eviction*

| build | evictions<br>vs<br>upstream |
|:---:|:---:|
| upstream |  |
| 0011 | −14% |
| no pgss |  |

#### c7i.8xlarge · hotcold_1500, 256 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | % of<br>no-pgss | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 630.3k | 1.0x | 66% | 0.8% | +0.0% | 52% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>38% Client:<br>&nbsp;&nbsp;ClientRead<br>8% CPU |
| 0011 | 854.7k | 1.4x | 89% | 0.7% | +0.3% | 82% Client:<br>&nbsp;&nbsp;ClientRead<br>10% CPU<br>5% LWLock:<br>&nbsp;&nbsp;pg_stat_statements |
| no pgss | 957.7k |  | 100% | 0.7% | −0.0% | 91% Client:<br>&nbsp;&nbsp;ClientRead<br>9% CPU |

*Eviction*

| build | evictions<br>vs<br>upstream |
|:---:|:---:|
| upstream |  |
| 0011 | −15% |
| no pgss |  |

#### c7i.48xlarge · hotcold_1500, 256 clients

*Throughput*

| build | TPS | speedup<br>over<br>upstream | % of<br>no-pgss | CV | TPS<br>trend | top waits |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| upstream | 607.9k | 1.0x | 26% | 6.2% | +1.1% | 87% LWLock:<br>&nbsp;&nbsp;pg_stat_statements<br>7% CPU<br>6% Client:<br>&nbsp;&nbsp;ClientRead |
| 0011 | 2.42M | 4.0x | 102% | 0.8% | +0.3% | 56% Client:<br>&nbsp;&nbsp;ClientRead<br>44% CPU |
| no pgss | 2.38M |  | 100% | 4.1% | −0.9% | 58% Client:<br>&nbsp;&nbsp;ClientRead<br>42% CPU |

*Eviction*

| build | evictions<br>vs<br>upstream |
|:---:|:---:|
| upstream |  |
| 0011 | −26% |
| no pgss |  |

## Reruns of the points below 0.95x

Four points of this page have 0011 below 0.95x of upstream.  They were run again on separate instances of the same type, with the same builds and settings, `shared_buffers` = 1GB and min/max reset every 5 s, along with the client counts next to them.  Each row is one instance; the first is the run published above.  A difference between instances of the same type larger than the one between builds means the point is within the variance of the instances.

### c7i.large · hotcold_4000_1500, 256 clients (point below 0.95x)

| run | upstream | 0010 | 0011 | 0010<br>vs<br>upstream | 0011<br>vs<br>upstream |
|:---:|:---:|:---:|:---:|:---:|:---:|
| published | 36.1k | 33.2k | 32.6k | 0.92x | 0.90x |
| rerun a | 43.6k | 43.0k | 44.3k | 0.99x | 1.02x |
| rerun b | 35.4k | 35.3k | 34.7k | 1.00x | 0.98x |
| rerun c | 40.8k | 39.2k | 38.9k | 0.96x | 0.95x |

### c7i.large · hotcold_4000_1500, 512 clients (point below 0.95x)

| run | upstream | 0010 | 0011 | 0010<br>vs<br>upstream | 0011<br>vs<br>upstream |
|:---:|:---:|:---:|:---:|:---:|:---:|
| published | 25.9k | 25.6k | 23.9k | 0.99x | 0.92x |
| rerun a | 33.9k | 33.9k | 32.7k | 1.00x | 0.97x |
| rerun b | 27.9k | 28.4k | 26.0k | 1.02x | 0.93x |
| rerun c | 34.5k | 32.6k | 29.9k | 0.95x | 0.87x |

### c7i.8xlarge · select_only, 32 clients

| run | upstream | 0010 | 0011 | 0010<br>vs<br>upstream | 0011<br>vs<br>upstream |
|:---:|:---:|:---:|:---:|:---:|:---:|
| published | 1.25M | 1.26M | 1.27M | 1.01x | 1.02x |
| rerun a | 1.28M | 1.26M | 1.27M | 0.99x | 0.99x |
| rerun b | 1.37M | 1.38M | 1.39M | 1.01x | 1.02x |
| rerun c | 1.36M | 1.38M | 1.38M | 1.02x | 1.02x |

### c7i.8xlarge · select_only, 64 clients (point below 0.95x)

| run | upstream | 0010 | 0011 | 0010<br>vs<br>upstream | 0011<br>vs<br>upstream |
|:---:|:---:|:---:|:---:|:---:|:---:|
| published | 1.11M | 853.5k | 852.5k | 0.77x | 0.77x |
| rerun a | 1.14M | 872.5k | 872.7k | 0.76x | 0.76x |
| rerun b | 1.23M | 968.9k | 953.1k | 0.79x | 0.78x |
| rerun c | 1.21M | 917.3k | 927.9k | 0.76x | 0.76x |

This point is the same for core without pg_stat_statements, see [c7i.8xlarge select_only at 64 clients, against core without pg_stat_statements](#c7i8xlarge-select_only-at-64-clients-against-core-without-pg_stat_statements).

### c7i.8xlarge · select_only, 128 clients

| run | upstream | 0010 | 0011 | 0010<br>vs<br>upstream | 0011<br>vs<br>upstream |
|:---:|:---:|:---:|:---:|:---:|:---:|
| published | 894.4k | 1.07M | 1.06M | 1.20x | 1.18x |
| rerun a | 878.1k | 916.8k | 911.4k | 1.04x | 1.04x |
| rerun b | 984.0k | 1.03M | 1.03M | 1.05x | 1.04x |
| rerun c | 945.3k | 1.02M | 1.06M | 1.08x | 1.12x |

### c7i.48xlarge · select_only, 4 clients

| run | upstream | 0010 | 0011 | 0010<br>vs<br>upstream | 0011<br>vs<br>upstream |
|:---:|:---:|:---:|:---:|:---:|:---:|
| published | 107.1k | 113.7k | 102.2k | 1.06x | 0.95x |
| rerun a | 112.3k | 115.8k | 107.4k | 1.03x | 0.96x |
| rerun b | 113.3k | 103.4k | 115.5k | 0.91x | 1.02x |

### c7i.48xlarge · select_only, 8 clients (point below 0.95x)

| run | upstream | 0010 | 0011 | 0010<br>vs<br>upstream | 0011<br>vs<br>upstream |
|:---:|:---:|:---:|:---:|:---:|:---:|
| published | 231.8k | 211.5k | 210.1k | 0.91x | 0.91x |
| rerun a | 223.1k | 218.4k | 231.2k | 0.98x | 1.04x |
| rerun b | 221.0k | 222.3k | 219.4k | 1.01x | 0.99x |

### c7i.48xlarge · select_only, 16 clients

| run | upstream | 0010 | 0011 | 0010<br>vs<br>upstream | 0011<br>vs<br>upstream |
|:---:|:---:|:---:|:---:|:---:|:---:|
| published | 468.1k | 476.8k | 462.8k | 1.02x | 0.99x |
| rerun a | 458.8k | 459.0k | 461.7k | 1.00x | 1.01x |
| rerun b | 457.7k | 468.3k | 467.8k | 1.02x | 1.02x |

## c7i.8xlarge select_only at 64 clients, against core without pg_stat_statements

The reruns above show 0010 and 0011 at about 0.77x of upstream at this
point on every instance, while 32 clients is even and 128 clients favors
the patches.  To tell a cost of the patches from an effect of upstream
pg_stat_statements itself, core without pg_stat_statements, upstream, 0010
and 0011 were run back to back on one instance, select_only at scale 100,
64 clients, 5 min per build, min/max reset every 5 s, on two instances with
`shared_buffers` = 1GB as on this page and two with 4GB, where the data fits
in shared buffers.

| shared_buffers | instance | no pgss | upstream | 0010 | 0011 |
|:---:|:---:|:---:|:---:|:---:|:---:|
| 1GB | a | 880k (0.75x) | 1.17M | 892k (0.76x) | 915k (0.78x) |
| 1GB | b | 928k (0.81x) | 1.15M | 885k (0.77x) | 890k (0.77x) |
| 4GB | a | 1.29M (1.05x) | 1.23M | 1.24M (1.01x) | 1.25M (1.01x) |
| 4GB | b | 1.26M (1.02x) | 1.23M | 1.23M (1.00x) | 1.22M (0.99x) |

TPS, and in parentheses the speedup over upstream on the same instance.

| shared_buffers | build | BufferMapping waits | SpinDelay waits | interrupts/s | sys | idle |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| 1GB | no pgss | 4.0–7.9% | 0.4–0.9% | 181k–214k | 48–50% | 6.5–7.3% |
| 1GB | upstream | 1.8–2.3% | 3.4–3.7% | 21k–29k | 40% | 0.4–0.6% |
| 1GB | 0010 | 4.3–6.4% | 0.3–0.4% | 209k–218k | 49% | 7.5–7.7% |
| 1GB | 0011 | 5.2–5.5% | 0.6–1.2% | 201k–213k | 48–49% | 7.3–7.5% |
| 4GB | all | 0.0% | 0.0–0.7% | 10k | 40–41% | 0.0% |

Waits as a share of active backend samples, sys and idle as a share of CPU
time, over both instances.

With 1GB, core without pg_stat_statements is as far below upstream as 0010
and 0011, with the same waits, more on `BufferMapping` and almost none on
`SpinDelay`.  The select_only data, about 1.5GB, does not fit in 1GB, so
buffers are replaced under `BufferMapping`.  In upstream, the spinlock of the
pg_stat_statements entry, taken by every execution of the few statements of
the workload, slows the backends enough to avoid a convoy on
`BufferMapping`, whose waiters sleep, so more CPU is idle and more
interrupts wake them.  With 4GB, the data fits, `BufferMapping` is not
contended, and the four builds are within 5% of each other.

Three results show that the point is an effect of upstream
pg_stat_statements on this workload, not a cost of the patches.

1. Core without pg_stat_statements runs none of the code of the patches, and
   none of pg_stat_statements, yet it is 0.75x to 0.81x of upstream, as low
   as 0010 and 0011.  Upstream is faster than core without the extension,
   so upstream is the outlier, not the patches.
2. Core without pg_stat_statements, 0010 and 0011 have the same waits and
   the same CPU use, more `BufferMapping` waits, about 200k interrupts/s,
   48 to 50% sys and 7% idle, against 2% `BufferMapping`, 3.5% `SpinDelay`,
   25k interrupts/s and under 1% idle for upstream.  What sets the three apart
   from upstream is the missing `SpinDelay`, the spinning on the entry of
   upstream pg_stat_statements, not anything the patches add.
3. With 4GB, nothing contends, and 0010 and 0011 are within 1% of upstream,
   0.99x to 1.01x, so the patches cost nothing measurable per execution of
   this workload once the convoy is gone.

The runs are `pgss-v7c64-sb1gb-a`, `-sb1gb-b`, `-sb4gb-a` and `-sb4gb-b`
(`-20261208T1521Z-a1`), with wait samples, vmstat and a perf profile of each
build in their archives.

## Small instances with pgbench on separate cores

On c7i.large and c7i.2xlarge, pgbench runs on the same vCPUs as the server, and at many clients it takes a large share of them.  A build that is a little slower then also loses CPU to pgbench, so the points of these instances close to or below upstream were run again without that contention.  Each ran on a c7i.4xlarge with the server pinned with `taskset` to 1 core (2 vCPUs, as c7i.large) or 4 cores (8 vCPUs, as c7i.2xlarge), both hyperthreads of each, and pgbench pinned to the remaining cores.  pgbench still connects over loopback TCP, as before.  The builds and settings are the published ones, `shared_buffers` = 1GB, min/max reset every 5 s, 5 min per point, and upstream ran first and again last, to show the drift over the run.

The ratios divide by the mean of the two upstream runs.  Server busy is the busy share of the server's vCPUs during the upstream point, from /proc/stat; it shows whether the server is saturated once pgbench is off its CPUs.

### c7i.large (1 core, 2 vCPUs) · hotcold_4000_1500

Server on vCPUs 0,8, pgbench on 1,2,3,4,5,6,7,9,10,11,12,13,14,15.

| clients | published<br>0010<br>vs<br>upstream | published<br>0011<br>vs<br>upstream | upstream | upstream<br>again | 0010 | 0011 | 0010<br>vs<br>upstream | 0011<br>vs<br>upstream | server<br>busy | pgbench<br>busy |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| 16 | 0.94x | 0.96x | 65.8k | 67.3k | 65.3k | 69.3k | 0.98x | 1.04x | 98% | 4% |
| 32 | 0.97x | 0.98x | 58.6k | 60.3k | 59.7k | 59.3k | 1.00x | 1.00x | 100% | 5% |
| 64 | 0.96x | 0.98x | 57.6k | 57.8k | 57.2k | 57.0k | 0.99x | 0.99x | 100% | 5% |
| 128 | 0.97x | 0.99x | 56.0k | 58.7k | 56.1k | 57.1k | 0.98x | 1.00x | 100% | 5% |
| 256 | 0.92x | 0.90x | 49.5k | 57.7k | 55.8k | 56.4k | 1.04x | 1.05x | 100% | 5% |
| 512 | 0.99x | 0.92x | 34.9k | 49.7k | 54.5k | 49.2k | 1.29x | 1.16x | 100% | 4% |

### c7i.large (1 core, 2 vCPUs) · hotcold_4000_100m

Server on vCPUs 0,8, pgbench on 1,2,3,4,5,6,7,9,10,11,12,13,14,15.

| clients | published<br>0010<br>vs<br>upstream | published<br>0011<br>vs<br>upstream | upstream | upstream<br>again | 0010 | 0011 | 0010<br>vs<br>upstream | 0011<br>vs<br>upstream | server<br>busy | pgbench<br>busy |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| 16 | 0.95x | 0.98x | 63.6k | 61.0k | 59.5k | 62.2k | 0.96x | 1.00x | 98% | 4% |
| 32 | 0.96x | 0.98x | 57.8k | 54.8k | 53.5k | 54.3k | 0.95x | 0.96x | 99% | 4% |
| 64 | 0.97x | 0.99x | 55.3k | 52.9k | 51.4k | 52.4k | 0.95x | 0.97x | 99% | 5% |
| 128 | 0.96x | 0.98x | 53.6k | 53.0k | 50.8k | 52.0k | 0.95x | 0.98x | 99% | 5% |
| 256 | 0.97x | 0.97x | 48.7k | 52.7k | 48.7k | 50.8k | 0.96x | 1.00x | 100% | 5% |
| 512 | 1.08x | 1.05x | 41.4k | 44.7k | 46.1k | 47.5k | 1.07x | 1.10x | 100% | 5% |

### c7i.2xlarge (4 cores, 8 vCPUs) · hotcold_4000_100m

Server on vCPUs 0,1,2,3,8,9,10,11, pgbench on 4,5,6,7,12,13,14,15.

| clients | published<br>0010<br>vs<br>upstream | published<br>0011<br>vs<br>upstream | upstream | upstream<br>again | 0010 | 0011 | 0010<br>vs<br>upstream | 0011<br>vs<br>upstream | server<br>busy | pgbench<br>busy |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| 1 | 0.97x | 0.97x | 31.4k | 31.2k | 31.1k | 32.0k | 0.99x | 1.02x | 8% | 3% |
| 64 | 0.96x | 1.05x | 237.0k | 229.9k | 246.5k | 260.0k | 1.06x | 1.11x | 93% | 36% |
