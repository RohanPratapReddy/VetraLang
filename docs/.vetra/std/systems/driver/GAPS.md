# std-driver-library: coverage by `std/systems/driver`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the payload carrying variants are codes only; `ERR_DRIVER_NOT_SUPPORTED` is answered where a feature is really absent (a DMA mask above the platform, no PME or ASPM support, FLR capability absent, no ATS in the domain, device without MSI, overlays with fixup nodes, mknod without CAP_MKNOD); `ERR_DRIVER_SRIOV_UNSUPPORTED` when the SR-IOV capability is absent or the VF count exceeds TotalVFs |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | bit fields, register access types, MMIO bounds, PCI BDF and BAR decoding, DMA mask and ring arithmetic, ISR vector |
| export manifest | done | symbol names and kinds in `surface` |
| model | done | `model` part (language level nine): MMIO region, register block (reset values, write-field-only, decoded dump), driver registry with probe closures, devres, PCI config model, DMA ring and allocator, IOMMU table (ATS, PASID table, fault handler, statistics), interrupt controller (in-service state, acknowledge, latched interrupts, synchronize, storm detection), power, ioctl codec, clock |
| MMIO and port I/O bridge (`mmio`) | done | `MmioWindow` over a simulated device buffer or a real mapping (sysfs `resourceN`, `resourceN_wc`, any mappable file), checked 8/16/32/64 bit accesses, explicit byte order, fences (mfence, sfence, lfence), `memcpy_toio`/`memcpy_fromio` copies; `PortIo` over `/dev/port` (real in/out instructions executed by the kernel) or a simulated port table |
| device object (`device`) | done | identity, resources, DMA mask against the platform limit, driver data, device log ring, managed resources released last in first out (mapped memory, IRQ, coherent buffers, named clocks and resets, custom actions), a device built from a real PCI function in sysfs |
| PCI and PCI Express (`pci`) | done | config space over sysfs or a simulated image (BAR write behaviour and write-one-to-clear registers can be simulated), standard and extended capability walks with loop guards, BAR decode and sizing, MSI and MSI-X programming, `alloc_irq_vectors` order, link status, D3hot to D0, FLR, ASPM and L1 substates, config save and restore, PME, AER read and clear and masks, SR-IOV enable and disable with VF routing ids, ATS, PASID, DPC, probe with configuration request retry |
| DMA (`dma`) | done | coherent buffers under the device mask with CPU/device ownership hand over, secret zeroization, streaming map with software IOTLB bounce buffers in every direction, scatter-gather mapping through an IOMMU domain, pools with alignment and boundary rules, physical addresses from `/proc/self/pagemap`, fences |
| hotplug (`hotplug`) | done | kernel uevent socket events classified as insertion, orderly removal, surprise removal, link down; eject through sysfs `remove`; bus rescan; the document's `$stream` is a poll call |
| character devices (`chardev`) | done | `_IOC` decoding checked against Linux header values, device table with range conflicts and ioctl dispatch, `mknod` node creation |
| VFIO (`vfio`) | subset | container, group, device descriptor, region mapping, interrupt eventfd, DMA map and unmap, reset: written to `linux/vfio.h`; the byte layouts and the container API check are tested here, the device flow needs an IOMMU group bound to vfio-pci (not on this host, reported as SKIP) |
| USB (`usb`) | done | descriptor parsers checked against `lsusb -v` of the real devices, usbfs transfers, URB submission, sysfs enumeration, hotplug watch and uevent parser; see the status below |
| device tree (`device_tree`) | done | FDT parser with all validations, cells and `ranges`, interrupt routing, FDT writer, overlay merge; overlays with `__fixups__` or `__local_fixups__` answer `ERR_DRIVER_NOT_SUPPORTED`; tables are fixed size (64 nodes, 256 properties, 16 levels) |
| ACPI (`acpi`) | done | `_CRS` descriptor decoder, `_DSD` AML decoder, sysfs access (HID, modalias, `_STA`, tables), power on through the runtime PM interface; the host DSDT has no `_DSD`, so that decoder is tested on built AML only |
| platform (`platform`) | done | device tree and ACPI enumeration, clock and reset handles through phandle cells, clock rates from `clock-frequency` and fixed-factor clocks; a provider with neither reports rate 0 (a real clock driver is needed) |
| host helpers (`host`) | done | file, sysfs, positioned I/O, ioctl, mmap, directory listing, anonymous low memory, pagemap translation, sleeps |
| not built, language | blocked | the document returns `$handle[...]` futures, `$stream`, `$list`, `Option`, classes and traits (`Driver`, `DeviceId` wildcards as `Option[u32]`): the module uses status integers, out parameters, closures, struct handles and caller-owned tables; see `docs/std/language-feature-requests.md` (driver section) |
| not built, scope | blocked | devices that need real clock or regulator drivers, IOMMU hardware page-table commits (the domain is a table model), USB isochronous streaming beyond URB submission, device tree overlays with fixups |

Rigorous pass done (tests/stdlib/systems): seeded differential corpora against an independent oracle for every pure function with no hidden state, every error code and band edge against the document, overflow edge cases of the bounds checks (fixed), byte buffer fuzz where the module has slice functions, and mutation_check.sh (run before the sub-modules were added). Small known-answer tests of every sub-module are in `tests/stdlib/systems/driver`; the rigorous pass over them is the final pass.

## Host test status

Run on this host (a KVM guest, i440FX with virtio devices, no IOMMU, no PCIe): real and checked against independent sources: port I/O through `/dev/port` (CMOS year register against `/proc/driver/rtc`), mapping of an executable (ELF magic) and of a virtio BAR, the real configuration space of `0000:00:03.0` against the `lspci -xxx` and `lspci -vv` output (vendor, class, subsystem, capability list with MSI-X at 0x98, MSI-X table BAR and count), BARs and IRQ of the same function against `lspci -v` (I/O 0xc5a0 size 32, memory 4 KiB, 64 bit prefetchable 16 KiB), BAR sizes from the sysfs resource table, a real kernel uevent (writing `add` to the `uevent` file makes the kernel emit an add event that the socket delivers), `mknod` of nodes with the numbers of `/dev/zero` and `/dev/null` read back, `/proc/self/pagemap` physical addresses, the VFIO container API version, USB descriptors against `lsusb -v` and sysfs, ACPI `_CRS` buffers against `/sys/bus/pnp`.
Simulated (no hardware of that kind here, the logic is exercised on images built from the specification layouts): PCI Express capabilities, MSI, MSI-X, FLR, ASPM, AER, SR-IOV, ATS, PASID, DPC, power management registers, BAR sizing writes, DMA bounce (a low anonymous mapping stands in for a bounce arena), IOMMU domains.
Reported as SKIP with the reason: VFIO device flow (no IOMMU group on this host), USB reset, clear halt and set configuration, successful bulk transfers (the host's only USB devices are bound to kernel drivers and must not be disturbed). Configuration writes on the live function are not made (a reset, MSI or FLR on a running virtio device would break the VPS); those paths run on simulated images.

## Container adapters (part `container`)

| Item | Status | Notes |
| :--- | :--- | :--- |
| adapters driver_request, driver_reply | done | round trip, truncation, hostile count, wrong schema, every bit flip refused through seal and encryption (test `driver_container`) |
| in memory model structs of the module | not touched | owner decision: the container is not the in memory representation |
| public key signature trailer, compression | not built | belongs to the container module |
