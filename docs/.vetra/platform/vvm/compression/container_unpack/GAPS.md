# container_unpack: gaps

* The reproduction search uses the stock DEFLATE encoder of `std/core/compress`. Streams made by other encoders (the host zip tool, zlib, 7-Zip, PDF writers) inflate and are located but are not reproduced by any searched parameter pair, so they stay raw segments (tested with archives of the host zip tool and a PDF of the host zlib: zero inflated segments, exact re-wrap). The gain on such real world files needs a bit exact port of the producing encoders (or a stream difference format); not built. Archives written by Vetra tools (stock encoder) are fully recovered.
* Not covered: ZIP64, multi disk and encrypted entries, data descriptors are left untouched (raw), nested archives (an inflated entry that is itself a zip is not unpacked again), PDF object streams (`/ObjStm` content is inflated as one stream, not parsed), PDF streams with predictors or other filters in a chain (stay raw), PDF streams with a preset dictionary.
* Per segment inflated size is bounded by the work slice (half of it minus 2048 bytes) and by the 1032 to 1 rule; a larger segment stays raw (not an error).
* The container is not a codec catalog frame; the router sees it as an ordinary block and the caller composes the two.
* Rows: cs:200, cs:201 and cs:215 are `partial` for the reason in the first item.
