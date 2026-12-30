# VM templates for Sockel OS

Systems that `hv vm create` can set up on Sockel OS, a small hypervisor.

    hv template                              # what is here, and what is installed
    hv template install zabbix
    hv network bridge                        # other computers have to reach it
    hv vm create monitor --cloud zabbix

| Template | What it is |
|---|---|
| `zabbix` | Zabbix 8.0 LTS in containers on Fedora CoreOS, monitors other machines |

## zabbix

It is a Fedora CoreOS that sets up Zabbix 8.0 LTS by itself: PostgreSQL, server,
agent 2 and the web page with nginx, each in a container (Podman, managed by systemd). It takes one
to five minutes. The login on its console (user `core`) shows the address and the password. The
web page has HTTPS with a certificate of its own. Other computers have to reach it, so it needs a
bridged network. CoreOS updates itself at night from Saturday to Sunday, the containers on request:
`sudo podman auto-update`.

## A template of your own

A folder with the name of the template and a `template.toml` in it. Try it on a machine with
`hv template install /path/to/folder`.

    format = 1
    about = "Arch Linux"                # one line for the list
    user = "arch"                       # account the image creates for logging in
    url = "https://..."                 # the image, qcow2 or raw, with cloud-init
    sums = "https://..."                # list with its SHA-256 or SHA-512
    min_disk = "2G"                     # smallest disk it fits on
    disk = "10G"                        # if nothing else is said; also memory = "2G" and cpus = 2
    cache = "arch"                      # templates with the same image download it once
    desktop = true                      # of no use without the graphics card
    system = "coreos"                   # Fedora CoreOS instead: no url, sums is the list of its images

    [app]                               # optional: what the VM installs at its first start
    name = "Zabbix"
    server = true                       # other computers have to reach it
    setup = "setup.sh"                  # runs as root until it ends without an error
    status = "status.sh"                # shown at the login
    done = "/root/zabbix-password"      # file that exists when everything works
    next = "What to tell after it was created"

Other files than `template.toml` and the two scripts are not installed.

After every change:

    ./make-index.py                     # checks everything and writes index.json, which hv reads
