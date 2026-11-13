# UNIVERSAL PARAVIRTUALIZED VIRTIO PACKAGE SPECIFICATION: `$lib::virt::virtio`

## Table of Contents

1. Architectural Overview & Virtqueue Protocols
2. Core Struct Definitions
3. Virtqueue Buffer Cycle & Device Status State Machines
4. VirtIO Paravirtualization Classes & Devices
5. Formal Public Export Taxonomy
6. Paravirtualized VirtIO Pipeline Examples
7. Typed Error Model & Edge Cases
8. Thread-Safety, Ownership, Execution Class & Complexity Summary
9. Equivalent Features in Other Languages / Systems
10. Performance & Platform Notes
11. Testing & Benchmark Guidance
12. Addendum: Module `$export` Surface

---

## 1. Architectural Overview & Virtqueue Protocols
The `$lib::virt::virtio` non-standard package library implements the VirtIO v1.2 paravirtualization standard (OASIS), on the *device side* (a VMM/hypervisor serving devices to a guest) and a minimal *driver side* (for Vetra guests and for testing a device against a driver). It defines high-throughput, zero-copy communication rings between guest operating systems and host hypervisors. The library provides implementations of split virtqueue rings, packed virtqueue rings, the PCI (modern) and MMIO transports with the device-status handshake and feature negotiation, event notification file descriptors (`ioeventfd` and `irqfd`), vhost-user client/backend plumbing, and core paravirtualized devices including `virtio-net` (network interface), `virtio-blk` (block storage), `virtio-balloon` (memory balancing), `virtio-console`, `virtio-rng` and `virtio-vsock`.

- **NOTE (execution model)**: Vetra is Hyper-Async. A virtqueue is a lock-free shared-memory ring: `pop`/`push` on a ring that is already populated is **`COMPUTE`** (plain loads/stores plus the barrier rules of §7). Anything that waits for the guest (a kick on an empty available ring), for the backend (TAP/AF_XDP/`io_uring`/NVMe completion), or for a vhost-user peer is **`ASYNC`** and returns `$handle[...]`, completing via `$intr` / `$intr_cycle`; the `ioeventfd` doorbell is turned into an awaited event, never a blocking `read` on an OS thread. The `SYNC-GATE`s relevant here are engine/hardware-owned: the **top-half ISR acknowledgement** for host interrupts that carry the guest's `irqfd`, the **TLB/page-table commit** performed by the hypervisor when the guest memory map changes (`VHOST_USER_SET_MEM_TABLE`), and the **capability trap** for privileged backends (TAP creation, `/dev/vhost-net`, `/dev/vhost-vsock`). No virtio API defines a gate of its own.
- **NOTE**: receivers keep the dominant `&self` / `&mut self` spelling (`R2-A3-09`); `Atomic[T]` ring indices use the memory orders defined in [`language-keywords-and-state-machines-reference.md`](../../conventions/language-keywords-and-state-machines-reference.md) §15.1.2; wire structs are `@repr(C)` (`@repr(packed)` where the spec packs), multi-byte fields are **little-endian on the wire** regardless of host byte order (VirtIO 1.x), converted with `to_le_bytes`/`from_le_bytes`/`to_le`/`from_le` from [`std-memory-ops-and-casting-library.md`](../../std/core/std-memory-ops-and-casting-library.md).

### Virtqueue Split Ring Architecture
```text
+-------------------------------------------------------------------+
| 1. Descriptor Table (vring_desc[QueueSize])        16-byte aligned |
|    - [addr: u64, len: u32, flags: u16, next: u16]                 |
+-------------------------------------------------------------------+
| 2. Available Ring (vring_avail)                     2-byte aligned |
|    - [flags: u16, idx: u16, ring[QueueSize]: u16, used_event]     |
+-------------------------------------------------------------------+
| 3. Used Ring (vring_used)                           4-byte aligned |
|    - [flags: u16, idx: u16, ring[QueueSize]: {id, len}, avail_event]|
+-------------------------------------------------------------------+
```

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::virt::virtio`, package `"lib.virt.virtio"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.virt.virtio" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
- **VirtIO `irqfd` / MSI-X Doorbell Bridge**: Guest `irqfd` and `ioeventfd` interrupt delivery bridges directly to `VirtualIrqLine`, `MsiXTable`, and `SoftIrqDispatcher` in [`$std::interrupts`](../../std/systems/std-interrupts-library.md).
- **Cross-links**: the VMM that hosts these devices (vCPU, EPT, `DeviceBus`): [`lib-virt-hypervisor-library.md`](lib-virt-hypervisor-library.md); balloon coordination and guest memory tiers: [`lib-virt-memory-library.md`](lib-virt-memory-library.md); confidential guests need bounce buffers: [`lib-virt-enclave-library.md`](lib-virt-enclave-library.md); container networking attaches TAP/veth to virtio-net backends: [`lib-virt-container-library.md`](lib-virt-container-library.md); userspace network/NVMe stacks: [`std-net-library.md`](../../std/net/std-net-library.md) (DPDK/AF_XDP), [`std-driver-library.md`](../../std/systems/std-driver-library.md) (MMIO/DMA/VFIO); error registry: [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

### 1.1 Device IDs, transports and feature bits (normative reference)

| Device | ID | Queues | Library class |
| :--- | :-: | :--- | :--- |
| network | 1 | RX0, TX0, ..., control | `VirtioNetDevice` |
| block | 2 | 1..N request queues | `VirtioBlockDevice` |
| console | 3 | RX, TX (+ multiport control) | `VirtioConsoleDevice` |
| entropy (rng) | 4 | 1 request queue | `VirtioRngDevice` |
| balloon | 5 | inflate, deflate, stats, free-page, reporting | `VirtioBalloonDevice` |
| vsock | 19 | RX, TX, event | `VirtioVsockDevice` |

| Transport | Discovery | Notification | Interrupt |
| :--- | :--- | :--- | :--- |
| PCI (modern, vendor `0x1AF4`, device `0x1040 + id`) | PCI capabilities: common cfg (type 1), notify (2), ISR (3), device cfg (4), PCI cfg access (5) | MMIO write to `notify_base + queue_notify_off * notify_off_multiplier` (ioeventfd) | MSI-X vector per queue (irqfd) or INTx ISR |
| MMIO (`magic = 0x74726976` "virt", version `2`) | device tree / ACPI / kernel cmdline `virtio_mmio.device=` | `QueueNotify` register | single IRQ + `InterruptStatus`/`InterruptACK` |

Feature bits common to all devices: `VIRTIO_F_RING_INDIRECT_DESC` (28), `VIRTIO_F_RING_EVENT_IDX` (29), `VIRTIO_F_VERSION_1` (32, mandatory for modern), `VIRTIO_F_ACCESS_PLATFORM` (33; DMA goes through the IOMMU/bounce buffer, required for confidential guests), `VIRTIO_F_RING_PACKED` (34), `VIRTIO_F_IN_ORDER` (35), `VIRTIO_F_ORDER_PLATFORM` (36), `VIRTIO_F_SR_IOV` (37), `VIRTIO_F_NOTIFICATION_DATA` (38), `VIRTIO_F_RING_RESET` (40).

---

## 2. Core Struct Definitions

```vetra
$package: $lib::virt::virtio;

# Descriptor Table Entry (Split Ring)
@repr(C)
$struct: VringDesc {
    u64 addr;               # Guest physical address of buffer
    u32 len;                # Buffer length in bytes
    u16 flags;              # VRING_DESC_F_NEXT (1), VRING_DESC_F_WRITE (2), VRING_DESC_F_INDIRECT (4)
    u16 next;               # Next descriptor index in buffer chain
}

# Available Ring Buffer (Guest -> Host requests);  [PENDING R2-H1-05: the trailing `ring` array is a flexible-array / guest-memory view, modelled as $list<u16>] `ring` has queue_size entries (power of two <= 32768); the
# fixed 256 of the original draft is the default queue size, not a limit of the layout
@repr(C)
$struct: VringAvail {
    u16 flags;              # VRING_AVAIL_F_NO_INTERRUPT (1)
    u16 idx;
    $list<u16> ring;        # queue_size entries (lives in guest memory; modelled as a view)
    u16 used_event;         # only with VIRTIO_F_RING_EVENT_IDX
}

@repr(C)
$struct: VringUsedElem {
    u32 id;                 # Index of head descriptor
    u32 len;                # Number of bytes written by device
}

# Used Ring Buffer (Host -> Guest completed responses)
@repr(C)
$struct: VringUsed {
    u16 flags;              # VRING_USED_F_NO_NOTIFY (1)
    u16 idx;
    $list<VringUsedElem> ring;
    u16 avail_event;        # only with VIRTIO_F_RING_EVENT_IDX
}

# Packed ring descriptor (VIRTIO_F_RING_PACKED): one 16-byte array replaces desc/avail/used
@repr(C)
$struct: PackedDesc {
    u64 addr;
    u32 len;
    u16 id;                 # buffer id (returned unchanged in the used descriptor)
    u16 flags;              # NEXT(1<<0) WRITE(1<<1) INDIRECT(1<<2) AVAIL(1<<7) USED(1<<15)
}

# Event suppression structure of a packed ring (driver area and device area)
@repr(C)
$struct: PackedEventSuppress {
    u16 off_wrap;           # bit 15 = wrap counter, bits 14:0 = descriptor offset (when flags == DESC)
    u16 flags;              # 0 enable, 1 disable, 2 enable for a specific descriptor
}

# Queue layout negotiated for one virtqueue
$struct: QueueConfig {
    u16 queue_id;
    u16 queue_size;         # power of two, 1..=32768; 0 = queue disabled
    bool packed;            # VIRTIO_F_RING_PACKED negotiated
    bool event_idx;         # VIRTIO_F_RING_EVENT_IDX negotiated
    bool indirect;          # VIRTIO_F_RING_INDIRECT_DESC negotiated
    bool in_order;          # VIRTIO_F_IN_ORDER negotiated
    u64 desc_table_gpa;     # split: descriptor table; packed: descriptor ring
    u64 avail_ring_gpa;     # split: available ring; packed: driver event suppression
    u64 used_ring_gpa;      # split: used ring; packed: device event suppression
    u16 msix_vector;        # 0xFFFF = none
}

# VirtIO Network Header (virtio-net, 12 bytes with VIRTIO_F_VERSION_1)
@repr(C)
$struct: VirtioNetHeader {
    u8 flags;               # VIRTIO_NET_HDR_F_NEEDS_CSUM (1), DATA_VALID (2), RSC_INFO (4)
    u8 gso_type;            # NONE 0, TCPV4 1, UDP 3, TCPV6 4, UDP_L4 5, ECN 0x80
    u16 hdr_len;
    u16 gso_size;
    u16 csum_start;
    u16 csum_offset;
    u16 num_buffers;        # number of merged RX buffers (VIRTIO_NET_F_MRG_RXBUF; always present with VERSION_1)
}

# VirtIO Block Storage Request (virtio-blk)
@repr(C)
$struct: VirtioBlockRequest {
    u32 req_type;           # 0=IN (READ), 1=OUT (WRITE), 4=FLUSH, 8=GET_ID, 11=DISCARD, 13=WRITE_ZEROES
    u32 reserved;
    u64 sector;             # LBA starting sector (512-byte units, always, even if the logical block size is larger)
    u8 status;              # 0=OK, 1=IOERR, 2=UNSUPP (written by the device into the last descriptor)
}

# DISCARD / WRITE_ZEROES segment (virtio_blk_discard_write_zeroes)
@repr(C)
$struct: VirtioBlockDiscardSeg {
    u64 sector;
    u32 num_sectors;
    u32 flags;              # bit 0: unmap (WRITE_ZEROES may deallocate), bits 31:1 reserved
}

# One scatter/gather element after descriptor translation (GPA already mapped to a host pointer)
$struct: IoVec {
    u64 host_addr;
    u32 len;
    bool device_writable;   # VRING_DESC_F_WRITE: the device may write here (driver reads it)
}

# A popped request: head index + translated chain
$struct: DescriptorChain {
    u16 head;
    $list<IoVec> readable;  # driver->device buffers, must precede all writable ones (spec 2.7.4)
    $list<IoVec> writable;
    u32 total_readable;
    u32 total_writable;
}

$enum: DeviceStatusBit : u8 {
    Acknowledge = 1,        # guest found the device
    Driver = 2,             # guest knows how to drive it
    DriverOk = 4,           # driver is set up and ready
    FeaturesOk = 8,         # driver accepted the features
    DeviceNeedsReset = 64,  # device hit an unrecoverable error
    Failed = 128            # driver gave up
}

$struct: DeviceFeatures {
    u64 device_features;    # offered by the device (bits 0..63 across the two 32-bit selector reads)
    u64 driver_features;    # accepted by the driver
    bool version_1;
}

$struct: VhostMemRegion {   # VHOST_USER_SET_MEM_TABLE entry
    u64 guest_phys_addr;
    u64 memory_size;
    u64 userspace_addr;     # VMM virtual address
    u64 mmap_offset;        # offset into the received memfd
    i32 fd;                 # file descriptor received over SCM_RIGHTS
}

$struct: NetBackendConfig {
    string tap_name;        # "" = allocate
    bool vnet_hdr;          # IFF_VNET_HDR: the kernel exchanges virtio_net_hdr (offloads)
    u32 queue_pairs;        # multiqueue
    u32 mtu;                # default 1500
    bool vhost_net;         # offload the datapath to /dev/vhost-net
    Option[string] xdp_iface;   # AF_XDP zero-copy backend
}

$struct: BlockBackendConfig {
    string image_path;
    bool read_only;
    bool direct_io;         # O_DIRECT
    string format;          # "raw" (qcow2 etc. belong to the sandbox/storage libraries)
    u32 queue_count;
    u32 queue_depth;        # io_uring SQ depth per queue
    u32 logical_block_size; # 512 or 4096
    u32 physical_block_size;
    bool writeback_cache;   # advertise VIRTIO_BLK_F_CONFIG_WCE and honour FLUSH
}

$struct: DeviceCounters {
    u64 requests;
    u64 bytes_in;
    u64 bytes_out;
    u64 errors;
    u64 kicks_received;
    u64 kicks_suppressed;   # thanks to EVENT_IDX / NO_NOTIFY
    u64 interrupts_sent;
    u64 interrupts_suppressed;
}
```

---

## 3. Virtqueue Buffer Cycle & Device Status State Machines

Every state in either lifecycle is defined strictly as an individual `$struct` (`E4001`).

```vetra
$package: $lib::virt::virtio;

$struct: $state_vq_idle {
    $id: 0;
    $name: "VQ_IDLE";
    $desc: "No outstanding buffer; free list intact";
    u16 vq_id;
    u16 queue_size;
    u16 free_head;
}

$struct: $state_vq_desc_allocated {
    $id: 1;
    $name: "VQ_DESC_ALLOCATED";
    $desc: "Driver reserved a descriptor chain for a request";
    u16 vq_id;
    u16 head_idx;
    u16 chained_count;
    u32 buffer_bytes;
}

$struct: $state_vq_available_pushed {
    $id: 2;
    $name: "VQ_AVAILABLE_PUSHED";
    $desc: "Head published in the available ring (or AVAIL flag flipped in the packed ring)";
    u16 vq_id;
    u16 avail_idx;
    u16 head_idx;
    bool doorbell_kicked;
}

$struct: $state_vq_device_processing {
    $id: 3;
    $name: "VQ_DEVICE_PROCESSING";
    $desc: "Device popped the chain and is performing DMA / backend I/O";
    u16 vq_id;
    u16 head_idx;
    u32 dma_bytes_transferred;
    u64 processing_timestamp;
}

$struct: $state_vq_used_committed {
    $id: 4;
    $name: "VQ_USED_COMMITTED";
    $desc: "Used element written and used.idx published (release ordering)";
    u16 vq_id;
    u16 used_idx;
    u32 transferred_bytes;
    bool irq_asserted;
}

$struct: $state_vq_packed_wrapped {
    $id: 5;
    $name: "VQ_PACKED_WRAPPED";
    $desc: "Packed ring index wrapped past queue_size; wrap counter toggled";
    u16 vq_id;
    bool wrap_counter;
    u64 ring_epoch;
}

$stmac: ($name <- "virtqueue_buffer_cycle_fsm"; $model <- "virtqueue-cycle") {
    $current_state: &$state_vq_idle;

    $transition: ($from <- &$state_vq_idle, $to <- &$state_vq_desc_allocated, $guard <- (chain_reserved == true)) {
        $current_state <- &$state_vq_desc_allocated;
    }
    $transition: ($from <- &$state_vq_desc_allocated, $to <- &$state_vq_available_pushed, $guard <- (head_published == true)) {
        $current_state <- &$state_vq_available_pushed;
    }
    $transition: ($from <- &$state_vq_available_pushed, $to <- &$state_vq_device_processing, $guard <- (device_popped == true)) {
        $current_state <- &$state_vq_device_processing;
    }
    $transition: ($from <- &$state_vq_device_processing, $to <- &$state_vq_used_committed, $guard <- (used_published == true)) {
        $current_state <- &$state_vq_used_committed;
    }
    $transition: ($from <- &$state_vq_used_committed, $to <- &$state_vq_packed_wrapped, $guard <- (ring_wrapped == true)) {
        $current_state <- &$state_vq_packed_wrapped;
    }
    $transition: ($from <- &$state_vq_packed_wrapped, $to <- &$state_vq_idle, $guard <- (cycle_done == true)) {
        $current_state <- &$state_vq_idle;
    }
    $transition: ($from <- &$state_vq_used_committed, $to <- &$state_vq_idle, $guard <- (ring_wrapped == false)) {
        $current_state <- &$state_vq_idle;
    }
}

# --- Device status handshake (VirtIO 1.2 section 3.1) ---
$struct: $state_vdev_reset {
    $id: 10;
    $name: "DEV_RESET";
    $desc: "status == 0; device and queues in initial state";
    u32 device_id;
}

$struct: $state_vdev_acknowledged {
    $id: 11;
    $name: "DEV_ACKNOWLEDGED";
    $desc: "ACKNOWLEDGE set: the guest OS noticed the device";
    u32 device_id;
}

$struct: $state_vdev_driver {
    $id: 12;
    $name: "DEV_DRIVER";
    $desc: "DRIVER set: the guest has a driver for it";
    u32 device_id;
}

$struct: $state_vdev_features_ok {
    $id: 13;
    $name: "DEV_FEATURES_OK";
    $desc: "FEATURES_OK set by the driver and still set when re-read (device accepted the feature set)";
    u32 device_id;
    u64 accepted_features;
}

$struct: $state_vdev_driver_ok {
    $id: 14;
    $name: "DEV_DRIVER_OK";
    $desc: "DRIVER_OK set: queues are live";
    u32 device_id;
}

$struct: $state_vdev_needs_reset {
    $id: 15;
    $name: "DEV_NEEDS_RESET";
    $desc: "Device raised DEVICE_NEEDS_RESET (and a config-change interrupt); the driver must reset";
    u32 device_id;
}

$struct: $state_vdev_failed {
    $id: 16;
    $name: "DEV_FAILED";
    $desc: "FAILED set by the driver; device stops processing";
    u32 device_id;
}

$stmac: ($name <- "virtio_device_status_fsm"; $model <- "virtio-device-status") {
    $current_state: &$state_vdev_reset;

    $transition: ($from <- &$state_vdev_reset, $to <- &$state_vdev_acknowledged, $guard <- (status_write_acknowledge == true)) {
        $current_state <- &$state_vdev_acknowledged;
    }
    $transition: ($from <- &$state_vdev_acknowledged, $to <- &$state_vdev_driver, $guard <- (status_write_driver == true)) {
        $current_state <- &$state_vdev_driver;
    }
    $transition: ($from <- &$state_vdev_driver, $to <- &$state_vdev_features_ok, $guard <- (features_accepted == true)) {
        $current_state <- &$state_vdev_features_ok;
    }
    $transition: ($from <- &$state_vdev_features_ok, $to <- &$state_vdev_driver_ok, $guard <- (queues_configured == true)) {
        $current_state <- &$state_vdev_driver_ok;
    }
    $transition: ($from <- &$state_vdev_driver, $to <- &$state_vdev_failed, $guard <- (features_rejected == true)) {
        $current_state <- &$state_vdev_failed;
    }
    $transition: ($from <- &$state_vdev_driver_ok, $to <- &$state_vdev_needs_reset, $guard <- (device_error == true)) {
        $current_state <- &$state_vdev_needs_reset;
    }
    $transition: ($from <- &$state_vdev_needs_reset, $to <- &$state_vdev_reset, $guard <- (status_write_zero == true)) {
        $current_state <- &$state_vdev_reset;
    }
    $transition: ($from <- &$state_vdev_driver_ok, $to <- &$state_vdev_reset, $guard <- (status_write_zero == true)) {
        $current_state <- &$state_vdev_reset;
    }
    $transition: ($from <- &$state_vdev_failed, $to <- &$state_vdev_reset, $guard <- (status_write_zero == true)) {
        $current_state <- &$state_vdev_reset;
    }
}
```

The status machine mirrors the normative driver initialisation sequence: reset (write 0) -> `ACKNOWLEDGE` -> `DRIVER` -> read device features, write driver features -> `FEATURES_OK` -> re-read status (if `FEATURES_OK` is no longer set the device rejected the feature set: `features_rejected`, driver sets `FAILED`) -> set up queues -> `DRIVER_OK`. The device must not process any queue before `DRIVER_OK`. `status_write_zero` resets all device state, including the queues and the config generation.

---

## 4. VirtIO Paravirtualization Classes & Devices

```vetra
$package: $lib::virt::virtio;

# Virtqueue abstraction (original class name). It forwards to SplitVirtqueue or PackedVirtqueue depending on
# QueueConfig.packed so that the device classes are layout-agnostic.
$class: "VirtQueue" {
    $field: u16 queue_id;
    $field: u16 queue_size;
    $field: u16 last_avail_idx;
    $field: u16 last_used_idx;
    $field: u64 desc_table_gpa;
    $field: u64 avail_ring_gpa;
    $field: u64 used_ring_gpa;
    $field: i32 eventfd_kick;
    $field: i32 eventfd_irq;

    $static $fn:"new"(u16 id, u16 size) -> VirtQueue {
        $ret VirtQueue {
            queue_id: id,
            queue_size: size,
            last_avail_idx: 0u16,
            last_used_idx: 0u16,
            desc_table_gpa: 0u64,
            avail_ring_gpa: 0u64,
            used_ring_gpa: 0u64,
            eventfd_kick: -1,
            eventfd_irq: -1
        };
    }

    $static $fn:"with_config"(QueueConfig cfg, &GuestMemoryMap mem) -> Result[VirtQueue, VirtioError];                   # COMPUTE; validates queue_size (power of two, <= 32768) and alignment of the three areas (16/2/4 bytes; packed: 16/4/4); ERR_VIRTIO_INVALID_QUEUE_SIZE, ERR_VIRTIO_GUEST_ADDRESS_TRANSLATION_FAILED

    $fn:"configure_rings"(&mut self, u64 desc_gpa, u64 avail_gpa, u64 used_gpa) -> void {
        self.desc_table_gpa <- desc_gpa;
        self.avail_ring_gpa <- avail_gpa;
        self.used_ring_gpa <- used_gpa;
    }

    $fn:"pop_available_descriptor"(&mut self) -> u16;                                                                      # original (returns the next head index; see pop)
    $fn:"pop"(&mut self, &GuestMemoryMap mem) -> Result[Option[DescriptorChain], VirtioError];                             # COMPUTE: reads avail.idx (acquire), fetches ring[last_avail % size], walks the chain (bounded by queue_size, detects loops, validates read-before-write ordering, handles INDIRECT tables), translates every GPA through `mem` (bounds + permission check); None = no new buffers; ERR_VIRTIO_DESCRIPTOR_CHAIN_LOOP / DESCRIPTOR_OUT_OF_BOUNDS / MALFORMED_REQUEST / INDIRECT_TABLE_INVALID
    $fn:"push_used_element"(&mut self, u32 head_id, u32 written_len) -> void;                                              # original; see push_used
    $fn:"push_used"(&mut self, u16 head, u32 written_len) -> Result[void, VirtioError];                                    # COMPUTE: writes used.ring[last_used % size] = {head, len}, then a release barrier, then used.idx += 1
    $fn:"should_notify"(&self) -> bool;                                                                                     # COMPUTE: EVENT_IDX: vring_need_event(used_event, new_idx, old_idx); else !(avail.flags & NO_INTERRUPT)
    $fn:"notify_guest"(&self) -> Result[void, VirtioError];                                                                # COMPUTE: write 1 to the irqfd (an 8-byte eventfd increment, non-blocking) or inject the MSI-X message
    $fn:"wait_for_kick"(&self) -> $handle[Result[u64, VirtioError]];                                                       # ASYNC: resolves when the guest rang the doorbell (ioeventfd readable); returns the kick count
    $fn:"enable_device_notifications"(&mut self, bool enable) -> void;                                                     # COMPUTE: clears/sets VRING_USED_F_NO_NOTIFY (or avail_event under EVENT_IDX); callers disable kicks while draining a batch, then re-enable and re-check for a lost wakeup
    $fn:"pending"(&self) -> u16;                                                                                            # COMPUTE: avail.idx - last_avail_idx (mod 2^16)
    $fn:"reset"(&mut self) -> void;                                                                                         # COMPUTE: indices to 0 (device reset)
}

# Concrete ring implementations selected by VirtQueue / VirtioPciTransport
$class: "SplitVirtqueue" {
    $static $fn:"new"(QueueConfig cfg, &GuestMemoryMap mem) -> Result[SplitVirtqueue, VirtioError];                        # COMPUTE
    $fn:"pop"(&mut self) -> Result[Option[DescriptorChain], VirtioError];                                                   # COMPUTE
    $fn:"push_used"(&mut self, u16 head, u32 len) -> Result[void, VirtioError];                                            # COMPUTE
}

$class: "PackedVirtqueue" {
    $field: bool avail_wrap_counter;
    $field: bool used_wrap_counter;

    $static $fn:"new"(QueueConfig cfg, &GuestMemoryMap mem) -> Result[PackedVirtqueue, VirtioError];                       # COMPUTE
    $fn:"pop"(&mut self) -> Result[Option[DescriptorChain], VirtioError];                                                   # COMPUTE: a descriptor is available when (flags.AVAIL == avail_wrap_counter) && (flags.USED != avail_wrap_counter)
    $fn:"push_used"(&mut self, u16 buffer_id, u32 len) -> Result[void, VirtioError];                                       # COMPUTE: writes id,len then (after a release barrier) flags with AVAIL == USED == used_wrap_counter; toggles used_wrap_counter on wrap (state `$state_vq_packed_wrapped`)
}

# Guest memory view used by every device to translate GPAs
$class: "GuestMemoryMap" {
    $static $fn:"new"() -> GuestMemoryMap;                                                                                  # COMPUTE
    $fn:"add_region"(&mut self, u64 gpa, u64 size, u64 host_addr, bool read_only) -> Result[void, VirtioError];            # COMPUTE; ERR_VIRTIO_MEMORY_TABLE_INVALID on overlap
    $fn:"translate"(&self, u64 gpa, u64 len, bool write) -> Result[u64, VirtioError];                                      # COMPUTE: O(log R) region lookup; the range [gpa, gpa+len) must lie wholly inside ONE region (overflow-checked); ERR_VIRTIO_GUEST_ADDRESS_TRANSLATION_FAILED
    $fn:"read_obj"[T](&self, u64 gpa) -> Result[T, VirtioError];                                                            # COMPUTE; volatile read + endian conversion for wire structs
    $fn:"write_obj"[T](&self, u64 gpa, T val) -> Result[void, VirtioError];                                                 # COMPUTE
}

$fn:"vring_need_event"(u16 event_idx, u16 new_idx, u16 old_idx) -> bool;                                                  # COMPUTE (free function): (u16)(new_idx - event_idx - 1) < (u16)(new_idx - old_idx)

# Transport: modern PCI (common cfg + notify + ISR + device cfg capabilities)
$class: "VirtioPciTransport" {
    $static $fn:"new"(u32 device_id, u64 device_features, u16 num_queues) -> VirtioPciTransport;                           # COMPUTE; vendor 0x1AF4, PCI device id 0x1040 + device_id, subsystem = device_id
    $fn:"mmio_read"(&self, u64 offset, u8 size) -> u64;                                                                     # COMPUTE: common-cfg registers (device_feature_select/device_feature, driver_feature_select/driver_feature, msix_config, num_queues, device_status, config_generation, queue_select, queue_size, queue_msix_vector, queue_enable, queue_notify_off, queue_desc/avail/used 64-bit)
    $fn:"mmio_write"(&mut self, u64 offset, u8 size, u64 value) -> Result[void, VirtioError];                              # COMPUTE: drives virtio_device_status_fsm; writing a status with FEATURES_OK validates the feature set (ERR_VIRTIO_FEATURE_NEGOTIATION_FAILED -> device clears FEATURES_OK)
    $fn:"status"(&self) -> u8;                                                                                              # COMPUTE
    $fn:"queue"(&mut self, u16 index) -> Option[&mut VirtQueue];                                                            # COMPUTE; Some only after queue_enable and DRIVER_OK
    $fn:"signal_config_change"(&mut self) -> Result[void, VirtioError];                                                     # COMPUTE: bumps config_generation and raises the config interrupt
    $fn:"set_needs_reset"(&mut self) -> void;                                                                               # COMPUTE: sets DEVICE_NEEDS_RESET (64) + config interrupt
}


# VirtIO Network Device (virtio-net)
$class: "VirtioNetDevice" {
    $field: $buf[u8, 6] mac_address;
    $field: VirtQueue rx_queue;
    $field: VirtQueue tx_queue;
    $field: u64 rx_packets_total;
    $field: u64 tx_packets_total;

    $static $fn:"new"($buf[u8, 6] mac) -> VirtioNetDevice {
        $ret VirtioNetDevice {
            mac_address: mac,
            rx_queue: VirtQueue.new(0u16, 256u16),
            tx_queue: VirtQueue.new(1u16, 256u16),
            rx_packets_total: 0u64,
            tx_packets_total: 0u64
        };
    }

    $static $fn:"with_backend"($buf[u8, 6] mac, NetBackendConfig cfg) -> $handle[Result[VirtioNetDevice, VirtioError]];  # ASYNC: opens/configures the TAP (TUNSETIFF IFF_TAP|IFF_NO_PI|IFF_VNET_HDR, TUNSETVNETHDRSZ=12), optional /dev/vhost-net or AF_XDP socket; needs $cap_net_admin
    $fn:"offered_features"(&self) -> u64;                                                                                   # COMPUTE: VIRTIO_NET_F_CSUM(0), GUEST_CSUM(1), MTU(3), MAC(5), GUEST_TSO4/6(7,8), GUEST_ECN(9), GUEST_UFO(10), HOST_TSO4/6(11,12), HOST_ECN(13), HOST_UFO(14), MRG_RXBUF(15), STATUS(16), CTRL_VQ(17), CTRL_RX(18), CTRL_VLAN(19), MQ(22), CTRL_MAC_ADDR(23) | common bits
    $fn:"transmit_frame"(&mut self, &$buf[u8] frame_data) -> bool;                                                        # original (copy a host frame into guest RX descriptors is receive; this name kept: see tx_poll / rx_inject)
    $fn:"receive_frame"(&mut self, &$buf[u8] frame_data) -> bool;                                                          # original
    $fn:"tx_poll"(&mut self, &GuestMemoryMap mem, u32 budget) -> Result[u32, VirtioError];                                  # COMPUTE: pops up to `budget` TX chains, strips the 12-byte virtio_net_hdr, applies NEEDS_CSUM (compute at csum_start/csum_offset) and GSO segmentation if the backend lacks offloads, hands frames to the backend, pushes used (len = 0), notifies once per batch; returns packets sent
    $fn:"rx_inject"(&mut self, &GuestMemoryMap mem, &$buf[u8] frame) -> Result[bool, VirtioError];                          # COMPUTE: writes header (+ num_buffers) and frame into one or, with MRG_RXBUF, several RX buffers; false (and a counted drop) when the guest has no RX buffers posted
    $fn:"run"(&mut self) -> $handle[Result[void, VirtioError]];                                                             # ASYNC: event loop: awaits TX kicks and backend readability, polls with budget 256 and yields (`$yield`) between batches; completes on reset/shutdown
    $fn:"set_link"(&mut self, bool up) -> void;                                                                             # COMPUTE: VIRTIO_NET_S_LINK_UP in config space + config-change interrupt
    $fn:"counters"(&self) -> DeviceCounters;                                                                                # COMPUTE
}

# VirtIO Block Storage Device (virtio-blk)
$class: "VirtioBlockDevice" {
    $field: VirtQueue request_queue;
    $field: u64 disk_capacity_sectors;
    $field: u32 sector_size;
    $field: u64 read_ops;
    $field: u64 write_ops;

    $static $fn:"new"(u64 sectors) -> VirtioBlockDevice {
        $ret VirtioBlockDevice {
            request_queue: VirtQueue.new(0u16, 128u16),
            disk_capacity_sectors: sectors,
            sector_size: 512u32,
            read_ops: 0u64,
            write_ops: 0u64
        };
    }

    $static $fn:"with_backend"(BlockBackendConfig cfg) -> $handle[Result[VirtioBlockDevice, VirtioError]];               # ASYNC: opens the image (O_DIRECT optional), sizes it, creates the io_uring instance(s)
    $fn:"process_io_request"(&mut self, VirtioBlockRequest req, &mut $buf[u8] buffer) -> u8;                              # original: synchronous-looking request body (status byte); the real data path is handle_request
    $fn:"handle_request"(&mut self, DescriptorChain chain, &GuestMemoryMap mem) -> $handle[Result[u8, VirtioError]];        # ASYNC: parses {header(16B, readable), data segments, status(1B, writable)}; READ/WRITE become io_uring readv/writev at sector*512; FLUSH -> fsync (a strict durability fence, SYNC-GATE owned by the engine) only if writeback_cache; DISCARD/WRITE_ZEROES -> fallocate(PUNCH_HOLE|ZERO_RANGE); completion writes the status byte, then push_used
    $fn:"run"(&mut self) -> $handle[Result[void, VirtioError]];                                                             # ASYNC: per-queue loop: await kick, drain with notifications suppressed, submit all requests as one io_uring batch, re-enable notifications, check for a late arrival (lost-wakeup guard)
    $fn:"resize"(&mut self, u64 new_sectors) -> Result[void, VirtioError];                                                  # COMPUTE: updates capacity, config-change interrupt
    $fn:"counters"(&self) -> DeviceCounters;                                                                                # COMPUTE
}

# VirtIO Dynamic Memory Balloon Device (virtio-balloon)
$class: "VirtioBalloonDevice" {
    $field: VirtQueue inflate_queue;
    $field: VirtQueue deflate_queue;
    $field: u64 current_balloon_pages;
    $field: u64 target_balloon_pages;

    $static $fn:"new"() -> VirtioBalloonDevice {
        $ret VirtioBalloonDevice {
            inflate_queue: VirtQueue.new(0u16, 128u16),
            deflate_queue: VirtQueue.new(1u16, 128u16),
            current_balloon_pages: 0u64,
            target_balloon_pages: 0u64
        };
    }

    $fn:"set_target_pages"(&mut self, u64 target) -> void {
        self.target_balloon_pages <- target;
    }

    $fn:"process_inflate"(&mut self, DescriptorChain chain, &GuestMemoryMap mem) -> Result[u32, VirtioError];             # COMPUTE: the guest lists PFNs (u32, in 4 KiB units) it gave away; the host madvise(MADV_DONTNEED)s each page (or marks it free for the hypervisor `Vm.protect`)
    $fn:"process_deflate"(&mut self, DescriptorChain chain, &GuestMemoryMap mem) -> Result[u32, VirtioError];             # COMPUTE
    $fn:"request_stats"(&mut self) -> $handle[Result[$list<(u16, u64)>, VirtioError]];                                      # ASYNC: stats queue round trip: tags VIRTIO_BALLOON_S_SWAP_IN(0), SWAP_OUT, MAJFLT, MINFLT, MEMFREE(4), MEMTOT(5), AVAIL(6), CACHES(7), HTLB_PGALLOC, HTLB_PGFAIL
    $fn:"report_free_pages"(&mut self, DescriptorChain chain, &GuestMemoryMap mem) -> Result[u64, VirtioError];            # COMPUTE: free-page reporting (VIRTIO_BALLOON_F_REPORTING) of >= pageblock-order ranges; bytes reclaimed
    $fn:"deflate_on_oom"(&self) -> bool;                                                                                    # COMPUTE: VIRTIO_BALLOON_F_DEFLATE_ON_OOM negotiated
}

# VirtIO console (virtio-console: RX queue 0, TX queue 1; with MULTIPORT, control queues 2,3)
$class: "VirtioConsoleDevice" {
    $static $fn:"new"(u16 cols, u16 rows) -> VirtioConsoleDevice;                                                           # COMPUTE; VIRTIO_CONSOLE_F_SIZE
    $fn:"guest_write"(&mut self, &GuestMemoryMap mem) -> Result[$buf[u8], VirtioError];                                     # COMPUTE: drains TX chains into one host buffer
    $fn:"host_write"(&mut self, &GuestMemoryMap mem, &$buf[u8] bytes) -> Result[u32, VirtioError];                          # COMPUTE: fills RX chains; bytes consumed (backpressure: remainder stays with the caller)
    $fn:"run"(&mut self, $queue[$buf[u8]] from_host, $queue[$buf[u8]] to_host) -> $handle[Result[void, VirtioError]];       # ASYNC
}

# VirtIO entropy source
$class: "VirtioRngDevice" {
    $static $fn:"new"() -> VirtioRngDevice;                                                                                 # COMPUTE
    $fn:"handle_request"(&mut self, DescriptorChain chain, &GuestMemoryMap mem) -> Result[u32, VirtioError];                # COMPUTE: fills every writable segment from the host CSPRNG (getrandom); bytes written; a rate limiter (token bucket) bounds a hostile guest's draw on host entropy
}

# VirtIO socket (AF_VSOCK, guest<->host without a NIC)
$class: "VirtioVsockDevice" {
    $static $fn:"new"(u64 guest_cid) -> VirtioVsockDevice;                                                                 # COMPUTE; host CID is 2; CIDs 0,1 reserved, 0xFFFFFFFF (= -1U) invalid
    $fn:"listen"(&mut self, u32 port) -> Result[$queue[u64], VirtioError];                                                  # COMPUTE: returns the accept queue of connection ids
    $fn:"connect_to_guest"(&mut self, u32 port) -> $handle[Result[u64, VirtioError]];                                       # ASYNC: sends OP_REQUEST (op 1), awaits OP_RESPONSE (op 2) with credit info; the 44-byte header (src_cid, dst_cid, src_port, dst_port, len, type, op, flags, buf_alloc, fwd_cnt) is `@repr(C)`
}

# vhost-user (out-of-process device backend over a UNIX socket)
$class: "VhostUserClient" {
    $static $fn:"connect"(string socket_path) -> $handle[Result[VhostUserClient, VirtioError]];                              # ASYNC; ERR_VIRTIO_VHOST_USER_SOCKET_CLOSED
    $fn:"negotiate"(&mut self, u64 virtio_features, u64 protocol_features) -> $handle[Result[u64, VirtioError]];            # ASYNC: GET_FEATURES/SET_FEATURES, GET_PROTOCOL_FEATURES/SET_PROTOCOL_FEATURES; ERR_VIRTIO_VHOST_USER_PROTOCOL_ERROR
    $fn:"set_mem_table"(&mut self, &$list<VhostMemRegion> regions) -> $handle[Result[void, VirtioError]];                  # ASYNC: SET_MEM_TABLE with memfds as SCM_RIGHTS ancillary data; the backend mmaps them (zero copy)
    $fn:"set_vring"(&mut self, u16 index, QueueConfig cfg, i32 kick_fd, i32 call_fd) -> $handle[Result[void, VirtioError]];  # ASYNC: SET_VRING_NUM/ADDR/BASE/KICK/CALL/ENABLE
    $fn:"get_vring_base"(&mut self, u16 index) -> $handle[Result[u16, VirtioError]];                                         # ASYNC: stops the ring and returns the last avail index (needed for migration/handover)
}
```

The MMIO transport (`VirtioMmioTransport`) exposes the same four methods as `VirtioPciTransport` over the register map {`MagicValue` 0x000, `Version` 0x004, `DeviceID` 0x008, `VendorID` 0x00C, `DeviceFeatures` 0x010, `DeviceFeaturesSel` 0x014, `DriverFeatures` 0x020, `DriverFeaturesSel` 0x024, `QueueSel` 0x030, `QueueNumMax` 0x034, `QueueNum` 0x038, `QueueReady` 0x044, `QueueNotify` 0x050, `InterruptStatus` 0x060, `InterruptACK` 0x064, `Status` 0x070, `QueueDescLow/High` 0x080/0x084, `QueueDriverLow/High` 0x090/0x094, `QueueDeviceLow/High` 0x0A0/0x0A4, `ConfigGeneration` 0x0FC, `Config` 0x100+}.

Behavioural contracts:

1. **Chain parsing is untrusted-input parsing**: `pop` bounds the number of visited descriptors by `queue_size` (loop => `ERR_VIRTIO_DESCRIPTOR_CHAIN_LOOP`), requires all device-readable descriptors before any device-writable one (spec 2.7.4.2), rejects an `INDIRECT` descriptor with `NEXT` set, nested indirect tables, indirect table length not a multiple of 16, and a descriptor whose `addr + len` wraps or leaves one guest-memory region.
2. **Used length** is the number of bytes the device *wrote* into writable buffers (not the buffer size); a device that writes nothing (e.g. TX) reports `0`.
3. **Notification suppression**: after draining, the device re-enables notifications and re-checks `pending()`; without this re-check a buffer added in the window is never noticed (lost wake-up).
4. **Reset**: writing `0` to `device_status` discards queue state, outstanding backend I/O is cancelled (io_uring `cancel`), and the device must not touch guest memory after the write completes.

---

## 5. Formal Public Export Taxonomy

```vetra
$package: $lib::virt::virtio;

$export: {
    $struct: {
        VringDesc,
        VringAvail,
        VringUsedElem,
        VringUsed,
        PackedDesc,
        PackedEventSuppress,
        QueueConfig,
        VirtioNetHeader,
        VirtioBlockRequest,
        VirtioBlockDiscardSeg,
        IoVec,
        DescriptorChain,
        DeviceFeatures,
        VhostMemRegion,
        NetBackendConfig,
        BlockBackendConfig,
        DeviceCounters,
        $state_vq_idle,
        $state_vq_desc_allocated,
        $state_vq_available_pushed,
        $state_vq_device_processing,
        $state_vq_used_committed,
        $state_vq_packed_wrapped,
        $state_vdev_reset,
        $state_vdev_acknowledged,
        $state_vdev_driver,
        $state_vdev_features_ok,
        $state_vdev_driver_ok,
        $state_vdev_needs_reset,
        $state_vdev_failed
    },
    $enum: {
        DeviceStatusBit
    },
    $stmac: {
        virtqueue_buffer_cycle_fsm,
        virtio_device_status_fsm
    },
    $class: {
        VirtQueue,
        SplitVirtqueue,
        PackedVirtqueue,
        GuestMemoryMap,
        VirtioPciTransport,
        VirtioNetDevice,
        VirtioBlockDevice,
        VirtioBalloonDevice,
        VirtioConsoleDevice,
        VirtioRngDevice,
        VirtioVsockDevice,
        VhostUserClient
    }
}
```

---

## 6. Paravirtualized VirtIO Pipeline Examples

### 6.1 Original minimal example
```vetra
at $env:$path::$installed <- "lib.virt.virtio" get {
    "VirtioNetDevice", "VirtioBlockDevice", "VirtioBlockRequest"
}

$fn:"process_virtio_tx_and_blk"(&$buf[u8] frame) -> bool {
    $var: VirtioNetDevice net_dev <- VirtioNetDevice.new($buf[u8, 6].from([0x52u8, 0x54u8, 0x00u8, 0x12u8, 0x34u8, 0x56u8]));
    $var: bool tx_ok <- net_dev.transmit_frame(frame);
    $var: VirtioBlockDevice blk_dev <- VirtioBlockDevice.new(2097152u64);
    $ret tx_ok && blk_dev.sector_size == 512u32;
}
```

### 6.2 virtio-blk request handler over io_uring (ASYNC; shows the descriptor layout and the lost-wakeup guard)
```vetra
at $env:$path::$installed <- "lib.virt.virtio" get {
    "VirtQueue", "GuestMemoryMap", "DescriptorChain", "VirtioBlockRequest", "BlockBackendConfig", "VirtioError"
}

$async $fn:"blk_queue_loop"(&mut VirtQueue q, &GuestMemoryMap mem, BlockBackend be) -> Result[void, VirtioError] {
    while (true) {
        $await q.wait_for_kick()?;                      # ioeventfd turned into an awaited event
        q.enable_device_notifications(false);           # suppress further kicks while draining
        $var: $list<$handle[Result[u8, VirtioError]]> inflight <- [];
        $var: $list<u16> heads <- [];
        while (true) {
            $match: q.pop(mem)? {
                Some(chain) => {
                    heads.push(chain.head);
                    inflight.push(be.submit(chain, mem));     # becomes one io_uring SQE chain; no waiting here
                },
                None => { break; }
            }
        }
        for (i in 0..inflight.len()) {
            $var: u8 status <- $await inflight[i]?;           # 0 OK, 1 IOERR, 2 UNSUPP (written into the status byte first)
            q.push_used(heads[i], be.written_len(heads[i]) + 1u32)?;   # +1 for the status byte the device wrote
        }
        if (q.should_notify()) { q.notify_guest()?; }          # one interrupt for the whole batch
        q.enable_device_notifications(true);
        if (q.pending() > 0u16) { continue; }                  # lost-wakeup guard: re-check before sleeping again
    }
}
```

### 6.3 Driver-side feature negotiation (the status handshake as code)
```vetra
$fn:"negotiate_features"(&mut VirtioPciTransport t, u64 wanted) -> Result[u64, VirtioError] {
    t.mmio_write(STATUS, 1u8, 0u64)?;                                    # reset
    t.mmio_write(STATUS, 1u8, 1u64)?;                                    # ACKNOWLEDGE
    t.mmio_write(STATUS, 1u8, 1u64 | 2u64)?;                             # | DRIVER
    $var: u64 dev <- read_features(t);                                   # two selector reads (low, high)
    $var: u64 accepted <- dev & wanted;
    if ((accepted & (1u64 << 32u64)) == 0u64) { $ret Err(VirtioError::ERR_VIRTIO_FEATURE_NEGOTIATION_FAILED); }   # VERSION_1 is mandatory
    write_features(t, accepted)?;
    t.mmio_write(STATUS, 1u8, 1u64 | 2u64 | 8u64)?;                      # | FEATURES_OK
    if ((t.status() & 8u8) == 0u8) {                                     # device refused
        t.mmio_write(STATUS, 1u8, 128u64)?;                              # FAILED
        $ret Err(VirtioError::ERR_VIRTIO_FEATURE_NEGOTIATION_FAILED);
    }
    $ret Ok(accepted);
}
```

> **PENDING CONVENTION (R2-H1-02)**: fixed-size buffer value constructors `$buf[u8, N].zeroed()` / `.filled(x)` / `.from(...)`, the `$match: expr? { ... }` form with a `?` scrutinee, `read_features`/`write_features` and `STATUS` (register offset constant) are used as proposed in the gap; `$queue[T]`/`$list<...>` follow the file's existing generics spelling.

---

## 7. Typed Error Model & Edge Cases

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `VirtioError` -> `@error_band("E10940..E10959")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10940..E10959")
$enum: VirtioError : u16 {
    ERR_VIRTIO_QUEUE_FULL                    = 10940,   # no free descriptor / used ring would overflow (was QueueFull)
    ERR_VIRTIO_DESCRIPTOR_OUT_OF_BOUNDS      = 10941,   # head/next index >= queue_size, or addr+len leaves guest memory (was DescriptorOutOfBounds)
    ERR_VIRTIO_DESCRIPTOR_CHAIN_LOOP         = 10942,   # circular `next` chain (was DescriptorChainLoop)
    ERR_VIRTIO_INVALID_QUEUE_SIZE            = 10943,   # not a power of two or > 32768 (was InvalidQueueSize)
    ERR_VIRTIO_FEATURE_NEGOTIATION_FAILED    = 10944,   # FEATURES_OK cleared, VERSION_1 missing, or unsupported combination (was FeatureNegotiationFailed)
    ERR_VIRTIO_GUEST_ADDRESS_TRANSLATION_FAILED = 10945,# GPA not mapped, range spans regions, write to a read-only region (was GuestAddressTranslationFailed)
    ERR_VIRTIO_SECTOR_OUT_OF_RANGE           = 10946,   # request beyond disk_capacity_sectors (was SectorOutOfRange)
    ERR_VIRTIO_UNALIGNED_BLOCK_BUFFER        = 10947,   # O_DIRECT backend with a buffer/length not aligned to logical_block_size (was UnalignedBlockBuffer)
    ERR_VIRTIO_VHOST_USER_SOCKET_CLOSED      = 10948,   # peer closed the UNIX socket (was VhostUserSocketClosed)
    ERR_VIRTIO_DEVICE_RESET_REQUIRED         = 10949,   # DEVICE_NEEDS_RESET raised (was DeviceResetRequired)
    ERR_VIRTIO_INVALID_STATUS_TRANSITION     = 10950,   # status write violating the driver initialisation sequence
    ERR_VIRTIO_UNSUPPORTED_REQUEST           = 10951,   # unknown block request type / net control command (answered with status UNSUPP, not fatal)
    ERR_VIRTIO_MALFORMED_REQUEST             = 10952,   # layout violates the spec (writable before readable, header shorter than 16 B, missing status byte)
    ERR_VIRTIO_INDIRECT_TABLE_INVALID        = 10953,   # nested/oversized/misaligned indirect table
    ERR_VIRTIO_BACKEND_IO_ERROR              = 10954,   # TAP/io_uring/NVMe failure underneath (maps to status IOERR for block)
    ERR_VIRTIO_VHOST_USER_PROTOCOL_ERROR     = 10955,   # unexpected message, bad size/flags, missing REPLY_ACK
    ERR_VIRTIO_MEMORY_TABLE_INVALID          = 10956,   # overlapping regions, zero size, misaligned mmap offset
    ERR_VIRTIO_TRANSPORT_ERROR               = 10957,   # PCI/MMIO register access outside the defined map or wrong width
    ERR_VIRTIO_CAPABILITY_DENIED             = 10958,   # missing $cap_* token for TAP / vhost / VFIO backends
    ERR_VIRTIO_INTERNAL                      = 10959
}

$fn:"virtio_error_message"(VirtioError err) -> string;
$fn:"virtio_error_needs_device_reset"(VirtioError err) -> bool;   # true for the guest-protocol violations that must raise DEVICE_NEEDS_RESET: CHAIN_LOOP, OUT_OF_BOUNDS, MALFORMED_REQUEST, INDIRECT_TABLE_INVALID, INVALID_STATUS_TRANSITION
```

All 20 codes of the band are used. The original variants carried `u64` payloads (queue/descriptor ids) and were not `ERR_`-prefixed; they are renamed and the ids moved to the structured diagnostic (explicit-discriminant variants cannot hold payloads).


> **PENDING CONVENTION (R2-H1-04)**: conventions forbid mixing explicit discriminants with payloads (`oop-and-meta-programming.md` §enum rules), so the payload-carrying variants of the original draft keep their data in a structured error diagnostic attached to the returned `Err` (documented here as the "structured diagnostic"); a normative `$diag` attachment API for error values is not yet defined.

### Key Edge Cases
- **Descriptor Ring Wrap & Loops**: A malicious guest can craft a circular `next` index chain in the Virtqueue descriptor table (`VRING_DESC_F_NEXT`); `VirtQueue` traversal must bound chain length to `queue_size` and return `VirtioError::ERR_VIRTIO_DESCRIPTOR_CHAIN_LOOP` instead of looping infinitely. The same guest may also present a chain longer than the request needs (virtio-blk requires `>= 2` descriptors) or overlapping buffers; both are valid for the transport but device-specific code validates them.
- **Power-of-Two Queue Size**: VirtIO split and packed rings require `queue_size` to be a power of two (typically `<= 32768`); non-power-of-two sizes fail with `VirtioError::ERR_VIRTIO_INVALID_QUEUE_SIZE`.
- **Memory Barriers on Weakly-Ordered CPUs**: On ARM64/RISC-V, updating `used.ring[idx]` before incrementing `used.idx` requires a store-release barrier (`DMB ISHST` / `fence w,w`) so the guest driver never observes an incremented index pointing to uninitialized descriptor metadata. Symmetrically the device must read `avail.idx` with acquire semantics (`DMB ISHLD` / `fence r,r`) before reading `avail.ring[...]` and the descriptors. On x86-64 TSO a compiler barrier suffices, but the code uses `Atomic[u16]` `Release`/`Acquire` operations uniformly so one source is correct on every target. With `VIRTIO_F_ORDER_PLATFORM` negotiated the barriers must be real (`DMB OSHST`) because the other side is a non-CPU DMA agent.
- **Feature Bit Downgrade**: If `FEATURES_OK` is cleared by the device during negotiation (e.g., guest requests `VIRTIO_F_VERSION_1` mismatch), the driver must reset and re-negotiate without proceeding to `DRIVER_OK`.
- **Endianness**: legacy (pre-1.0) devices use guest-native endianness for ring fields; modern (`VERSION_1`) devices use little-endian always. The library supports only `VERSION_1` (legacy and transitional devices are not provided).
- **Interrupt/notification races**: the classic lost-wakeup is "driver adds a buffer after the device's last check but before it re-enables notifications". The mandated pattern is *enable notifications, then re-check the ring*. With `EVENT_IDX` use `vring_need_event(event_idx, new_idx, old_idx) = (u16)(new_idx - event_idx - 1) < (u16)(new_idx - old_idx)`.
- **DMA and confidential guests**: with `VIRTIO_F_ACCESS_PLATFORM` every buffer lives in explicitly shared (decrypted) memory; the device never reads private pages (see [`lib-virt-enclave-library.md`](lib-virt-enclave-library.md)). A device in a confidential guest MUST negotiate `ACCESS_PLATFORM` or the VMM cannot access the rings at all.
- **vhost-user reconnect**: a restarted backend re-sends `SET_MEM_TABLE`, `SET_VRING_*`; the frontend replays the saved `get_vring_base` so no in-flight request is replayed twice (inflight tracking via `VHOST_USER_F_PROTOCOL_FEATURES` / `INFLIGHT_SHMFD`).
- **Block size units**: `sector` is always in 512-byte units even when `logical_block_size = 4096`; the offset in bytes is `sector * 512` and must be a multiple of the logical block size (`ERR_VIRTIO_UNALIGNED_BLOCK_BUFFER` otherwise on direct-IO backends).
- **Balloon accounting**: PFNs in the balloon are always in 4 KiB units regardless of the guest page size (`VIRTIO_BALLOON_PFN_SHIFT = 12`); a guest with 64 KiB pages sends 16 PFNs per page.

---

## 8. Thread-Safety, Ownership, Execution Class & Complexity Summary

| Component | Thread-Safety | Ownership / Lifetime | Time Complexity | Exec |
| :--- | :--- | :--- | :--- | :-: |
| `VirtQueue` / `SplitVirtqueue` / `PackedVirtqueue` | Single-producer / single-consumer per queue without extra locks (one device routine owns the used side, the guest owns the available side) | Borrows guest GPA memory region | $O(1)$ per descriptor pop/push; $O(L)$ per chain of length `L` | COMPUTE; `wait_for_kick` ASYNC |
| `GuestMemoryMap` | Immutable region table swapped atomically on `SET_MEM_TABLE`; reads wait-free | Owns region table; regions borrow VMM memory | $O(\log R)$ translate | COMPUTE |
| `VirtioPciTransport` | Register accesses serialized by the vCPU exit that carries them (one writer); queue threads read an immutable `QueueConfig` snapshot | Owns device config + status | $O(1)$ per register access | COMPUTE |
| `VirtioNetDevice` | Independent TX and RX queue locks (supports multiqueue RSS) | Owns TAP/AF_XDP backend handle | $O(1)$ per packet descriptor | ASYNC loop; `tx_poll`/`rx_inject` COMPUTE |
| `VirtioBlockDevice` | Per-request-queue mutex + async completion ring (`io_uring`) | Owns backing image FD / block device | $O(1)$ submission; I/O bound | ASYNC |
| `VirtioBalloonDevice` | Single device routine | Owns balloon page set (PFN bitmap) | $O(P)$ per inflate/deflate of `P` pages | COMPUTE; stats ASYNC |
| `VhostUserClient` | Serialized control-plane Unix socket; lock-free dataplane kick/call eventfds | Owns Unix stream + memfd region table | $O(1)$ per vring kick; control messages one RTT each | ASYNC |

---

## 9. Equivalent Features in Other Languages / Systems

| Concept | Vetra (`lib::virt::virtio`) | C | C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Split Virtqueue | `SplitVirtqueue` | QEMU `hw/virtio/virtio.c`, Linux `virtio_ring.c` | `cloud-hypervisor` C++ FFI | Prototype only | `virtio-queue` (`rust-vmm`) | N/A |
| Packed Virtqueue | `PackedVirtqueue` | Linux `virtio_ring.c` packed paths, DPDK `virtio_rxtx_packed.c` | DPDK | N/A | `virtio-queue` (packed in progress) | N/A |
| VirtIO-Net device | `VirtioNetDevice` | QEMU `virtio-net.c` | DPDK `librte_vhost` | `scapy` TAP | `vhost-user-net`, Firecracker `virtio/net` | N/A |
| VirtIO-Blk device | `VirtioBlockDevice` | QEMU `virtio-blk.c` | SPDK `vhost_blk` | N/A | `block` (`rust-vmm`), Firecracker `virtio/block` | N/A |
| VirtIO-balloon | `VirtioBalloonDevice` | QEMU `virtio-balloon.c` | N/A | N/A | Firecracker balloon | N/A |
| virtio-vsock | `VirtioVsockDevice` | Linux `vhost/vsock.c`, QEMU `vhost-vsock` | N/A | `socket.AF_VSOCK` (client side) | Firecracker vsock, `vhost-vsock` | N/A |
| vhost-user backend | `VhostUserClient` | `libvhost-user` | DPDK `rte_vhost_driver` | `vhost_user` scripts | `vhost` / `vhost-user-backend` | N/A |
| PCI / MMIO transport | `VirtioPciTransport` | QEMU `virtio-pci.c`, Linux `virtio_pci_modern.c` | N/A | N/A | `virtio-device` | N/A |
| Guest memory map | `GuestMemoryMap` | QEMU `MemoryRegion`/`address_space` | N/A | N/A | `vm-memory` `GuestMemoryMmap` | N/A |

Not provided: legacy/transitional (pre-1.0) devices and the legacy PCI I/O BAR layout, virtio-gpu / virtio-input / virtio-fs / virtio-scsi / virtio-mem / virtio-crypto (specified as future device modules; their transport machinery is complete here), virtio-over-CCW (s390x), vDPA hardware offload management (`vhost-vdpa` is reachable through `VhostUserClient`-compatible fds only), and SR-IOV device assignment (VFIO, see [`std-driver-library.md`](../../std/systems/std-driver-library.md)).

---

## 10. Performance & Platform Notes
- **Event Index Suppression (`VIRTIO_RING_F_EVENT_IDX`)**: Enabling `EVENT_IDX` suppresses unnecessary `eventfd` kick/call interrupts while a ring is actively draining, reducing VM exits by 5x–20x under high-throughput network/block workloads.
- **Packed Virtqueues (`VIRTIO_F_RING_PACKED`)**: VirtIO 1.1 packed rings consolidate `desc`, `avail`, and `used` into a single 16-byte descriptor array, improving L1 cache locality on both x86_64 and ARM64 (one cache line per 4 descriptors, one write per completion instead of two).
- **Zero-Copy `vhost-user` + Hugepages**: Sharing guest RAM via `memfd` backed by 2 MiB hugepages lets external DPDK/SPDK backends DMA directly into guest buffers with zero VMM process copies.
- **Batching**: poll budget 256 packets per wake-up for net, drain-then-submit for block; one `irqfd` write per batch (with EVENT_IDX the guest may be woken only every N completions). In-order devices (`VIRTIO_F_IN_ORDER`) can complete a batch with a single used write.
- **Offloads**: with `CSUM`/`HOST_TSO4/6`/`GUEST_TSO4/6` negotiated and a `IFF_VNET_HDR` TAP, 64 KiB GSO frames cross the ring as one descriptor chain, giving `>10 Gb/s` single-stream throughput; without offloads the library segments in software (`~3x` CPU).
- **Multiqueue**: `queue_pairs = vCPU count` with per-queue MSI-X vectors, each pinned to its vCPU; the TAP is created with `IFF_MULTI_QUEUE`; RSS is delegated to the kernel (`TUNSETSTEERINGEBPF`) or the control-queue `VIRTIO_NET_CTRL_MQ` command.
- **io_uring block backend**: registered buffers + fixed files + `IORING_SETUP_SQPOLL` achieve `~1 M IOPS` per queue on NVMe at depth 128 with `O_DIRECT`; plain `preadv` thread pools top out around `150-300 k IOPS`.
- **Architectures**: ring code is identical on x86-64 and ARM64; only the barrier lowering differs (see §7); PCI transport is available on both, the MMIO transport is the default on ARM64 `virt`-style machines and on microVMs (no PCI bus).

---

## 11. Testing & Benchmark Guidance

- Mandatory test matrix: (1) descriptor chain loop and out-of-bounds rejection (fuzzed ring contents), (2) status-handshake conformance (every illegal transition rejected), (3) split and packed ring wrap-around at `queue_size`, `2*queue_size` and `65536` indices, (4) EVENT_IDX `need_event` truth table, (5) virtio-blk request layouts (read, write, flush, discard, write-zeroes, get-id, malformed), (6) virtio-net MRG_RXBUF with frames larger than one buffer, (7) vhost-user message-sequence replay against a recorded `libvhost-user` session, (8) balloon inflate/deflate with 64 KiB guest pages.

```vetra
$test: "virtio_block_sector_geometry" {
    $var: VirtioBlockDevice blk <- VirtioBlockDevice.new(4096u64);
    assert(blk.sector_size == 512u32 && blk.disk_capacity_sectors == 4096u64);
}

$test: "descriptor_chain_loop_is_detected" {
    $var: GuestMemoryMap mem <- GuestMemoryMap.new();
    mem.add_region(0u64, 1u64 << 20u64, host_buf_addr(), false).unwrap();
    $var: VirtQueue q <- VirtQueue.with_config(split_cfg(8u16), &mem).unwrap();
    write_desc(&mem, 0u16, VringDesc(addr: 0x1000u64, len: 16u32, flags: 1u16, next: 1u16));   # NEXT
    write_desc(&mem, 1u16, VringDesc(addr: 0x2000u64, len: 16u32, flags: 1u16, next: 0u16));   # NEXT -> back to 0
    publish_avail(&mem, 0u16);
    assert(q.pop(&mem).unwrap_err() == VirtioError::ERR_VIRTIO_DESCRIPTOR_CHAIN_LOOP);
}

$test: "status_handshake_rejects_skipped_driver_bit" {
    $var: VirtioPciTransport t <- VirtioPciTransport.new(2u32, (1u64 << 32u64), 1u16);
    t.mmio_write(STATUS, 1u8, 1u64).unwrap();                                 # ACKNOWLEDGE
    assert(t.mmio_write(STATUS, 1u8, 1u64 | 8u64).unwrap_err() == VirtioError::ERR_VIRTIO_INVALID_STATUS_TRANSITION);   # FEATURES_OK before DRIVER
}

$test: "event_idx_need_event_truth_table" {
    assert(vring_need_event(5u16, 6u16, 5u16));      # moved past the event index
    assert(!vring_need_event(9u16, 6u16, 5u16));
    assert(vring_need_event(0xFFFFu16, 1u16, 0xFFFEu16));   # wrap-around
}

$bench: "virtio_net_frame_tx"(iterations: 1000000, warmup: 10000) {
    black_box(net_dev.tx_poll(&mem, 256u32));
}
$bench: "virtio_blk_4k_randread_depth128"(iterations: 100000, warmup: 1000) {
    black_box(blk.handle_request(chain_4k_read(), &mem).await_blocking_in_test());
}
```

> **PENDING CONVENTION (R2-C3-02)**: `h.await_blocking_in_test()` (test/bench bodies only) is the shared test-only blocking wait on a `$handle[T]`. `host_buf_addr`, `split_cfg`, `write_desc`, `publish_avail`, `vring_need_event` and `STATUS` are test-support helpers/constants (`vring_need_event` is also exported by the library as a pure function).

- Benchmark virtio-net TX/RX packet rate (Mpps) and latency (us) per core, virtio-blk IOPS and p99 latency at depth 1/32/128, kick-suppression ratio under load, and vhost-user round-trip control latency.

---

## 12. Addendum: Module `$export` Surface

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { VirtioError };
    $fn: { virtio_error_message, virtio_error_needs_device_reset, vring_need_event, process_virtio_tx_and_blk }
}
```
