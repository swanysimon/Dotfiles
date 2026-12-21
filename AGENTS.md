# AGENTS.md

Dotfiles for macOS, applied by [mise](https://mise.jdx.dev). The repository's root [`README.md`](./README.md) covers
setting up a new machine, as well as how a machine with non-public configuration can extend this configuration
structure.

These dotfiles are meant to be cross-machine. Do not assume paths or usernames are the same, except for the XDG
directory spec.

**Important**: this repository is public in both GitLab and GitHub. Always check for sensitive information before adding
to git or jj state.

## Instructions

Instructions telescope, as `CLAUDE.md` files do in Claude Code. Before reading or changing a file, read every
`AGENTS.md` and `README.md` in its folder and in each parent folder up to this one, once per session; skip any already
in your context. `AGENTS.md` holds instructions for agents, `README.md` explains how that part works, and the nearer
file wins where two disagree.

When writing these files, put each fact in the deepest folder it applies to, and do not repeat what a parent folder
already says.

## Repository Structure

| Path                                     | Holds                                                                                                                                                     |
| ---------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `config/mise/`                           | Package management, macOS defaults, dotfile linking, and tasks. Use this to understand how the machine is configured and what tools are available for use |
| `config/<tool>/`                         | One folder per tool, each linked to `~/.config/<tool>`. `mise` in the row above is just one example                                                       |
| `agents/`                                | Instructions, skills, and settings for Claude Code and pi                                                                                                 |
| `bin/`                                   | Linked to `~/.bin`, which is added to each shell's PATH                                                                                                   |
| `hammerspoon/`, `ideavimrc`, `ripgreprc` | Configuration files for tools that aren't configured via XDG_CONFIG_HOME                                                                                  |
| `bootstrap`                              | Script run on a new machine: installs mise, then runs `mise bootstrap`. After that first run it basically just forwards to `mise bootstrap`               |

### `config/` Specifics

`config/` is linked by a glob, so keep only tool folders in it: a stray file, including an `AGENTS.md`, gets linked to
`~/.config` too. Tools that write state to their `XDG_CONFIG_HOME` location will have that state appear in the
repository. It is essential that this state by gitignored and not appear in GitLab or GitHub where this repository
exists.

## Verifying Work

`mise run lint` executes the linting and formatting tasks for the repository.
