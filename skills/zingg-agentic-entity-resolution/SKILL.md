---
name: zingg-agentic-entity-resolution
description: Agentic entity resolution with open-source Zingg. Deduplicate records from any source Zingg can read - CSV, TSV, Parquet, Avro or JSON files, S3, GCS or Azure storage, Postgres, MySQL, SQL Server or Oracle, Snowflake, BigQuery, Databricks, MongoDB (entity resolution, record linkage, fuzzy matching, master data, identity resolution). Runs Zingg in Docker end to end - connect the source, profile, write the JSON config, label training pairs, train, match, report duplicate clusters. Use when the user asks to find duplicate customers, contacts, people, companies or products, dedupe a table, export or file, or run Zingg on their data. Not for exact-key joins, SQL dedupe on a clean unique id, or linking two datasets.
---

# Zingg entity resolution on one data source

Take one data source (a file, a bucket path, a database or warehouse table), find rows that describe the same real-world entity, and write a cluster id for every row. Zingg Community 0.x, run from its Docker image. The source is read, never changed.

## Before you start

Ask for or confirm, in one message:

* **Source:** where the data is (file path, bucket URL, database or warehouse and table), its format, and how to authenticate.
* **Entity:** what a row is (person, company, product), which columns identify it, and any match rules ("same person if..."). If the user gave rules, use them for every label. If not, propose short rules and continue.
* **Output:** results go to a local CSV by default. Say so, and ask only if they want them somewhere else.

If the user forbids reading Zingg source code, learn only from docs.zingg.ai and the GitHub README.

## Workflow

Make a fresh run folder (e.g. `zingg_run/`) holding `config.json`, `logs/`, `models/`, `output/`, and `data/` and `jars/` when needed. Mount it at `/work` in every Docker command.

1. **Set up Docker.** Use the newest `zingg/zingg:<version>` tag from Docker Hub. `docker pull zingg/zingg` fails if no `latest` tag exists; a local alias is fine: `docker tag zingg/zingg:<version> zingg/zingg:latest`. Run phases as
   `docker run --rm -v "$PWD":/work zingg/zingg:<version> ./scripts/zingg.sh --phase <phase> --conf /work/config.json`.
2. **Connect the source.** See Data sources.
3. **Profile with read-only access.** Report: row count, column names and types, blank rate per column, formats of date columns, most common values of name columns, near-empty rows, parse problems (quotes, ragged rows). For files use `head`, `awk`, `sort | uniq -c` (`gzcat` on macOS, `zcat` on Linux). For databases use read-only queries (`SELECT count(*)`, `GROUP BY`, `LIMIT`) through the user's own client. If there is no client, ask for a small sample export and say the profile comes from the sample. Do not save a profiling script and do not clean the data.
4. **Write `config.json`** from `references/config-template.json`. One `fieldDefinition` per column, chosen from Match types below. The `data` pipe comes from Data sources.
5. **Log each choice** (source, field types, partitions, sample size) with the reason and doc link in `DECISIONS.md`. Leave credentials out.
6. **findTrainingData, then label, repeated.** See Labelling.
7. **train**, then **match** on all rows.
8. **Check and report.** See Report.

## Data sources

Zingg reads any source that has a Spark connector. `references/source-pipes.md` has the format string, key props, prerequisites and a JSON snippet for each documented source. Pick the connector there, then read that source's page on docs.zingg.ai (add `.md` to the URL; the index is `https://docs.zingg.ai/zingg/llms.txt`) before writing the pipe.

* **Local files.** Copy the input unchanged into `data/` and point `props.location` at `/work/data/<file>`. For CSV give `header` and an explicit `schema`. Zingg maps CSV columns by position, so a header-name mismatch only logs a warning.
* **Remote files and tables.** Read in place. Do not copy remote data to the local machine unless the user asks, and tell them if a full table scan may be large or cost compute or egress.
* **Typed sources** (Parquet, Avro, JSON, JDBC, warehouses). The source supplies column names. Use its real names in `fieldName` and `fields`.
* **JARs.** Many connectors need driver JARs. Put them in `jars/`, write a `zingg.conf` with `spark.jars=...`, and add `--properties-file /work/zingg.conf` to every command. Tell the user which JARs you will download and from where, and use only the vendor's or Maven's official location.
* **Reaching the source from Docker.** A database on the user's machine is `host.docker.internal`, not `localhost`. Cloud credentials go in with `-e NAME` (value taken from the host environment), and key files are mounted read-only (`-v /path/key.json:/secrets/key.json:ro`).
* **Not supported by Zingg** (Google Sheets, REST APIs, SaaS apps, Excel). Ask the user to export an unchanged copy as CSV or Parquet, or land it in a supported store. Do not reshape the data on the way.

### Credentials and safety

* Never ask the user to paste a password, token or key into chat. They set environment variables or put the secret in the file themselves.
* Keep `config.template.json` with `${NAME}` placeholders, and create `config.json` from it with values from the environment. Run folders that hold a filled config get a `.gitignore` for it and `chmod 600`.
* Never print a filled config, a connection URL with a password, or an environment value in chat, `DECISIONS.md` or `REPORT.md`. Show secrets as `********`.
* Ask for a read-only database user where possible. Run no DDL or DML on the source.
* Writing results to a remote table or bucket changes the user's systems. Do it only after they confirm the exact target, write to a new table or path, and never to the source. Watch for `"mode": "Append"` in output pipes: it adds to an existing target.

## Match types

| Column holds | matchType |
|---|---|
| Record id, row number, anything that must never be compared | `DONT_USE` |
| Names, street, city, company, product text with typos | `FUZZY` |
| Street number, quantity, amounts | `NUMERIC` |
| Email | `EMAIL` |
| Postal codes | `PINCODE` (only for formats the docs list) |
| Codes that must match exactly | `EXACT` (turns one typo into a non-match, use sparingly) |
| Long free text | `TEXT` |

Add `,NULL_OR_BLANK` (for example `FUZZY,NULL_OR_BLANK`) on any column that is blank in more than a few percent of rows. Without it Zingg treats blank as matching anything. Skip it on columns that are never blank. Check the match-types page in the docs before using a type not listed here, and avoid `*_OPTIMISED` types (Enterprise).

## Performance settings

* `numPartitions`: about 20-30 times the CPU cores given to Docker (`docker info` shows them). Tiny inputs need far fewer.
* `labelDataSampleSize`: allowed range 0.0001-0.1. Use the high end for inputs under a few hundred thousand rows, because a row's partner only reaches the sample by chance. Lower it for millions of rows.
* `modelId`, `zinggDir: /work/models`, output location `/work/output`.
* `collectMetrics: false` turns telemetry off.

## Labelling

The label phase is interactive. To run it without typing into the container, drive it through a named pipe and keep a log:

```
mkfifo logs/labelin
docker run -i --rm -v "$PWD":/work zingg/zingg:<version> ./scripts/zingg.sh --phase label --conf /work/config.json --showConcise=true <> logs/labelin 2>&1 | tee logs/label_1.log
```

Add the same `-e`, `-v` and `--properties-file` options you use for the other phases. Run that where the user can watch it: a visible terminal tab if your tool has one (give the user its link before the first pair), otherwise tell them to run `tail -f logs/label_1.log`. Read each pair from the log, judge it by the match rules, and answer with `echo <code> > logs/labelin`. Codes: 0 no match, 1 match, 2 not sure, 9 exit. Confirm the codes from the labeller's own prompt.

* A first findTrainingData round often returns no real matches, because there is no model yet. Label what you get, run findTrainingData again with the same settings, then label again.
* Aim for 30-40 matching pairs; stop earlier if the user says so, and say it was fewer.
* A name shared with differing date of birth, id number and address is "no match". Name agreement alone never carries a match.
* Do not label two rows a match just because one strong field agrees (same national id, same email) while other identity fields clearly differ. That teaches Zingg to over-merge and produces large clusters.
* Do not use row id values to decide a label unless the user says they are meaningful.
* Labelled pairs show real records. For a database or warehouse source, remind the user that the pairs are visible in the terminal and logs.
* Stop only your own container (`docker stop <id>`), never every running container.

## Report

Write `REPORT.md` and show it in chat. Count with read-only commands on the output (local CSV: `output/*.csv`; columns `z_cluster`, `z_minScore`, `z_maxScore` are appended):

* rows in, clusters, clusters with 2 or more records, records inside those clusters, cluster-size distribution
* 5 example clusters and the largest cluster, shown as rows
* label counts (match / no match / not sure)
* time per phase, the final config with credentials redacted, and every change made during the run

Review the largest cluster by eye. If it joins people or companies who clearly differ, say it looks over-merged and name the likely cause (labels, a field type, a missing `NULL_OR_BLANK`). Offer more label rounds and a retrain rather than hiding it.

## Rules

* Never modify, clean, filter or split the source, and write no script that does. Handle data problems with Zingg settings and labels only.
* Keep every file you create inside the run folder. If it already exists, stop and ask.
* Use Community features only. Enterprise features need a licence.
* Only local CSV has been run end to end with this skill. For any other source, say so, follow the docs page, and report the exact error if a phase fails.
* Report a failed or stalled phase to the user with the last log lines instead of retrying silently.
