#version=RHEL10
text
eula --agreed
firstboot --disabled

# --- Localization ---
lang en_US.UTF-8
keyboard us
timezone Asia/Kuala_Lumpur
cdrom

# --- Network ---
network --bootproto=dhcp --onboot=yes --activate

# --- Authentication ---
rootpw --plaintext defaultpass
user --name=packer --groups=wheel --password=packer --plaintext --gecos="Packer"
user --name=svc-adm --groups=wheel --password=q --plaintext --gecos="Service Admin"

# --- Security ---
firewall --disabled
selinux --permissive

# --- Bootloader ---
bootloader --location=mbr --boot-drive=vda

# --- Partitioning ---
zerombr
clearpart --all --initlabel

part biosboot  --fstype=biosboot --ondisk=vda --size=1
part /boot/efi --fstype=efi     --ondisk=vda --size=256
part /boot     --fstype=ext4    --ondisk=vda --size=1024 --fsoptions="noexec,nosuid,nodev"

part pv.01 --grow --size=1
volgroup rhel pv.01

logvol / --fstype=xfs --name=root --vgname=rhel --percent=100 --grow

# --- Packages ---
%packages --ignoremissing
@^minimal-environment
@standard
%end

# --- Post Install ---
%post
#!/bin/bash
exec > /root/ks-post.log 2>&1
set -x

# --- SSH ---
mkdir -p /root/.ssh
chmod 700 /root/.ssh
systemctl enable sshd

# Allow password authentication
sed -i 's/^#PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config

# Faster SSH by disabling DNS lookup
echo "UseDNS no" >> /etc/ssh/sshd_config

# --- Sudo for packer user ---
echo "packer ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/packer
chmod 440 /etc/sudoers.d/packer

# --- Sudo for svc-adm user ---
echo "svc-adm ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/svc-adm
chmod 440 /etc/sudoers.d/svc-adm

# --- Disable swap (no swap partition in LVM) ---
swapoff -a
sed -i '/swap/d' /etc/fstab
echo "vm.swappiness=0" >> /etc/sysctl.d/99-noswap.conf

# --- DNF performance ---
echo "fastestmirror=True"       >> /etc/dnf/dnf.conf
echo "max_parallel_downloads=10" >> /etc/dnf/dnf.conf
echo "keepcache=False"           >> /etc/dnf/dnf.conf

# --- Cleanup ---
dnf install -y vim qemu-guest-agent
systemctl enable qemu-guest-agent
dnf clean all
rm -rf /var/cache/dnf
rm -rf /tmp/*
rm -rf /var/tmp/*
rm -f /root/anaconda-ks.cfg
rm -f /root/original-ks.cfg

# --- Generalize (template prep) ---

# Remove SSH host keys (regenerated on first boot)
rm -f /etc/ssh/ssh_host_*

# Remove udev persistent net rules
rm -f /etc/udev/rules.d/70-persistent-net.rules

# --- Lock root account ---
passwd -d root
passwd -l root

echo "Kickstart post-install complete!"
%end

reboot --eject
