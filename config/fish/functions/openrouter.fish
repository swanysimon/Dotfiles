function openrouter
    set -l key (pass-cli item view --vault-name "API Credentials" --item-title "OpenRouter API Key" --field "API Key")
    or return
    set -fu ANTHROPIC_API_KEY
    set -fx ANTHROPIC_AUTH_TOKEN $key
    set -fx ANTHROPIC_BASE_URL "https://openrouter.ai/api"
    set -fx CLAUDE_CODE_ENABLE_GATEWAY_MODEL_DISCOVERY true

    command $argv
end
