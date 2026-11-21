# tree/rope_finger (doc section 39: RopeTree, FingerTree)

## rope (RopeTree)
Persistent rope over a shared UTF-8 byte arena; positions are characters; AVL-balanced join so concat and split are O(log n) nodes; nothing already built is ever changed. A rope is a handle: node index, -1 empty, -2 table full.
- rope_init, rope_from_str, rope_concat, rope_split_at (out[0], out[1]), rope_slice_str (outlen), rope_char_len, rope_byte_len, rope_height, rope_check (invariant checker)
- doc -> real: from_str = rope_from_str; concat = rope_concat; split_at = rope_split_at; slice_str = rope_slice_str; char_len = rope_char_len.

## finger_tree (FingerTree)
Hinze-Paterson 2-3 finger tree over int64 values in a node table (leaf, node2, node3, empty, single, deep rows); persistent (old handles stay valid); sizes kept per node so ft_get indexes in O(log n). Handle 0 is the empty sequence, -2 means table full.
- ft_init, ft_push_front, ft_push_back, ft_concat (O(log min) through the 2-3 node regrouping of the middle trees), ft_len, ft_get, ft_to_array
- doc -> real: empty = handle 0 after ft_init; push_front = ft_push_front; push_back = ft_push_back; concat = ft_concat.
- Values are int64 (no generic element type: the 2-3 nodes nest by depth in one uniform table).
