# Dev Setup

One-command development environment setup for new team members.

## Usage

Run this on a fresh machine (macOS, Linux, or WSL):

```bash
curl -fsSL https://raw.githubusercontent.com/AiSU-AI/dev-setup/main/get-started.sh | bash
```

## What It Does

1. **Installs prerequisites** - Homebrew (macOS) or build tools (Linux)
2. **Installs GitHub CLI** - For authenticating with GitHub
3. **Authenticates with GitHub** - Browser-based OAuth (no SSH keys needed)
4. **Runs full dev setup** - From [ai-dev-standards](https://github.com/AiSU-AI/ai-dev-standards) (private)

## Requirements

- A GitHub account with access to the AiSU-AI organization
- A web browser for GitHub authentication

## What Gets Installed

| Tool | Version | Purpose |
|------|---------|---------|
| mise | latest | Version manager |
| Node.js | 22 (LTS) | JavaScript runtime |
| pnpm | via corepack | Package manager |
| Python | 3.12 | Scripts, AI/ML |
| Rust | stable | Systems programming |
| Go | 1.22 | Backend services |
| Docker | latest | Containers |
| GitHub CLI | latest | GitHub integration |

## Supported Platforms

- **macOS** (Intel & Apple Silicon)
- **Linux** (Ubuntu, Debian, Fedora, Arch)
- **WSL2** (Windows Subsystem for Linux)
