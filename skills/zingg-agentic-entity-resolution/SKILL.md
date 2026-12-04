---
name: zingg-agentic-entity-resolution
description: Agentic entity resolution with open-source Zingg. Deduplicate and link records in a single CSV, TSV or Parquet file with open-source Zingg (entity resolution, record linkage, fuzzy matching, master data, identity resolution). Runs Zingg in Docker end to end - profile the file, write the JSON config, label training pairs, train, match, and report duplicate clusters. Use when the user asks to find duplicate customers, contacts, people, companies or products, merge near-identical rows, dedupe a spreadsheet or export, or run Zingg on a file. Not for exact-key joins, SQL dedupe on a clean unique id, or multi-source Databricks/Snowflake pipelines.
---

# Zingg entity resolution on one file

Take one tabular file, find rows that describe the same real-world entity, and write a cluster id for every row. Zingg Community 0.x, run from its Docker image. The source file is never edited.

## Before you start

Ask for or confirm, in one message: the file path, what an entity is (person, company, product), which columns identify it, and any match rules ("same person if..."). If the user gave rules, use them for every label. If not, propose short rules and continue.

If the user forbids reading Zingg source code, learn only from docs.zingg.ai and the GitHub README.

## Workflow

Make a fresh run folder (e.g. `zingg_run/`) holding `data/`, `config.json`, `logs/`, `models/`, `output/`. Copy the input unchanged into `data/`. Mount that folder at `/work` in every Docker command.

1. **Set up Docker.** Use the newest `zingg/zingg:<version>` tag from Docker Hub. `docker pull zingg/zingg` fails if no `latest` tag exists; a local alias is fine: `docker tag zingg/zingg:<version> zingg/zingg:latest`. Run phases as
   `docker run --rm -v "$PWD":/work zingg/zingg:<version> ./scripts/zingg.sh --phase <phase> --conf /work/config.json`.
2. **Profile with read-only commands** (`gzcat` on macOS, `zcat` on Linux; `head`, `awk`, `sort | uniq -c`). Report: row count, header or not, delimiter, blank rate per column, formats of date columns, most common values of name columns, near-empty rows, parse problems (quotes, ragged rows). Do not save a profiling script and do not clean the data.
3. **Write `config.json`** from `references/config-template.json`. One `fieldDefinition` per column, chosen from the table below. Set the input pipe explicitly: `format`, `props.location`, `props.header`, and a `schema` string naming every column in file order. Zingg maps columns by position, so a header-name mismatch only logs a warning.
4. **Log each choice** (field type, partitions, sample size) with the reason and doc link in `DECISIONS.md`.
5. **findTrainingData, then label, repeated.** See Labelling.
6. **train**, then **match** on all rows.
7. **Check and report.** See Report.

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

* `numPartitions`: about 20-30 times the CPU cores given to Docker (`docker info` shows them). Tiny files need far fewer.
* `labelDataSampleSize`: allowed range 0.0001-0.1. Use the high end for files under a few hundred thousand rows, because a row's partner only reaches the sample by chance. Lower it for millions of rows.
* `modelId`, `zinggDir: /work/models`, output location `/work/output`.
* `collectMetrics: false` turns telemetry off.

## Labelling

The label phase is interactive. To run it without typing into the container, drive it through a named pipe and keep a log:

```
mkfifo logs/labelin
docker run -i --rm -v "$PWD":/work zingg/zingg:<version> ./scripts/zingg.sh --phase label --conf /work/config.json --showConcise=true <> logs/labelin 2>&1 | tee logs/label_1.log
```

Run that where the user can watch it: a visible terminal tab if your tool has one (give the user its link before the first pair), otherwise tell them to run `tail -f logs/label_1.log`. Read each pair from the log, judge it by the match rules, and answer with `echo <code> > logs/labelin`. Codes: 0 no match, 1 match, 2 not sure, 9 exit. Confirm the codes from the labeller's own prompt.

* A first findTrainingData round often returns no real matches, because there is no model yet. Label what you get, run findTrainingData again with the same settings, then label again.
* Aim for 30-40 matching pairs; stop earlier if the user says so, and say it was fewer.
* A name shared with differing date of birth, id number and address is "no match". Name agreement alone never carries a match.
* Do not label two rows a match just because one strong field agrees (same national id, same email) while other identity fields clearly differ. That teaches Zingg to over-merge and produces large clusters.
* Do not use row id values to decide a label unless the user says they are meaningful.
* Stop only your own container (`docker stop <id>`), never every running container.

## Report

Write `REPORT.md` and show it in chat. Count with read-only commands on `output/*.csv` (columns `z_cluster`, `z_minScore`, `z_maxScore` are appended):

* rows in, clusters, clusters with 2 or more records, records inside those clusters, cluster-size distribution
* 5 example clusters and the largest cluster, shown as rows
* label counts (match / no match / not sure)
* time per phase, the final config, and every change made during the run

Review the largest cluster by eye. If it joins people or companies who clearly differ, say it looks over-merged and name the likely cause (labels, a field type, a missing `NULL_OR_BLANK`). Offer more label rounds and a retrain rather than hiding it.

## Rules

* Never modify, clean, filter or split the source file, and write no script that does. Handle data problems with Zingg settings and labels only.
* Keep every file you create inside the run folder. If it already exists, stop and ask.
* Use Community features only. Enterprise features need a licence.
* Report a failed or stalled phase to the user with the last log lines instead of retrying silently.
