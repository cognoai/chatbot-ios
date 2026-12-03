#!/usr/bin/env bash
# Copy an SDK release into a checkout of the public repo (exotel/chatbot-ios-sdk) and commit it
# locally. Never pushes: a person reviews the commit, then pushes and tags.
#
# Usage: scripts/publish-public.sh <tag> <public-checkout>
#
# Exit codes: 0 committed (or nothing changed) · 2 bad destination · 3 customer name / internal host found
#             4 secret found (gitleaks) · 5 build failed
set -euo pipefail

tag="${1:?usage: publish-public.sh <tag> <public-checkout>}"
dest_arg="${2:?usage: publish-public.sh <tag> <public-checkout>}"
src="$(cd "$(dirname "$0")/.." && pwd -P)"

# The only files that may ever be public.
FILES=(
  Package.swift
  README.md
  LICENSE
  CognoChatbot-iOS/CognoChatbot-iOS/ChatbotSDK.swift
  CognoChatbot-iOS/CognoChatbot-iOS/Constants.swift
  CognoChatbot-iOS/CognoChatbot-iOS/SessionStore.swift
  CognoChatbot-iOS/CognoChatbot-iOS/CognoChatbot_iOS.h
  Tests/Exo_CognoChatbot_iOSTests/ChatbotURLTests.swift
  Tests/Exo_CognoChatbot_iOSTests/LiveChatCheckTests.swift
  Tests/Exo_CognoChatbot_iOSTests/MessageHandlerTests.swift
  Tests/Exo_CognoChatbot_iOSTests/SessionStoreTests.swift
  Tests/Exo_CognoChatbot_iOSTests/WebViewConfigurationTests.swift
)
# Customer names, internal hosts and private IPs must never reach the public repo.
BANNED='americana|sultan|zaincash|allincall|atlassian|cognoai|[a-z0-9-]+\.exotel\.(com|in)|\b10\.[0-9]+\.[0-9]+\.|\b192\.168\.|\b172\.(1[6-9]|2[0-9]|3[01])\.'

dest="$(cd "$dest_arg" 2>/dev/null && pwd -P)" || { echo "BLOCKED: $dest_arg does not exist"; exit 2; }
[ "$dest" != "$src" ] || { echo "BLOCKED: destination is the source repo"; exit 2; }
[ "$(git -C "$dest" rev-parse --show-toplevel 2>/dev/null)" = "$dest" ] \
  || { echo "BLOCKED: $dest is not the top of a git checkout"; exit 2; }

# Stage in a temp dir first, so the public checkout is only touched once every check passes.
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
for f in "${FILES[@]}"; do
  mkdir -p "$stage/$(dirname "$f")"
  cp "$src/$f" "$stage/$f"
done

if grep -RIniE "$BANNED" "$stage"; then
  echo "BLOCKED: customer name or internal host found (lines above)"; exit 3
fi

command -v gitleaks >/dev/null || { echo "BLOCKED: gitleaks is not installed (brew install gitleaks)"; exit 4; }
gitleaks dir "$stage" --no-banner --redact --exit-code 4 || { echo "BLOCKED: gitleaks finding"; exit 4; }

if ! (cd "$stage" && swift build --triple arm64-apple-ios15.0-simulator \
      --sdk "$(xcrun --sdk iphonesimulator --show-sdk-path)" --scratch-path "$stage/.build" > "$stage/build.log" 2>&1); then
  tail -20 "$stage/build.log"; echo "BLOCKED: build failed"; exit 5
fi

# All checks passed: replace the public tree with exactly the staged files. Keep .git and the
# public repo's own .github / .gitignore.
find "$dest" -mindepth 1 -maxdepth 1 ! -name .git ! -name .github ! -name .gitignore -exec rm -rf {} +
for f in "${FILES[@]}"; do
  mkdir -p "$dest/$(dirname "$f")"
  cp "$stage/$f" "$dest/$f"
done

git -C "$dest" add -A
if git -C "$dest" diff --cached --quiet; then
  echo "Nothing to release: the public checkout already matches the source"; exit 0
fi
git -C "$dest" commit -q -m "Release $tag"
echo "Committed 'Release $tag' in $dest. Review: git -C $dest show --stat HEAD"
echo "Then push and tag: git -C $dest push origin HEAD && git -C $dest tag $tag && git -C $dest push origin $tag"
