# =============================================================================
# AWS Profile Assumption with Automatic Kubernetes Context Switching
# =============================================================================
#
# This file extends the Granted (https://granted.dev) `assume` command to
# automatically switch kubectl contexts when assuming AWS profiles.
#
# Dependencies:
#   - Granted (https://granted.dev) - AWS profile management tool
#   - kubectl - Kubernetes command-line tool
#   - AWS CLI - AWS command-line interface
#   - Homebrew installation path: /opt/homebrew/bin/assume
#
# How it works:
#   1. When you run `assume <profile-name>`, it assumes the AWS profile
#   2. After credentials are exported, it automatically switches the kubectl
#      context to match the assumed profile (if a matching context exists)
#
# IMPORTANT: Profile Naming Constraint
#   For optimal performance and simplicity, AWS profile names should match
#   kubectl context names exactly. This enables direct context switching
#   without pattern matching.
#
#   Recommended: Profile name = Context name
#   Example: Profile "myproject-live-eu-west-1-teamname" matches
#            Context "myproject-live-eu-west-1-teamname"
#
# Profile naming convention:
#   - Exact match (recommended): Profile name = kubectl context name
#     Example: "myproject-live-eu-west-1-teamname"
#     → Directly switches to "myproject-live-eu-west-1-teamname"
#
#   - Pattern matching (fallback): For profiles with 3 parts
#     Example: "myproject-live-teamname" (3 parts)
#     → Maps to "myproject-live-{region}-teamname" using AWS_REGION
#     Note: This is slower and requires the profile to have exactly 3 parts
#
# Example usage (recommended - exact match):
#   $ assume myproject-live-eu-west-1-teamname
#   [✔] [myproject-live-eu-west-1-teamname](eu-west-1) session credentials will expire in 2 hours
#   [i] Switched kubectl context to: myproject-live-eu-west-1-teamname
#
# Example usage (fallback - pattern matching):
#   $ assume myproject-live-teamname
#   [✔] [myproject-live-teamname](eu-west-1) session credentials will expire in 2 hours
#   [i] Switched kubectl context to: myproject-live-eu-west-1-teamname
#
# =============================================================================

# -----------------------------------------------------------------------------
# Helper function: Automatically switch kubectl context based on assumed profile
# -----------------------------------------------------------------------------
# IMPORTANT: For best performance, AWS profile names should match kubectl
# context names exactly. This enables direct context switching without
# pattern matching. See documentation above for details.
# -----------------------------------------------------------------------------
_assume_switch_context() {
  local profile="${1:-$AWS_PROFILE}"
  
  if [[ -z "$profile" ]]; then
    return
  fi
  
  # First, try exact match (recommended: profile name = context name)
  # This is the fastest path and works when profile names match context names
  if kubectl config get-contexts "$profile" &>/dev/null 2>&1; then
    kubectl config use-context "$profile" &>/dev/null && \
      echo "[i] Switched kubectl context to: $profile"
    return
  fi
  
  # If exact match fails, try pattern-based matching
  # Split profile name by dashes to extract parts
  local parts=(${(s:-:)profile})
  local num_parts=${#parts[@]}
  
  # Handle profiles with 3 parts: {prefix}-{env}-{suffix}
  # Maps to context: {prefix}-{env}-{region}-{suffix}
  if [[ $num_parts -eq 3 ]]; then
    local prefix="${parts[1]}"
    local env="${parts[2]}"
    local suffix="${parts[3]}"
    local region="${AWS_REGION:-eu-west-1}"
    local context="${prefix}-${env}-${region}-${suffix}"
    
    if kubectl config get-contexts "$context" &>/dev/null 2>&1; then
      kubectl config use-context "$context" &>/dev/null && \
        echo "[i] Switched kubectl context to: $context"
    fi
  fi
}

# -----------------------------------------------------------------------------
# Wrapper function: Assumes AWS profile and switches kubectl context
# -----------------------------------------------------------------------------
_assume_wrapper() {
  # Source the Granted assume script to export AWS credentials
  # This handles SSO authentication, credential export, etc.
  # Try Homebrew paths (Apple Silicon: /opt/homebrew, Intel: /usr/local)
  local assume_script
  if [[ -f /opt/homebrew/bin/assume ]]; then
    assume_script="/opt/homebrew/bin/assume"
  elif [[ -f /usr/local/bin/assume ]]; then
    assume_script="/usr/local/bin/assume"
  elif command -v assume >/dev/null 2>&1; then
    # Fallback to PATH if assume is available
    assume_script="assume"
  else
    echo "[!] Error: assume command not found. Install Granted: https://granted.dev" >&2
    return 1
  fi
  source "$assume_script" "$@"
  
  # After assuming, automatically switch kubectl context if applicable
  _assume_switch_context "$@"
}

# -----------------------------------------------------------------------------
# Alias definition: Makes 'assume' command available
# -----------------------------------------------------------------------------
# This alias satisfies Granted's installer check (it looks for "alias assume")
# while delegating to our wrapper function that adds context switching.
alias assume='_assume_wrapper'

# -----------------------------------------------------------------------------
# Configuration: Tell Granted that alias is already configured
# -----------------------------------------------------------------------------
# Prevents Granted from prompting to install the alias on every run
export GRANTED_ALIAS_CONFIGURED="true"
