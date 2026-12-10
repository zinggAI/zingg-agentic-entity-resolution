# zingg-agentic-entity-resolution

Repository: https://github.com/zinggAI/zingg-agentic-entity-resolution

Agentic entity resolution with [Zingg](https://github.com/zinggAI/zingg) for AI coding agents. One skill, packaged for Claude Code, Codex, Gemini CLI, Grok and other agents that read `SKILL.md` or `AGENTS.md`.

Point your agent at a data source and ask for the duplicates. The source can be a file (CSV, TSV, Parquet, Avro, JSON), cloud storage (S3, GCS, Azure, Fabric), a database (PostgreSQL, MySQL, SQL Server, Oracle and other JDBC databases), a warehouse (Snowflake, BigQuery, Databricks, Exasol) or MongoDB. The agent connects to it, profiles the data, writes the Zingg config, labels training pairs, trains, matches, and reports the duplicate clusters.

Useful for: deduplicating a customer or contact table or export, record linkage, fuzzy matching, master data cleanup, identity resolution.

Docs: [Agentic Entity Resolution](https://docs.zingg.ai/zingg/running-zingg/agentic-entity-resolution) in the Zingg documentation.

## Watch the demo

[![Zingg agentic entity resolution demo on YouTube](https://img.youtube.com/vi/aGpHjPcFfHw/hqdefault.jpg)](https://www.youtube.com/watch?v=aGpHjPcFfHw)

Video: https://www.youtube.com/watch?v=aGpHjPcFfHw

## What it does

1. Sets up the Zingg Docker image.
2. Connects the source with the Zingg pipe for that format, including driver JARs and credentials from the environment.
3. Profiles the data with read-only access (blank rates, formats, common values, parse problems).
4. Writes `config.json`, starting from Zingg's own example config (the `examples/` folder of [zinggAI/zingg](https://github.com/zinggAI/zingg), also shipped in the Docker image), with a match type per column and performance settings chosen from the docs.
5. Runs `findTrainingData` and `label`, driving the interactive labeller through a named pipe so you can watch it in a terminal.
6. Runs `train` and `match` on all rows.
7. Writes `REPORT.md`: cluster counts, example clusters, the largest cluster, label counts, phase timings, final config with credentials redacted.

The source is read, never changed. The agent asks which output format and destination you want (CSV, Parquet, a table, a bucket) and writes to a remote target only after you confirm it. Every setting is logged with its reason in `DECISIONS.md`.

## Supported sources

The skill follows Zingg's own connector docs for [files](https://docs.zingg.ai/zingg/connect-your-data/connect-file-formats), [cloud storage](https://docs.zingg.ai/zingg/connect-your-data/connect-cloud-storage), [relational databases](https://docs.zingg.ai/zingg/connect-your-data/connect-relational-databases), [cloud warehouses](https://docs.zingg.ai/zingg/connect-your-data/connect-cloud-warehouses) and [NoSQL databases](https://docs.zingg.ai/zingg/connect-your-data/connect-nosql-databases). Nothing from those pages is copied into this repo: the agent reads the pipe and prerequisites for your source from them at run time.

Sources Zingg does not read directly (Google Sheets, REST APIs, SaaS apps) need an unchanged export to CSV or Parquet first.

## Requirements

* An AI coding agent that can run shell commands (see Install)
* Docker installed and running. The agent pulls the Zingg image itself.
* For databases, warehouses and cloud storage: network access and credentials. Use a read-only user where you can, and set secrets as environment variables. Never paste them into chat.
* Zingg runs on your machine, but the agent's model sees some of your records: common values while profiling, every pair while labelling, and example clusters in the report. They go to whoever hosts that model. For sensitive data, use a sample or masked copy, or a model deployment you are allowed to send that data to.

## Install

The skill itself is the folder `skills/zingg-agentic-entity-resolution/`. Every agent below reads the same `SKILL.md`. Paths come from each tool's current docs and may change, so check them if an install does not show up.

### Quick install

One command installs the skill for every supported agent it finds on your machine (Claude Code, Codex, Gemini CLI, Grok):

```
curl -fsSL https://github.com/zinggAI/zingg-agentic-entity-resolution/releases/latest/download/install.sh | sh
```

Add options after `sh -s --`, for example `curl -fsSL https://github.com/zinggAI/zingg-agentic-entity-resolution/releases/latest/download/install.sh | sh -s -- --agent codex --project`. `--agent` takes `claude`, `codex`, `gemini` or `grok` (comma-separated), `--project` installs into the current folder instead of your home folder, and `--version v0.1.1` pins a release. The installer checks the download against `SHA256SUMS`.

### Downloads

Every [release](https://github.com/zinggAI/zingg-agentic-entity-resolution/releases) has these files. The links below always point to the latest one.

| File | Use it for |
|---|---|
| [`zingg-agentic-entity-resolution.zip`](https://github.com/zinggAI/zingg-agentic-entity-resolution/releases/latest/download/zingg-agentic-entity-resolution.zip) | The skill folder. Upload it to claude.ai or Claude Desktop, or unzip it into any agent's skills folder. |
| [`zingg-agentic-entity-resolution-project.zip`](https://github.com/zinggAI/zingg-agentic-entity-resolution/releases/latest/download/zingg-agentic-entity-resolution-project.zip) | `AGENTS.md` and `skills/`. Unzip at the root of a project for Codex, Cursor, Grok and other `AGENTS.md` agents. |
| [`SKILL.md`](https://github.com/zinggAI/zingg-agentic-entity-resolution/releases/latest/download/SKILL.md) | The instructions on their own, to paste into an agent without skill support. |
| [`install.sh`](https://github.com/zinggAI/zingg-agentic-entity-resolution/releases/latest/download/install.sh) | The quick installer above. |
| [`SHA256SUMS`](https://github.com/zinggAI/zingg-agentic-entity-resolution/releases/latest/download/SHA256SUMS) | Checksums for all files. |
| `darwin.` / `linux.` / `win32.zingg-agentic-entity-resolution.zip` | The Gemini CLI extension. `gemini extensions install` picks these up itself. |

### Claude Code

```
/plugin marketplace add zinggAI/zingg-agentic-entity-resolution
/plugin install zingg-agentic-entity-resolution
```

To pin a release, add the tag: `/plugin marketplace add zinggAI/zingg-agentic-entity-resolution@v0.1.1`. Or copy the skill folder into `~/.claude/skills/`.

### claude.ai and Claude Desktop

Download [`zingg-agentic-entity-resolution.zip`](https://github.com/zinggAI/zingg-agentic-entity-resolution/releases/latest/download/zingg-agentic-entity-resolution.zip) and upload it under Settings > Capabilities > Skills. The skill runs Docker, so it needs an environment where Claude can run shell commands.

### Codex

Copy the skill folder into `$HOME/.agents/skills/` (all projects) or `.agents/skills/` in a repo (one project). Codex lists skills with `/skills`, and you can call one with `$`. See the [Codex skills docs](https://developers.openai.com/codex/skills).

### Gemini CLI

Either install the repo as an extension:

```
gemini extensions install https://github.com/zinggAI/zingg-agentic-entity-resolution
```

or copy the skill folder into `~/.gemini/skills/` (or `~/.agents/skills/`), or run `gemini skills link <path-to-skills-folder>`. See the [Gemini CLI skills docs](https://geminicli.com/docs/cli/skills/).

### Grok (Grok Build)

Copy the skill folder into `~/.grok/skills/`. Grok also reads Claude Code plugins and marketplaces, and the `AGENTS.md` in this repo. See the [xAI skills and plugins docs](https://docs.x.ai/build/features/skills-plugins-marketplaces).

### Other agents

* Any agent that reads `AGENTS.md`: open this repo, or copy `AGENTS.md` and the `skills/` folder into your project. `AGENTS.md` points at the skill.
* Any agent without skill support: paste the body of `SKILL.md` into its instructions.
* A multi-agent installer such as `npx skills add zinggAI/zingg-agentic-entity-resolution` may also work. It is a third-party tool, so check what it supports.

## Use

Ask your agent something like:

> Find duplicate customers in `~/data/customers.csv` with Zingg.

> Dedupe the `customers` table in our Postgres database with Zingg. The password is in `$DB_PASSWORD`.

The agent confirms the source, the entity type and the match rules with you, then runs the steps above in a new run folder.

## Repo layout

```
skills/zingg-agentic-entity-resolution/   the skill (SKILL.md only; configs and docs are referenced from Zingg)
.claude-plugin/                           Claude Code plugin and marketplace manifests
gemini-extension.json, GEMINI.md          Gemini CLI extension and context file
AGENTS.md                                 pointer for Codex, Grok, Cursor and other AGENTS.md agents
install.sh                                one-line installer (also attached to each release)
scripts/build-release.sh                  builds the release downloads into dist/
.github/workflows/release.yml             attaches the downloads to a release when a v* tag is pushed
LICENSE                                   AGPL-3.0
```

## Releasing

1. Bump `version` in `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json` and `gemini-extension.json`.
2. Optionally create the release by hand with your notes (`gh release create v0.1.2 --notes-file ...`).
3. Push the tag: `git tag v0.1.2 && git push origin v0.1.2`.

The [Release workflow](.github/workflows/release.yml) runs `scripts/build-release.sh`, which fails if a manifest version does not match the tag, and attaches the downloads to the release (creating it with generated notes if it does not exist). To add downloads to an older release, run the workflow by hand with its tag. To build locally: `scripts/build-release.sh 0.1.2`, output in `dist/`.

## Known limits

* Zingg Community edition only.
* One input source per run. Linking across two datasets is out of scope.
* Only a local CSV has been run end to end. The other sources follow Zingg's docs and are untested, and a few doc pages are incomplete (Azure Blob, Redshift, XLSX). The skill says so and reports errors instead of guessing.
* Only Claude Code has been tested as the agent. Other agents are packaged to the formats in their docs but not yet run end to end.
* Quality depends on the labels, and the agent labels the pairs itself from your match rules, not a person. Aim for 30-40 matching pairs, spot-check a sample of the agent's labels in `logs/`, and review the largest cluster for over-merging before you use the results.

## License

[AGPL-3.0](LICENSE), the same license as Zingg. Zingg itself is a separate project by its authors.
