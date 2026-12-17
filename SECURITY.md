# Security and privacy

No HTTP requests, remote events, DataStores, downloaded modules, dynamic code evaluation, or production analytics are used by the Roblox components. The project is local Studio instrumentation by default. Keep the demo out of production places. The runtime has no third-party dependency and the standalone build contains no imported map, sound or texture; the geometry is generated in Luau.

Export only Toolkit-tagged lines, not raw Roblox logs. The random schema-3 session ID is local evidence correlation, not an account or device ID. Do not enter serial numbers, account names, place IDs or private links as device/build labels. Archived periods contain only frame intervals and sanitized run metadata.

Offline tools parse JSON as data, enforce size bounds, and do not execute capture input. HTML output escapes metadata and has a content-security policy blocking scripts and network loads. Capture validation can reject incomplete exports, not prove a record wasn't edited by its creator. Public CI uses read-only repository access, an immutable checkout action pin, and an upstream SHA-256 pin for the Lune executable. It doesn't use your Roblox credentials or claim to run Roblox Studio.

If private vulnerability reporting is enabled, use it for non-public reports. Otherwise do not copy credentials, private logs, or sensitive reproduction data into a public issue.
