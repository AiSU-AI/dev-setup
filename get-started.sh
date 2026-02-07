#!/bin/bash
# get-started.sh - Zero-to-dev setup for new team members
#
# Run this on a fresh machine:
#   curl -fsSL https://raw.githubusercontent.com/AiSU-AI/dev-setup/main/get-started.sh | bash
#
# What it does:
#   1. Installs prerequisites (Homebrew, git, curl)
#   2. Installs GitHub CLI
#   3. Authenticates with GitHub (browser-based OAuth)
#   4. Runs the full dev environment setup from private repo
#
# Supports: macOS, Linux (Ubuntu/Debian/Fedora), WSL2

set -e

# ============================================================================
# Configuration
# ============================================================================

REPO_ORG="AiSU-AI"
REPO_NAME="ai-dev-standards"

# ============================================================================
# Colors and output helpers
# ============================================================================

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
BOLD='\033[1m'
NC='\033[0m'

info()    { echo -e "${GREEN}[INFO]${NC} $1"; }
warn()    { echo -e "${YELLOW}[WARN]${NC} $1"; }
error()   { echo -e "${RED}[ERROR]${NC} $1"; }
step()    { echo -e "\n${BLUE}${BOLD}==>${NC} ${BOLD}$1${NC}"; }

# ============================================================================
# OS Detection
# ============================================================================

detect_os() {
    local uname_out
    uname_out="$(uname -s)"

    case "${uname_out}" in
        Darwin*)
            OS_TYPE="macos"
            IS_WSL="false"
            ;;
        Linux*)
            OS_TYPE="linux"
            IS_WSL="false"

            if grep -qiE "(microsoft|wsl)" /proc/version 2>/dev/null; then
                IS_WSL="true"
            fi

            if [ -f /etc/os-release ]; then
                . /etc/os-release
                DISTRO="${ID}"
            else
                DISTRO="unknown"
            fi
            ;;
        MINGW*|MSYS*|CYGWIN*)
            OS_TYPE="windows"
            ;;
        *)
            OS_TYPE="unknown"
            ;;
    esac
}

# ============================================================================
# Prerequisite Installation
# ============================================================================

install_homebrew() {
    if command -v brew &>/dev/null; then
        info "Homebrew already installed"
        return 0
    fi

    info "Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

    # Add to PATH for this session
    if [ -f /opt/homebrew/bin/brew ]; then
        eval "$(/opt/homebrew/bin/brew shellenv)"
    elif [ -f /usr/local/bin/brew ]; then
        eval "$(/usr/local/bin/brew shellenv)"
    fi
}

install_xcode_cli() {
    if xcode-select -p &>/dev/null; then
        info "Xcode CLI tools already installed"
        return 0
    fi

    info "Installing Xcode Command Line Tools..."
    info "A dialog will appear - click 'Install' to continue"
    xcode-select --install 2>/dev/null || true

    echo ""
    echo "Press Enter once the Xcode CLI tools installation completes..."
    read -r < /dev/tty
}

install_linux_packages() {
    info "Installing essential packages..."

    if command -v apt-get &>/dev/null; then
        sudo apt-get update
        sudo apt-get install -y build-essential curl git
    elif command -v dnf &>/dev/null; then
        sudo dnf install -y @development-tools curl git
    elif command -v pacman &>/dev/null; then
        sudo pacman -Syu --noconfirm base-devel curl git
    else
        warn "Unknown package manager. Please install curl and git manually."
    fi
}

install_gh_cli() {
    if command -v gh &>/dev/null; then
        info "GitHub CLI already installed"
        return 0
    fi

    info "Installing GitHub CLI..."

    case "$OS_TYPE" in
        macos)
            brew install gh
            ;;
        linux)
            if command -v apt-get &>/dev/null; then
                curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | sudo dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg
                sudo chmod go+r /usr/share/keyrings/githubcli-archive-keyring.gpg
                echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null
                sudo apt-get update
                sudo apt-get install -y gh
            elif command -v dnf &>/dev/null; then
                sudo dnf install -y 'dnf-command(config-manager)'
                sudo dnf config-manager --add-repo https://cli.github.com/packages/rpm/gh-cli.repo
                sudo dnf install -y gh
            elif command -v pacman &>/dev/null; then
                sudo pacman -S --noconfirm github-cli
            else
                error "Cannot install gh CLI automatically. Please install manually:"
                echo "  https://github.com/cli/cli#installation"
                exit 1
            fi
            ;;
    esac
}

# ============================================================================
# GitHub Authentication
# ============================================================================

authenticate_github() {
    if gh auth status &>/dev/null 2>&1; then
        info "Already authenticated with GitHub"
        # Ensure git is configured to use gh credentials
        gh auth setup-git
        return 0
    fi

    step "GitHub Authentication"
    echo ""
    echo "You need to authenticate with GitHub to access the private repo."
    echo "A browser window will open - log in and authorize the GitHub CLI."
    echo ""
    read -p "Press Enter to continue..." < /dev/tty

    gh auth login --web --git-protocol https

    if ! gh auth status &>/dev/null 2>&1; then
        error "GitHub authentication failed"
        exit 1
    fi

    # Configure git to use gh as credential helper
    gh auth setup-git

    info "Successfully authenticated with GitHub!"
}

# ============================================================================
# Check Org Access
# ============================================================================

check_org_access() {
    step "Checking organization access"

    if ! gh api "orgs/$REPO_ORG" &>/dev/null 2>&1; then
        error "You don't have access to the $REPO_ORG organization"
        echo ""
        echo "Please ask your team lead to add you to the organization:"
        echo "  https://github.com/orgs/$REPO_ORG/people"
        echo ""
        exit 1
    fi

    info "Access to $REPO_ORG confirmed"
}

# ============================================================================
# Run Bootstrap
# ============================================================================

run_bootstrap() {
    step "Running dev environment setup"
    echo ""

    bash <(gh api "repos/$REPO_ORG/$REPO_NAME/contents/bootstrap.sh" --jq '.content' | base64 -d)
}

# ============================================================================
# Main
# ============================================================================

main() {
    echo ""
    echo -e "${BLUE}${BOLD}╔════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}${BOLD}║  Development Environment Setup         ║${NC}"
    echo -e "${BLUE}${BOLD}╚════════════════════════════════════════╝${NC}"
    echo ""

    detect_os

    case "$OS_TYPE" in
        macos)
            info "Detected: macOS"
            ;;
        linux)
            if [ "$IS_WSL" = "true" ]; then
                info "Detected: WSL (Windows Subsystem for Linux)"
            else
                info "Detected: Linux ($DISTRO)"
            fi
            ;;
        windows)
            error "Native Windows is not supported"
            echo ""
            echo "Please use WSL2 (Windows Subsystem for Linux):"
            echo "  1. Open PowerShell as Administrator"
            echo "  2. Run: wsl --install"
            echo "  3. Restart your computer"
            echo "  4. Open Ubuntu from the Start menu"
            echo "  5. Run this script again inside WSL"
            echo ""
            exit 1
            ;;
        *)
            error "Unsupported operating system"
            exit 1
            ;;
    esac

    echo ""
    echo "This script will:"
    echo "  1. Install prerequisites (Homebrew, git, curl)"
    echo "  2. Install GitHub CLI"
    echo "  3. Authenticate with GitHub (browser-based)"
    echo "  4. Clone team config and set up dev tools"
    echo ""
    read -p "Continue? [Y/n] " -n 1 -r < /dev/tty
    echo

    if [[ $REPLY =~ ^[Nn]$ ]]; then
        echo "Setup cancelled."
        exit 0
    fi

    # Install prerequisites
    step "Installing prerequisites"

    case "$OS_TYPE" in
        macos)
            install_xcode_cli
            install_homebrew
            ;;
        linux)
            install_linux_packages
            ;;
    esac

    # Install GitHub CLI
    step "Installing GitHub CLI"
    install_gh_cli

    # Authenticate
    authenticate_github

    # Check org access
    check_org_access

    # Run the main bootstrap
    run_bootstrap
}

# Run main
main "$@"
