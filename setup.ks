#version=RHEL10
text
eula --agreed
firstboot --disabled

lang en_US.UTF-8
keyboard us
timezone Asia/Kuala_Lumpur
cdrom

network --bootproto=dhcp --onboot=yes --activate

rootpw --plaintext defaultpass
user --name=packer --groups=wheel --password=packer --plaintext --gecos="Packer"
user --name=svc-adm --groups=wheel --password=q --plaintext --gecos="Service Admin"

firewall --disabled
selinux --permissive
bootloader --location=mbr --boot-drive=vda

zerombr
clearpart --all --initlabel

part biosboot --fstype=biosboot --ondisk=vda --size=1
part /boot/efi --fstype="efi" --ondisk=vda --size=256
part /boot --fstype=ext4 --ondisk=vda --size=1024 --fsoptions="noexec,nosuid,nodev"
part swap --fstype=swap --grow --size=1

part pv.01 --grow --size=1
volgroup rhel pv.01

logvol / --fstype=xfs --name=root --vgname=rhel --percent=100 --grow

%packages --ignoremissing
@^minimal-environment
@standard
yum-utils
qemu-guest-agent
perl
bash-completion
vim-minimal
net-tools
bind-utils
curl
wget
-iwl*-firmware
-fprintd
-intltool
%end

%post
#!/bin/bash
exec > /dev/tty3 2>&1

# --- SSH ---
mkdir -p /root/.ssh
chmod 700 /root/.ssh
systemctl enable sshd
systemctl enable qemu-guest-agent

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

# --- Remove swap ---
swapoff -a
lvremove -f /dev/rocky/swap
sed -i '/swap/d' /etc/fstab

# --- DNF performance ---
echo "fastestmirror=True" >> /etc/dnf/dnf.conf
echo "max_parallel_downloads=10" >> /etc/dnf/dnf.conf
echo "keepcache=False" >> /etc/dnf/dnf.conf

# No swap intentional
echo "vm.swappiness=0" >> /etc/sysctl.d/99-noswap.conf

# --- Cleanup ---
dnf clean all
rm -rf /var/cache/dnf
rm -rf /tmp/*
rm -rf /var/tmp/*
rm -f /root/anaconda-ks.cfg
rm -f /root/original-ks.cfg

# Remove machine-id (regenerated on first boot)
truncate -s 0 /etc/machine-id
rm -f /var/lib/dbus/machine-id
ln -s /etc/machine-id /var/lib/dbus/machine-id

# Remove SSH host keys (regenerated on first boot)
rm -f /etc/ssh/ssh_host_*

# Remove udev persistent net rules
rm -f /etc/udev/rules.d/70-persistent-net.rules

# Lock root password
passwd -d root
passwd -l root

echo "Kickstart post-install complete!"
%end

reboot --eject
