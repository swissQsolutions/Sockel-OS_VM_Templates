# VM templates for Sockel OS

Systems that `hv vm create` can set up on Sockel OS, a small hypervisor.

    hv template                              # what is here, and what is installed
    hv template install zabbix
    hv network bridge                        # other computers have to reach it
    hv vm create monitor --cloud zabbix

| Template | What it is |
|---|---|
| [opnsense](opnsense/README.md) | OPNsense 26.7, a firewall and router with a web page |
| [zabbix](zabbix/README.md) | Zabbix 8.0 LTS in containers on Fedora CoreOS, monitors other machines |

What a template needs, how to use it and what to do when something does not work is in its own README.

## A template of your own

A folder with the name of the template and in it:

| File | |
|---|---|
| `README.md` | size, login, how to use it, what to do when something does not work |
| `template.toml` | the settings, see below |
| `setup.sh`, `status.sh` | only if the VM installs something by itself |

Try it on a machine with `hv template install /path/to/folder`.

    format = 1
    about = "Arch Linux"                # one line for the list
    user = "arch"                       # account the image creates for logging in
    url = "https://..."                 # the image, qcow2 or raw, also as .bz2
    sums = "https://..."                # list with its SHA-256 or SHA-512
    min_disk = "2G"                     # smallest disk it fits on
    disk = "10G"                        # if nothing else is said; also memory = "2G" and cpus = 2
    cache = "arch"                      # templates with the same image download it once
    desktop = true                      # of no use without the graphics card
    system = "coreos"                   # Fedora CoreOS instead: no url, sums is the list of its images
    system = "ready"                    # or a system that is installed already, without cloud-init
    known_password = "$2y$10$..."       # ready: bcrypt hash of its standard password, is replaced in the image
    replace = [{ old = "...", new = "..." }]        # ready: other text in the image, such as an address; new not longer
    bios = true                         # does not start through UEFI, runs in QEMU
    router = true                       # may use any address and be a DHCP server
    next = "What to tell after it was created"      # without [app]

    [[networks]]                        # one network card for each, in this order
    name = "LAN"
    mode = "private"                    # or "bridge"

    [app]                               # optional: what the VM installs at its first start
    name = "Zabbix"
    server = true                       # other computers have to reach it
    setup = "setup.sh"                  # runs as root until it ends without an error
    status = "status.sh"                # shown at the login
    done = "/root/zabbix-password"      # file that exists when everything works
    next = "What to tell after it was created"

Only `template.toml` and the two scripts are installed on the machine.

After every change:

    ./make-index.py                     # checks everything and writes index.json, which hv reads
