# opnsense

OPNsense 26.7, a firewall and router with a web page. Other VMs are behind it and reach the outside only through it.

| | |
|---|---|
| Disk | 16G (8G at least) |
| Memory | 2G |
| CPUs | 2 |
| Networks | LAN: private, only between VMs; WAN: bridged |
| LAN | 10.69.0.0/24: OPNsense is 10.69.0.1, VMs get 10.69.0.100 to 10.69.0.199 |
| Login | `root` |
| Runs in | QEMU, so not on a Sockel OS that was built with `QEMU=0` |

## Install

    hv template install opnsense
    hv network private inside            # for LAN, once
    hv network bridge                    # for WAN, once, if there is no bridged network yet
    hv network apply
    hv network confirm
    hv vm create firewall --cloud opnsense --autostart

The first time this downloads about 500 MB from opnsense.org and unpacks it, which takes a few minutes and 3 GB of space.
At the end it shows the password for `root`. Write it down, it is not stored. The standard password `opnsense`, which
everybody knows, never works: it is replaced before the first start.

Other networks: `--network LAN,WAN`, for example `--network inside,lan` to try it without a bridged network.

## First steps

Put a VM with a browser behind it:

    hv vm create desk --cloud ... --network inside

It gets its address from OPNsense. The web page is on https://10.69.0.1/, user `root`. It has
a certificate of its own, so the browser warns. A wizard helps with the first settings.

LAN is not the usual 192.168.1.0/24, because many home networks have that and the same addresses on both sides do not
work. To change it: 2) Set interface IP address in the menu on the console (`hv console firewall`).

From WAN nothing is reachable, also not the web page. That is on purpose.

## Good to know

- Sockel OS does not limit what the VM sends (`trusted = true` in its file): a router passes on the packets of others
  and is their DHCP server.
- Sockel OS itself is not behind this firewall, only the VMs in the network of LAN are.
- It runs on one machine. In a cluster it does not move to another one and has no second copy.
- `--ssh-key` and `--domain` do not work here, set that on the web page.
- Logs and temporary files are in memory, that is usual for this image. To change it: System, Settings, Miscellaneous.

## Updates

On the web page under System, Firmware, or on the console with 12) Update from console. Before that:

    hv snapshot firewall before-update

Save the settings on another computer now and then: System, Configuration, Backups.

## If something does not work

    hv console firewall                  # shows the addresses of LAN and WAN
    hv network                           # are the networks in use?

- **It asks about LAGGs, VLANs or interface names:** a key was pressed on the console while it was starting. Restart it
  with `hv restart firewall` and press nothing until `login:` appears.
- **WAN has no address:** there has to be a DHCP server in your network, otherwise set the address on the console with 2.
- **VMs behind it have no address:** they have to be in the same network as LAN.
- **Forgotten password:** create it again and restore your settings, or use 3 in the menu while somebody is logged in.
