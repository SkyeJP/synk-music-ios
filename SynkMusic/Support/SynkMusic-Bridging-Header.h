// The C interface of Discord's Social SDK, for DiscordPresence.swift.
//
// cdiscord.h beside this file is a copy of the one inside Vendor/discord_partner_sdk.xcframework.
// It is included from here, not as <discord_partner_sdk/cdiscord.h>, because that form makes the
// compiler build the framework's whole module, whose umbrella header also includes the C++
// wrapper and cannot be compiled for Swift. Copy the header again when the SDK is updated.
#include "cdiscord.h"
