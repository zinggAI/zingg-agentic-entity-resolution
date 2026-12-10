---
name: zingg-agentic-entity-resolution
description: Agentic entity resolution with open-source Zingg. Deduplicate records from any source Zingg can read - CSV, TSV, Parquet, Avro or JSON files, S3, GCS or Azure storage, Postgres, MySQL, SQL Server or Oracle, Snowflake, BigQuery, Databricks, MongoDB (entity resolution, record linkage, fuzzy matching, master data, identity resolution). Runs Zingg in Docker end to end - connect the source, profile, write the JSON config, label training pairs, train, match, report duplicate clusters. Use when the user asks to find duplicate customers, contacts, people, companies or products, dedupe a table, export or file, or run Zingg on their data. Not for exact-key joins, SQL dedupe on a clean unique id, or linking two datasets.
---

# Zingg entity resolution on one data source

Take one data source (a file, a bucket path, a database or warehouse table), find rows that describe the same real-world entity, and write a cluster id for every row. Zingg Community 0.x, run from its Docker image. The source is read, never changed.

This skill only holds the workflow. Zingg's configs, settings and connector details already exist in Zingg's own repo and docs, so read them there instead of working from memory:

* **Docs:** https://docs.zingg.ai/zingg/llms.txt is the index. Add `.md` to any page URL for Markdown. The same pages are in the `docs/` folder of https://github.com/zinggAI/zingg.
* **Example configs and properties file:** the `examples/` and `config/` folders of that repo. The Docker image ships the same files under `/zingg-<version>/`.

## Before you start

Ask for or confirm, in one message:

* **Source:** where the data is (file path, bucket URL, database or warehouse and table), its format, and how to authenticate.
* **Entity:** what a row is (person, company, product), which columns identify it, and any match rules ("same person if..."). If the user gave rules, use them for every label. If not, propose short rules and continue.
* **Output:** which format they want the results in (for example CSV, Parquet, JSON, Avro, or a table in a database, warehouse or bucket) and where it should go. Do not pick for them. If they have no preference, suggest a local CSV and say that is what you will use.

In the same message, tell the user that Zingg runs locally but you, the model, will read some records: common values while profiling, every pair while labelling, and example clusters in the report. If the data is sensitive, offer to work on a sample or masked copy instead.

If the user forbids reading Zingg source code, learn only from docs.zingg.ai and the GitHub README.

## Workflow

Make a fresh run folder (e.g. `zingg_run/`) holding `config.json`, `logs/`, `models/`, `output/`, and `data/` and `jars/` when needed. Mount it at `/work` in every Docker command.

1. **Set up Docker.** Check that `docker info` works. If Docker is not installed or not running, stop and tell the user; do not install system software without asking. Pull the Zingg image yourself with `docker pull zingg/zingg`, following the [Quick Start (Docker)](https://docs.zingg.ai/zingg/running-zingg/quick-start-docker) page. Then find the version it holds (`docker run --rm --entrypoint sh zingg/zingg -c 'ls -d /zingg-*'`) and note it in `DECISIONS.md`, because the config and example paths below use `/zingg-<version>/`. `latest` moves, so use the pinned `zingg/zingg:<version>` tag in every command from here on. Run phases as
   `docker run --rm -v "$PWD":/work zingg/zingg:<version> ./scripts/zingg.sh --phase <phase> --conf /work/config.json`.
2. **Connect the source.** See Data sources.
3. **Profile with read-only access.** Report: row count, column names and types, blank rate per column, formats of date columns, most common values of name columns, near-empty rows, parse problems (quotes, ragged rows). For files use `head`, `awk`, `sort | uniq -c` (`gzcat` on macOS, `zcat` on Linux). For databases use read-only queries (`SELECT count(*)`, `GROUP BY`, `LIMIT`) through the user's own client. If there is no client, ask for a small sample export and say the profile comes from the sample. Do not save a profiling script and do not clean the data.
4. **Write `config.json` from Zingg's own example.** Do not write one from scratch. Copy the closest example out of the image, then edit it:
   `docker run --rm --entrypoint cat zingg/zingg:<version> /zingg-<version>/examples/<example>/config.json > config.json`
   Use `ls /zingg-<version>/examples` in the image to pick (people records: `febrl` or `febrl120k`; products: `amazon-google`). Then set `fieldDefinition`, the `data` pipe, the `output` pipe, `modelId`, `zinggDir` and the performance settings from the docs: [field definition and match types](https://docs.zingg.ai/zingg/zingg-concepts/zingg-configuration/field-definition/match-types), [configure Zingg](https://docs.zingg.ai/zingg/running-zingg/configure-zingg). The example's paths point inside the image, so change them to `/work/...`. Set `header` to match your file (the examples use `false`; check the file's first line).
5. **Log each choice** (source, output format, every match type, partitions, sample size) in `DECISIONS.md` with the reason and the docs page it came from. Leave credentials out.
6. **findTrainingData, then label, repeated.** See Labelling.
7. **train**, then **match** on all rows.
8. **Check and report.** See Report.

## Data sources

Zingg reads any source that has a Spark connector. Start at [Pipes and data connections](https://docs.zingg.ai/zingg/connect-your-data/pipes-and-data-connections), which lists every source with its format string and links to the page for it (files, cloud storage, relational databases, cloud warehouses, NoSQL). Take the pipe, the required props and the prerequisites from that page, not from memory. Doc pages can be incomplete or disagree on edition (for example Delta, Redshift, Azure Blob, XLSX). When they do, tell the user instead of guessing.

* **Local files.** Copy the input unchanged into `data/` and point the pipe at `/work/data/<file>`. For CSV set `header` and an explicit `schema`.
* **Remote files and tables.** Read in place. Do not copy remote data to the local machine unless the user asks, and tell them if a full table scan may be large or cost compute or egress.
* **Typed sources** (Parquet, Avro, JSON, JDBC, warehouses). The source supplies column names. Use its real names in `fieldName` and `fields`.
* **JARs and Spark properties.** Many connectors need driver JARs. Copy Zingg's own properties file out of the image (`/zingg-<version>/config/zingg.conf`), set `spark.jars` in it (the file has the commented line and the BigQuery property), put the JARs in `jars/`, and add `--properties-file /work/zingg.conf` to every command. Tell the user which JARs you will download and from where, use only the vendor's or Maven's official location, and check that versions in the docs match the Spark and Hadoop inside the image.
* **Reaching the source from Docker.** A database on the user's machine is `host.docker.internal`, not `localhost`. Cloud credentials go in with `-e NAME` (value taken from the host environment), and key files are mounted read-only (`-v /path/key.json:/secrets/key.json:ro`).
* **Not supported by Zingg** (Google Sheets, REST APIs, SaaS apps, Excel). Ask the user to export an unchanged copy as CSV or Parquet, or land it in a supported store. Do not reshape the data on the way.

### Credentials and safety

* Never ask the user to paste a password, token or key into chat. They set environment variables or put the secret in the file themselves.
* Keep `config.template.json` with `${NAME}` placeholders, and create `config.json` from it with values from the environment. Run folders that hold a filled config get a `.gitignore` for it and `chmod 600`.
* Never print a filled config, a connection URL with a password, or an environment value in chat, `DECISIONS.md` or `REPORT.md`. Show secrets as `********`.
* Ask for a read-only database user where possible. Run no DDL or DML on the source.
* Writing results to a remote table or bucket changes the user's systems. Do it only after they confirm the exact target, write to a new table or path, and never to the source. Watch for `"mode": "Append"` in output pipes: it adds to an existing target.

## Labelling

The label phase is interactive. To run it without typing into the container, drive it through a named pipe and keep a log:

```
mkfifo logs/labelin
docker run -i --rm -v "$PWD":/work zingg/zingg:<version> ./scripts/zingg.sh --phase label --conf /work/config.json --showConcise=true <> logs/labelin 2>&1 | tee logs/label_1.log
```

Add the same `-e`, `-v` and `--properties-file` options you use for the other phases. Run that where the user can watch it: a visible terminal tab if your tool has one (give the user its link before the first pair), otherwise tell them to run `tail -f logs/label_1.log`. Read each pair from the log, judge it by the match rules, and answer with `echo <code> > logs/labelin`, using the codes the labeller prompt prints (see [Label training pairs](https://docs.zingg.ai/zingg/running-zingg/create-training-data/label-training-pairs)).

* A first findTrainingData round often returns no real matches, because there is no model yet. Label what you get, run findTrainingData again with the same settings, then label again.
* After each answer, poll the log until the `Current labelling round` counter goes up, then read the new pair (macOS has no `timeout`; use a `for i in $(seq 1 60)` loop with `sleep 1`).
* Aim for the number of matching pairs the docs recommend. Stop earlier only if the user says so, and state the count you stopped at in the report: too few matches under-trains the model and shows up as over-merged clusters.
* A name shared with differing date of birth, id number and address is "no match". Name agreement alone never carries a match.
* Do not label two rows a match just because one strong field agrees (same national id, same email) while other identity fields clearly differ. That teaches Zingg to over-merge and produces large clusters.
* Do not use row id values to decide a label unless the user says they are meaningful.
* Labelled pairs show real records. They are sent to you, the model, and are visible in the terminal and logs. For a database or warehouse source, remind the user of both.
* Stop only your own container (`docker stop <id>`), never every running container.

## Report

Write `REPORT.md` and show it in chat. Count with read-only commands on the output (for a local CSV: `output/*.csv`; Zingg adds `z_minScore`, `z_maxScore` and `z_cluster` as the first columns and writes one file per partition, each with its own header row). For another output format, read it back the way that format allows:

* rows in, clusters, clusters with 2 or more records, records inside those clusters, cluster-size distribution
* 5 example clusters and the largest cluster, shown as rows
* label counts (match / no match / not sure), with a note that you labelled the pairs yourself and the user should spot-check a sample in `logs/` before using the results
* the output format and location, time per phase, the final config with credentials redacted, and every change made during the run

Review the largest cluster by eye; a `z_minScore` near 0 in a cluster marks a weak link, so check those first. If it joins people or companies who clearly differ, say it looks over-merged and name the likely cause (labels, a field type, a missing `NULL_OR_BLANK`). Offer more label rounds and a retrain rather than hiding it.

## Rules

* Never modify, clean, filter or split the source, and write no script that does. Handle data problems with Zingg settings and labels only.
* Do not recreate anything Zingg already ships (configs, properties files, connector snippets, match type lists). Reference it or copy it out of the image or repo at run time.
* Keep every file you create inside the run folder. If it already exists, stop and ask.
* Use Community features only. Enterprise features need a licence.
* Only a local CSV has been run end to end with this skill. For any other source or output format, say so, follow the docs page, and report the exact error if a phase fails.
* Report a failed or stalled phase to the user with the last log lines instead of retrying silently.
