# Spike: per-device HIDMouseAcceleration write without entitlements (2026-12-09)

Result: **works** from an ad-hoc signed, non-sandboxed binary with no entitlements, macOS 26.7, Apple Silicon.

- Public API `IOHIDEventSystemClientCreateSimpleClient` + `IOHIDEventSystemClientCopyServices` +
  `IOHIDServiceClientSetProperty(svc, "HIDMouseAcceleration", NSNumber)` → returns true, read-back changes, and the
  change is visible to an independent `hidutil property --get` (98304 → 98305 → restored 98304).
- Same result with private `IOHIDEventSystemClientCreateWithType` types 1 (monitor) and 2 (passive). **Use the public
  simple client**; no private symbols needed for v0.1 writes.
- Pitfall: `IOHIDServiceClient` objects become invalid when their `IOHIDEventSystemClient` is deallocated (segfault on
  CopyProperty). The adapter must own the client for its whole lifetime.
- Pitfall: bridge numbers with `NSNumber(value:)`; `98305 as CFNumber` trapped.
- Pointer services: filter `PrimaryUsagePage == 1 && PrimaryUsage == 2` (mouse). A Razer Basilisk V3 exposes 3 services
  (usage 2 + two keyboard-usage 6 services); hidutil `--matching VendorID` touches all three, we touch only the mouse one.
- Not yet tested: hotplug notifications via simple client (`IOHIDEventSystemClientRegisterDeviceMatchingCallback`
  needs a scheduled client; may require the private passive type). Spike code:
  `/private/tmp/claude-501/s/606467099299/scratchpad/spike/` (scratch, not in repo).
