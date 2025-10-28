# Fix Nested VirtualBox Issue

## Problem
You're trying to run VirtualBox (via Vagrant) inside a VirtualBox VM, which causes the error:
```
VERR_VMX_IN_VMX_ROOT_MODE - VirtualBox can't operate in VMX root mode
```

## Solution 1: Disable KVM in Guest VM (Quick Fix)

**Inside your VM (oel-bour@oel-bour-VM):**

```bash
# Option A: Temporary fix (until reboot)
sudo modprobe -r kvm-intel kvm

# Option B: Make it permanent
sudo bash -c 'cat > /etc/modprobe.d/blacklist-kvm.conf << EOF
blacklist kvm-intel
blacklist kvm-amd
blacklist kvm
EOF'

# Or simply run the fix script
sudo /home/oel-bour/42-me-iot/fix-nested-vbox.sh
```

**Then try again:**
```bash
cd ~/Inception-of-Things/p1
vagrant up
```

## Solution 2: Enable Nested Virtualization (VirtualBox Settings)

**On your HOST machine (where VirtualBox Manager is running):**

1. Shut down your VM (`oel-bour-VM`)
2. Right-click the VM → Settings
3. Go to System → Acceleration
4. **Disable** "KVM Paravirtualization"
5. **Enable** "Nested VT-x/AMD-V"
6. Click OK and start the VM

**Or via command line on host:**
```bash
VBoxManage modifyvm "ubuntu (Snapshot 1)" --nested-hw-virt on
VBoxManage modifyvm "ubuntu (Snapshot 1)" --paravirt-provider none
```

## Solution 3: Run Directly on Host (Best Performance)

Instead of running inside a VM, run the project directly on your host:

```bash
# On your host machine (outside the VM)
cd ~/42-me-iot/p1
./setup.sh
make up
```

This avoids nested virtualization entirely and provides better performance.

## Solution 4: Use libvirt/KVM Instead of VirtualBox

If you want to use KVM-based virtualization:

```bash
# Install libvirt
sudo apt-get install -y vagrant-libvirt libvirt-daemon-system

# Then use libvirt provider
vagrant up --provider=libvirt
```

## Verification

After applying any solution, verify:

```bash
# Check if KVM modules are unloaded
lsmod | grep kvm

# Should return nothing (or only vboxguest, vboxsf)
```

Then try:
```bash
cd ~/Inception-of-Things/p1
vagrant up
```

## Quick Reference

**For immediate fix:**
```bash
sudo modprobe -r kvm-intel kvm
cd ~/Inception-of-Things/p1  
vagrant up
```

**For permanent fix:**
```bash
sudo bash -c 'echo -e "blacklist kvm-intel\nblacklist kvm-amd\nblacklist kvm" > /etc/modprobe.d/blacklist-kvm.conf'
sudo modprobe -r kvm-intel kvm
```

