# dsa gaps
| Part | Status |
| :--- | :--- |
| 2.2 error band | done |
| 4.1 DynamicArray | subset: caller buffer, no $vmem growth |
| 4.2 DoublyLinkedList | subset: int64 values, 32 node pool |
| 4.3 RobinHoodHashMap | subset: uint64 keys, int64 values, 64 slots, no resize |
| 4.4 BinaryHeap | done over slices |
| 5 stmac, 6 export | subset: generation check only |
| 2.1 async classes, 3 selection guide, $vmem | blocked: stubs/none |
Rigorous tests later: map vs reference model fuzz, heap property fuzz, handle reuse.
