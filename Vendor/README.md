# Vendor

`discord_partner_sdk.xcframework` is Discord's Social SDK 1.11.25943 (release
build), from the Discord Developer Portal download for the SYNK Music
application. It is used for the Discord status (`SynkMusic/Playback/DiscordPresence.swift`).

It is the download unchanged. Swift reaches it through the bridging header
`SynkMusic/Support/SynkMusic-Bridging-Header.h` and a copy of the SDK's C
header beside it (the reason is explained in that file).
To update, replace the folder with `lib/release/discord_partner_sdk.xcframework`
from a newer download and copy its `cdiscord.h` over `SynkMusic/Support/cdiscord.h`.
