# UNIVERSAL PARAVIRTUALIZED VIRTIO PACKAGE SPECIFICATION: `$lib::virt::virtio`

## 1. Architectural Overview & Virtqueue Protocols
The `$lib::virt::virtio` standard library implements the VirtIO v1.2 paravirtualization standard. It defines high-throughput, zero-copy communication rings between guest operating systems and host hypervisors. The library provides implementations of split virtqueue rings, packed virtqueue rings, event notification file descriptors (`ioeventfd` and `irqfd`), and core paravirtualized devices including `virtio-net` (network interface), `virtio-blk` (block storage), and `virtio-balloon` (memory balancing).

### Virtqueue Split Ring Architecture
```
+-------------------------------------------------------------------+
| 1. Descriptor Table (vring_desc[QueueSize])                       |
|    - [addr: $u64, len: $u32, flags: $u16, next: $u16]             |
+-------------------------------------------------------------------+
| 2. Available Ring (vring_avail)                                   |
|    - [flags: $u16, idx: $u16, ring[QueueSize]: $u16, used_event]   |
+-------------------------------------------------------------------+
| 3. Used Ring (vring_used)                                         |
|    - [flags: $u16, idx: $u16, ring[QueueSize]: {id, len}]         |
+-------------------------------------------------------------------+
```

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::virt::virtio`, package `"lib.virt.virtio"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.virt.virtio" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
- **VirtIO `irqfd` / MSI-X Doorbell Bridge**: Guest `irqfd` and `ioeventfd` interrupt delivery bridges directly to `VirtualIrqLine`, `MsiXTable`, and `SoftIrqDispatcher` in [`$std::interrupts`](../../std/systems/std-interrupts-library.md).
---

## 2. Core Struct Definitions

````vetra
$package: $lib::virt::virtio;

// Descriptor Table Entry (Split Ring)
$struct: VringDesc {
    $field: addr: $u64;     // Guest physical address of buffer
    $field: len: $u32;      // Buffer length in bytes
    $field: flags: $u16;    // VRING_DESC_F_NEXT (1), VRING_DESC_F_WRITE (2), VRING_DESC_F_INDIRECT (4)
    $field: next: $u16;     // Next descriptor index in buffer chain
}

// Available Ring Buffer (Guest -> Host requests)
$struct: VringAvail {
    $field: flags: $u16;
    $field: idx: $u16;
    $field: ring: [$u16; 256];
    $field: used_event: $u16;
}

$struct: VringUsedElem {
    $field: id: $u32;       // Index of head descriptor
    $field: len: $u32;      // Number of bytes written by device
}

// Used Ring Buffer (Host -> Guest completed responses)
$struct: VringUsed {
    $field: flags: $u16;
    $field: idx: $u16;
    $field: ring: [VringUsedElem; 256];
    $field: avail_event: $u16;
}

// VirtIO Network Header (virtio-net)
$struct: VirtioNetHeader {
    $field: flags: $u8;
    $field: gso_type: $u8;
    $field: hdr_len: $u16;
    $field: gso_size: $u16;
    $field: csum_start: $u16;
    $field: csum_offset: $u16;
    $field: num_buffers: $u16;
}

// VirtIO Block Storage Request (virtio-blk)
$struct: VirtioBlockRequest {
    $field: req_type: $u32; // 0=READ, 1=WRITE, 4=FLUSH, 8=DISCARD
    $field: reserved: $u32;
    $field: sector: $u64;   // LBA starting sector (512-byte blocks)
    $field: status: $u8;    // 0=OK, 1=IOERR, 2=UNSUPP
}
````

---

## 3. Virtqueue Buffer Cycle State Machine

Every state in the Virtqueue buffer lifecycle is defined strictly as an individual `$struct`.

````vetra
$package: $lib::virt::virtio;

$struct: $state_vq_idle {
    $field: vq_id: $u16;
    $field: queue_size: $u16;
    $field: free_head: $u16;
}

$struct: $state_vq_desc_allocated {
    $field: vq_id: $u16;
    $field: head_idx: $u16;
    $field: chained_count: $u16;
    $field: buffer_bytes: $u32;
}

$struct: $state_vq_available_pushed {
    $field: vq_id: $u16;
    $field: avail_idx: $u16;
    $field: head_idx: $u16;
    $field: doorbell_kicked: $bool;
}

$struct: $state_vq_device_processing {
    $field: vq_id: $u16;
    $field: head_idx: $u16;
    $field: dma_bytes_transferred: $u32;
    $field: processing_timestamp: $u64;
}

$struct: $state_vq_used_committed {
    $field: vq_id: $u16;
    $field: used_idx: $u16;
    $field: transferred_bytes: $u32;
    $field: irq_asserted: $bool;
}

$struct: $state_vq_packed_wrapped {
    $field: vq_id: $u16;
    $field: wrap_counter: $bool;
    $field: ring_epoch: $u64;
}

$stmac: virtqueue_buffer_cycle_fsm {
    $initial: $state_vq_idle;

    $transition: $state_vq_idle -> $state_vq_desc_allocated;
    $transition: $state_vq_desc_allocated -> $state_vq_available_pushed;
    $transition: $state_vq_available_pushed -> $state_vq_device_processing;
    $transition: $state_vq_device_processing -> $state_vq_used_committed;
    $transition: $state_vq_used_committed -> $state_vq_idle;
}
````

---

## 4. VirtIO Paravirtualization Classes & Devices

````vetra
$package: $lib::virt::virtio;

// Core Virtqueue Ring Buffer Manager
$class: VirtQueue {
    $field: queue_id: $u16;
    $field: queue_size: $u16;
    $field: last_avail_idx: $u16;
    $field: last_used_idx: $u16;
    $field: desc_table_gpa: $u64;
    $field: avail_ring_gpa: $u64;
    $field: used_ring_gpa: $u64;
    $field: eventfd_kick: $i32;
    $field: eventfd_irq: $i32;

    $fn: new(id: $u16, size: $u16) -> VirtQueue {
        $return VirtQueue {
            queue_id: id,
            queue_size: size,
            last_avail_idx: 0,
            last_used_idx: 0,
            desc_table_gpa: 0,
            avail_ring_gpa: 0,
            used_ring_gpa: 0,
            eventfd_kick: -1,
            eventfd_irq: -1
        };
    }

    $fn: configure_rings(&mut self, desc_gpa: $u64, avail_gpa: $u64, used_gpa: $u64) {
        self.desc_table_gpa = desc_gpa;
        self.avail_ring_gpa = avail_gpa;
        self.used_ring_gpa = used_gpa;
    }

    $fn: pop_available_descriptor(&mut self) -> $u16 {
        // Read avail_ring.ring[last_avail_idx % queue_size]
        $let head = self.last_avail_idx % self.queue_size;
        self.last_avail_idx += 1;
        $return head;
    }

    $fn: push_used_element(&mut self, head_id: $u32, written_len: $u32) {
        // Write used_ring.ring[last_used_idx % queue_size] = {head_id, written_len}
        self.last_used_idx += 1;
    }
}

// VirtIO Network Device (virtio-net)
$class: VirtioNetDevice {
    $field: mac_address: [$u8; 6];
    $field: rx_queue: VirtQueue;
    $field: tx_queue: VirtQueue;
    $field: rx_packets_total: $u64;
    $field: tx_packets_total: $u64;

    $fn: new(mac: [$u8; 6]) -> VirtioNetDevice {
        $return VirtioNetDevice {
            mac_address: mac,
            rx_queue: VirtQueue::new(0, 256),
            tx_queue: VirtQueue::new(1, 256),
            rx_packets_total: 0,
            tx_packets_total: 0
        };
    }

    $fn: transmit_frame(&mut self, frame_data: $bin) -> $bool {
        $let head_idx = self.tx_queue.pop_available_descriptor();
        // DMA copy frame payload to guest descriptor buffers
        self.tx_packets_total += 1;
        self.tx_queue.push_used_element(head_idx as $u32, frame_data.len() as $u32);
        $return $true;
    }

    $fn: receive_frame(&mut self, frame_data: $bin) -> $bool {
        $let head_idx = self.rx_queue.pop_available_descriptor();
        self.rx_packets_total += 1;
        self.rx_queue.push_used_element(head_idx as $u32, frame_data.len() as $u32);
        $return $true;
    }
}

// VirtIO Block Storage Device (virtio-blk)
$class: VirtioBlockDevice {
    $field: request_queue: VirtQueue;
    $field: disk_capacity_sectors: $u64;
    $field: sector_size: $u32;
    $field: read_ops: $u64;
    $field: write_ops: $u64;

    $fn: new(sectors: $u64) -> VirtioBlockDevice {
        $return VirtioBlockDevice {
            request_queue: VirtQueue::new(0, 128),
            disk_capacity_sectors: sectors,
            sector_size: 512,
            read_ops: 0,
            write_ops: 0
        };
    }

    $fn: process_io_request(&mut self, req: VirtioBlockRequest, buffer: &mut $bin) -> $u8 {
        $match req.req_type {
            0 => { // READ
                self.read_ops += 1;
                $return 0; // OK
            },
            1 => { // WRITE
                self.write_ops += 1;
                $return 0; // OK
            },
            4 => { // FLUSH
                $return 0; // OK
            },
            _ => {
                $return 2; // UNSUPPORTED
            }
        }
    }
}

// VirtIO Dynamic Memory Balloon Device (virtio-balloon)
$class: VirtioBalloonDevice {
    $field: inflate_queue: VirtQueue;
    $field: deflate_queue: VirtQueue;
    $field: current_balloon_pages: $u64;
    $field: target_balloon_pages: $u64;

    $fn: new() -> VirtioBalloonDevice {
        $return VirtioBalloonDevice {
            inflate_queue: VirtQueue::new(0, 128),
            deflate_queue: VirtQueue::new(1, 128),
            current_balloon_pages: 0,
            target_balloon_pages: 0
        };
    }

    $fn: set_target_pages(&mut self, target: $u64) {
        self.target_balloon_pages = target;
    }
}
````

---

## 5. Formal Public Export Taxonomy

````vetra
$package: $lib::virt::virtio;

$export: {
    $struct: {
        VringDesc,
        VringAvail,
        VringUsedElem,
        VringUsed,
        VirtioNetHeader,
        VirtioBlockRequest,
        $state_vq_idle,
        $state_vq_desc_allocated,
        $state_vq_available_pushed,
        $state_vq_device_processing,
        $state_vq_used_committed,
        $state_vq_packed_wrapped
    },
    $stmac: {
        virtqueue_buffer_cycle_fsm
    },
    $class: {
        VirtQueue,
        VirtioNetDevice,
        VirtioBlockDevice,
        VirtioBalloonDevice
    }
}
````

---

## 6. Paravirtualized VirtIO Network & Block Pipeline Example

````vetra
at $env:$path::$installed <- "lib.virt.virtio" get {
    "VirtioNetDevice", "VirtioBlockDevice", "VirtioBlockRequest"
}

$fn: process_virtio_tx_and_blk(frame: $bin) -> $bool {
    $let mut net_dev = VirtioNetDevice::new([0x52, 0x54, 0x00, 0x12, 0x34, 0x56]);
    $let tx_ok = net_dev.transmit_frame(frame);
    $let mut blk_dev = VirtioBlockDevice::new(2097152);
    $return tx_ok && blk_dev.sector_size == 512;
}
````
