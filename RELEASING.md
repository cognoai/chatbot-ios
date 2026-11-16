# Releasing (internal)

Source of truth: this repo, branch `main-prod` (the default branch). Public package: https://github.com/exotel/chatbot-ios-sdk
(SPM only; 8.0.1 was the last CocoaPods release). This file is not copied to the public repo.

Versions: the public package has its own line `1.0`, `1.1`, `1.2`, … (SwiftPM reads `1.1` as 1.1.0).
This repo marks each published commit `ios-sdk-<version>` (e.g. `ios-sdk-1.0`), so the tags never
collide with the old pod tags (`1.0.4`–`1.0.29`, `7.0.x`, `8.0.1`).

1. Merge to `main-prod` with all tests green (PRs need the ox-security scan and a Jira key):
   `xcodebuild test -scheme Exo-CognoChatbot-iOS -destination 'platform=iOS Simulator,name=iPhone 16' -collect-test-diagnostics never`
2. Tag the merge commit here: `git tag ios-sdk-<version> && git push origin ios-sdk-<version>`.
3. Copy to the public repo: `scripts/publish-public.sh <version> <path-to-public-checkout>`.
   It copies a fixed file list, runs gitleaks, blocks customer names and internal hosts,
   builds, and commits locally. Review the diff, then in the public checkout:
   `git push origin HEAD && git tag <version> && git push origin <version>`.
4. EasyChat console: bump the version tag in the iOS channel's "Integration Document" link
   so it opens the public README at the new tag.
5. Never move or delete a pushed tag; apps pin to it. Ship a fix as a new version.

`CognoChatbot-iOS/Exo-CognoChatbot-iOS.podspec` stays only as the record of the last
CocoaPods release (8.0.1); do not bump or push it.

Server endpoints the SDK depends on: `/chat/verify-access-token/`,
`/livechat/get-livechat-session-expire/`, `/chat/index/`.
