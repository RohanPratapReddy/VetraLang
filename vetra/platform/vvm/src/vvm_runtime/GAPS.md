# vvm_runtime: status

Level nine units (generics, traits, closures); separate package because a level one root cannot import them. Parts: result, tiers, sched, path, args, hooks. Smoke test: `tests/platform/vvm/fill_vectors.vtra`.

Blocked: real memory mapping, fibers on the machine, enforcement against the engine natives, signature checks. Rigorous tests needed later: budget overflow edges, glob and path fuzz, scheduler fairness.

Part `options` (checkpoint floor and quota, image version compatibility, option layer resolution, env lookup closure, trap exit table): done as pure logic for vvm_debug, vvm_image, vvm_launcher and vvm_traps (one stub row each); `vvm version` text, `@argfile`, manifest layers and trap delivery stay blocked.
