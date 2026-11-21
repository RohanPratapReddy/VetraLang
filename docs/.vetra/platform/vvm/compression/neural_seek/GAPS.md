# neural_seek: gaps

* The symbol directory maps token index to original byte offset with the identity (byte tokenizer); the `orig_offset` field is stored separately so a later tokenizer can differ, but no other tokenizer exists yet.
* The record of the ledger row (file id, stream id, start token index, original byte offset) has no file or stream ids: those belong to the solid archive package (a later wave) which will key tables by leaf.
* A range that does not reach the end of the block cannot check the exact fit of the coder; a record that is internally consistent but wrong (a valid crc over a forged state) decodes garbage that only the block crc of the directory (or the end of block exact fit) can catch. The caller who needs whole block integrity verifies the block crc.
* The checkpoints store the predictor window of the transformer class only; the recurrent state of a future large model class (KDA state, ledger cs:311) is not stored and needs a table version.
* Tables are rebuilt by one decode of the block; no incremental table while encoding (it would need the decoder register at encode time).
