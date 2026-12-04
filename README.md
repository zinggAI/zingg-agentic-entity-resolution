# zingg-agentic-entity-resolution

Agentic entity resolution with [Zingg](https://github.com/zinggAI/zingg) for AI coding agents. One skill, packaged for Claude Code, Codex, Gemini CLI, Grok and other agents that read `SKILL.md` or `AGENTS.md`.

Give your agent a CSV, TSV or Parquet file of customers, contacts, people, companies or products. It profiles the data, writes the Zingg config, labels training pairs, trains, matches, and reports the duplicate clusters.

Useful for: deduplicating a customer or contact export, record linkage, fuzzy matching, master data cleanup, identity resolution.

## What it does

1. Sets up the Zingg Docker image.
2. Profiles the file with read-only commands (blank rates, formats, common values, parse problems).
3. Writes `config.json` with a match type per column and performance settings sized to your machine and file.
4. Runs `findTrainingData` and `label`, driving the interactive labeller through a named pipe so you can watch it in a terminal.
5. Runs `train` and `match` on all rows.
6. Writes `REPORT.md`: cluster counts, example clusters, the largest cluster, label counts, phase timings, final config.

The source file is never edited. Every setting is logged with its reason in `DECISIONS.md`.

## Requirements

* An AI coding agent that can run shell commands (see Install)
* Docker, with the `zingg/zingg` image (the skill uses the newest version tag)

## Install

The skill itself is the folder `skills/zingg-agentic-entity-resolution/`. Every agent below reads the same `SKILL.md`. Paths come from each tool's current docs and may change, so check them if an install does not show up.

### Claude Code

```
/plugin marketplace add zinggAI/zingg-agentic-entity-resolution
/plugin install zingg-agentic-entity-resolution
```

Or copy the skill folder into `~/.claude/skills/`.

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

The agent confirms the entity type and match rules with you, then runs the steps above in a new run folder.

## Repo layout

```
skills/zingg-agentic-entity-resolution/   the skill (SKILL.md + config template)
.claude-plugin/                           Claude Code plugin and marketplace manifests
gemini-extension.json, GEMINI.md          Gemini CLI extension and context file
AGENTS.md                                 pointer for Codex, Grok, Cursor and other AGENTS.md agents
LICENSE                                   AGPL-3.0
```

## Known limits

* Zingg Community edition only.
* One input file per run. Multi-source linking is out of scope.
* Quality depends on the labels. Aim for 30-40 matching pairs, and review the largest cluster for over-merging.
* Only Claude Code has been tested so far. Other agents are packaged to the formats in their docs but not yet run end to end.

## License

[AGPL-3.0](LICENSE), the same license as Zingg. Zingg itself is a separate project by its authors.
