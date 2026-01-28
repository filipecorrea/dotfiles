# =============================================================================
# ZSH Environment Configuration
# =============================================================================
# This file is sourced for all zsh invocations (both interactive and non-interactive)
# It should contain environment variable exports and other settings that need to
# be available in all zsh sessions.
# =============================================================================

# -----------------------------------------------------------------------------
# AWS/Kubernetes Integration
# -----------------------------------------------------------------------------
# Extends Granted's `assume` command to automatically switch kubectl contexts
# See ~/.zsh/assume.zsh for details
[[ -f ~/.zsh/assume.zsh ]] && source ~/.zsh/assume.zsh
