# NVIDIA Consumer GPU Tensor Core Unlock Reference (`Zagitta/gpu-unlock`)

This reference documents the open-source [Zagitta/gpu-unlock](https://github.com/Zagitta/gpu-unlock) project for users running local AI workloads (LLMs, ComfyUI, Stable Diffusion, PyTorch training) on consumer NVIDIA GeForce RTX 20, 30, and 40 series GPUs.

> **Important:** This technique is intentionally documented as an **optional, advanced reference** rather than included in `optimize-workstation.ps1`. On Windows, it requires UEFI pre-boot execution and disabling Secure Boot, which conflicts with managed enterprise policies and the 1-command rollback guarantee of the automated scripts.

---

## 1. What It Does

On consumer GeForce RTX GPUs (Turing RTX 20, Ampere RTX 30 such as the RTX 3060 12GB, and Ada Lovelace RTX 40), NVIDIA artificially caps Tensor Core throughput for **FP16, BF16, and TF32 matrix math (with FP32 accumulation)** to **half the rate** of equivalent workstation/enterprise GPUs sharing the same silicon.

`Zagitta/gpu-unlock` lifts this cap by writing to the GPU's hardware speed-selection registers during early boot **before** the official NVIDIA driver initializes:
- **No VBIOS flashing required** (avoids permanently bricking the card).
- **No binary patching of NVIDIA drivers.**

---

## 2. Real-World Workload Impact

| Workload | Expected Impact | Why |
| :--- | :--- | :--- |
| **LLM Prompt Processing / Prefill** | **+25% to ~2x faster** | Compute-bound dense Tensor Core matrix multiplications (GEMM). |
| **Image Generation (ComfyUI / SD / Flux)** | **+25% to +55% faster** | Heavy FP16/BF16 Tensor Core utilization during UNet/DiT denoising. |
| **LLM Token Generation (Single-Batch)** | **Minimal / No change** | Typically bottlenecked by VRAM memory bandwidth, not Tensor compute. |
| **PC Gaming (DirectX / Vulkan)** | **No FPS increase** | Games primarily use standard FP32/INT shaders rather than enterprise FP32-accumulate Tensor ops. |

---

## 3. Linux vs. Windows Support

### Linux (Native Support)
The official repository targets Linux via an early-boot kernel module (`initramfs` / DKMS) loaded before `nvidia.ko`:
```bash
git clone https://github.com/Zagitta/gpu-unlock
cd gpu-unlock
make install
# Add `gpu_unlock.targets=all` to your Linux kernel boot parameters (GRUB / systemd-boot) and reboot.
```

### Windows 10/11 & WSL2 (Community UEFI Pre-Boot Workaround)
- `Zagitta/gpu-unlock` does **not** run natively inside Windows OS because Windows initializes the GPU driver earlier in the boot path.
- Community ports (such as UEFI payload loaders booted from a **FAT32 USB drive**, e.g., `nv-uefi-unlocker` / `Windows-GPU-UNLOCK`) execute the register unlock in the UEFI pre-boot environment before chain-loading Windows Boot Manager.
- **WSL2 Note:** Because WSL2 shares the Windows host GPU driver (`dxgkrnl`), WSL2 only benefits if the GPU registers were unlocked prior to Windows booting.

---

## 4. Risks & Prerequisites Before Trying

1. **Secure Boot Must Be Disabled:** UEFI pre-boot EFI payloads are unsigned and will not execute with Secure Boot enabled. (Note: Certain competitive anti-cheat systems such as Riot Vanguard require Secure Boot on Windows 11).
2. **Higher Power Draw & Heat:** Running Tensor Cores at full uncapped throughput increases sustained GPU power draw and heat under AI loads. Monitor temperatures (`nvidia-smi`) and ensure adequate case airflow and PSU headroom.
3. **Never Use on Managed Company PCs:** Do not disable Secure Boot or boot third-party EFI payloads on corporate workstations protected by BitLocker or enterprise MDM policies.
