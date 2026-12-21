# Vendor

`discord_partner_sdk.xcframework` is Discord's Social SDK 1.11.25943 (release
build), from the Discord Developer Portal download for the SYNK Music
application. It is used for the Discord status (`SynkMusic/Playback/DiscordPresence.swift`).

Two changes from the download, so Swift can import it: the C++ wrapper
`discordpp.h` is removed, and the umbrella header only imports `cdiscord.h`.
To update, copy `lib/release/discord_partner_sdk.xcframework` from a newer
download and make the same two changes.
