# dsa interfaces
Statuses are int64 (0 ok, else DsaError code of errors.vtra). Containers live over caller buffers or fixed pools (no allocator); Option[T] is a status plus out parameter.
Prefixes: dyn_ (array), dl_ (dlist), rh_ (robinhood), bh_ (heap), it_ (iterstate). Comparators are closures `fn(T, T) -> bool less`.
