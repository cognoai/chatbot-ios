# Releasing (internal)

Source of truth: this repo. Public package: https://github.com/exotel/chatbot-ios-sdk
(SPM only; 8.0.1 was the last CocoaPods release). This file is not copied to the public repo.

1. Merge to `v8.0-version-master` with all tests green:
   `xcodebuild test -scheme Exo-CognoChatbot-iOS -destination 'platform=iOS Simulator,name=iPhone 16' -collect-test-diagnostics never`
2. Tag the merge commit here: `git tag <version> && git push origin <version>`.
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
