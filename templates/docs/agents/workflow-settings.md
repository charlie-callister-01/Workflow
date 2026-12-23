# Workflow settings

Every skill in the Workflow toolbox reads this file first. Change a value here, not in the skills.
Delete a line to use the default shown in `CUSTOMISING.md`.

## Seeded from

Where the project began: read by setup and refit only, never by the other skills.

- audience: {{audience}}              # personal | shared
- stakes: {{stakes}}                  # spike | everyday | production
- seeded: {{seeded}}                  # date of the first seeding
- seed_version: {{seed_version}}      # Workflow repo commit the seed came from

## Who and how

- owner: {{owner}}                  # who approves, who the skills wait for
- platform: github                    # github | azure            (see platforms/)
- agents: claude                      # the agents this project expects (claude, codex, ...), comma-separated
- workflow_version: {{workflow_version}}             # Workflow repo commit this project was primed or refitted from
- workflow_repo: {{workflow_repo}}

## Repo

- main_branch: main
- branch_prefixes: feature/, fix/, chore/, throwaway/, research/
- commit_format: type(scope): message (phase N)
- test_command: {{test_command}}
- format_command: {{format_command}}
- code_pattern: ^(src|tests|tools)/|\.(sln|slnx|csproj|props)$|^azure-pipelines\.yml$|^\.editorconfig$|^\.github/   # what counts as a code change; the only copy (New-AzurePr.ps1 reads it)

## State files

- log_file: docs/LOG.md
- ideas_file: workspace/ideas.md
- plan_file: docs/PLAN.md
- phase_file: docs/phases/P-NN.md
- spec_folder: workspace/pNN-<slug>/
- refactor_backlog: docs/REFACTOR.md
- explainer_dir: docs/explainers/

## Platform

- pr_command: {{pr_command}}
- pr_list_command: {{pr_list_command}}
- azure_org: {{azure_org}}        # azure only
- azure_project: {{azure_project}}                     # azure only
- azure_repo: {{azure_repo}}                           # azure only, often the project name

## Optional: Obsidian vault (day-log, vault-note, pr-explainer copy)

- vault_folder: {{vault_folder}}   # leave empty to switch these off
- vault_project_link: {{vault_project_link}}
- vault_workspace_note: {{vault_workspace_note}}                    # optional, for day-log
- vault_plan_note: {{vault_plan_note}}                              # optional, for day-log
