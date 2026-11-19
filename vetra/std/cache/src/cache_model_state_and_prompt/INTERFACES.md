# cache_model_state_and_prompt interfaces
Slots keep a length counter and a state version instead of tensors. Statuses 0 or CacheError codes (module cache); 14508 stands for a bad argument. Prefixes: ms_ (state), spec_ and preset_ (specs), pages_ (paged), prefix_ (prompt). Up to four layers of four slots.
