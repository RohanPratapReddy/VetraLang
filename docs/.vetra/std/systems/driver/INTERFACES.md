# driver: interfaces and conventions

Facade `../driver.vtra`, parts `errors`, `fsm`, `logic`, `model`, `surface`, `container` and the sub-modules `host`, `mmio`, `device`, `pci`, `dma`, `hotplug`, `chardev`, `vfio`, `usb`, `device_tree`, `acpi`, `platform` in this folder. Import `$import: $stdlib::driver;` (compile with `--root stdlib=<vetra>/std/systems`). Specification: `docs/std/systems/std-driver-library.md`. Covers driver model, MMIO, PCI, USB, platform, DMA, IRQ, IOMMU, PM, chardev. The code calls the operating system (Linux x86_64 `$sys_call`) for sysfs, `/dev/port`, mmap, ioctl, netlink and `mknod`; every real backend has a simulated twin so that the logic is tested without hardware.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, driverError]` | `int64` status, 0 success, else the registered band code (`ERR_*` constants in `errors`); functions that answer an index, length or count return the negated band code on failure (stated in each file header); the model part uses the `DrvRes[T]` enum | generics and payload enums |
| `$handle[...]`, `$stream[...]` | synchronous calls and poll calls (`hotplug_manager_next`, `usb_host_watch_poll`) | async handles and streams |
| `Option[T]`, `$list[T]` | status plus out parameter, caller-owned arrays and counts | generics |
| classes with methods | functions `<class_snake>_<method>(...)` over caller-owned state structs (`&DeviceModel`, `&PciCfgX`, `&MmioWindow`, ...) | classes and handles |
| `$stmac` machine | state and event id constants and `driver_fsm_next(state, event)`, 255 for no transition; guards are the caller's | state machine support |
| enum payload variants | codes only | payload enums |
| floating point values | integers (fixed point as named in each function comment) | floats |

Manifest: `*_symbol_name(i)` and `*_symbol_kind(i)` list the 72 exported symbols of the document. No function answers a fixed not-supported status in place of work.

Model part (`model`, level nine): MMIO region, register block, driver registry with probe closures, devres, PCI config space (256 bytes), DMA ring and allocator, IOMMU domain, interrupt controller, power, ioctl codec, clock. Calls take the model state struct by reference (`&State`), fallible calls return the module result enum (`<Mod>Res[T]`, `Ok` or `Err(code)`) with `*_res_or` / `*_res_code` helpers; callbacks are closures. Tests import at `$lang: 9`.

## Sub-modules (each a folder with its own `vpi.vtra`)

| Folder | Content |
| :--- | :--- |
| `host` | `driver_host_*`: open, read and write files, `pread` and `pwrite`, `ioctl`, `mmap` and `munmap`, sysfs number and text attributes, directory listing into NUL separated names, `driver_host_mmap_low` (anonymous memory below 4 GiB), `driver_host_virt_to_phys` (pagemap), sleeps, little endian field helpers, `driver_host_join3` path builder; `_b` forms take NUL terminated byte paths |
| `mmio` | `MmioWindow` (`mmio_window_over`, `mmio_window_map_file`, `mmio_window_read`, `mmio_window_write`, `mmio_region_ext_*` checked, byte order, fence, copy and map_wc forms), `PortIo` (`port_io_open_host`, `port_io_open_sim`, `port_io_in`, `port_io_out`) |
| `device` | `DeviceModel` (resources, DMA mask, driver data, log, managed resources, `device_model_remove`), `device_model_from_pci`, `devres_*`, `device_clock_define`, `device_reset_define` |
| `pci` | `PciCfgX` over sysfs or a simulated image (`pci_cfg_load_sysfs`, `pci_cfg_sim`, `pci_cfg_sim_bar`, `pci_cfg_sim_w1c`, `pci_cfg_read`, `pci_cfg_write`), capabilities, BARs (`pci_bar_decode`, `pci_cfg_size_bar`, `pci_device_map_bar`), interrupts (`pci_device_ext_enable_msi`, `pci_device_enable_msix`, `pci_device_ext_alloc_irq_vectors`), power (`pci_device_ext_link_status`, `pci_device_ext_set_power_state_d0`, `pci_device_ext_reset_flr`, `power_manager_*`), advanced (`pci_advanced_*`), probe (`pci_device_probe`, `pci_probe_vendor_retry`) |
| `dma` | `CoherentBuf` and `dma_allocator_*` (coherent, sync, fence), `DmaMaps` streaming mapping with bounce, scatter-gather mapping into an `IommuDomain`, `DmaPool` |
| `hotplug` | `HotplugSub`, `HotplugEvent`, `hotplug_manager_subscribe`, `hotplug_manager_next`, `hotplug_parse_uevent`, `hotplug_manager_request_eject` (root path ends with a slash), `hotplug_manager_rescan` |
| `chardev` | `char_device_decode_ioctl`, `CharTable`, `char_device_register`, `char_device_ioctl`, `char_device_node_create` |
| `vfio` | `VfioDev`, `vfio_container_open`, `vfio_device_open`, `vfio_device_map_region`, `vfio_device_irq_eventfd`, `vfio_device_dma_map`, `vfio_device_reset`, byte encoders for the ioctl arguments |
| `usb`, `device_tree`, `acpi`, `platform` | see their file headers: tables are caller-owned structs (`Fdt`, `UsbConfigDesc`, `AcpiResources`, `UsbWatch`), the device tree blob is passed to every device tree call |

## Container adapters

Part `container` (`driver_container_<record>_encode(lim, fields..., body, dst, start, &end)` and `_decode(lim, buf, start, &fields..., &end)`; binary and text fields take a slice and return `<field>_len`). `body` is the caller's scratch buffer. Records: driver_request, driver_reply. First two children: schema name (text) and version (uint 1).
