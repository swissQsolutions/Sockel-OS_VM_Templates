# zabbix

Zabbix 8.0 LTS, which monitors other machines. The VM is a Fedora CoreOS and sets everything up by itself.

| | |
|---|---|
| Disk | 30G (15G at least) |
| Memory | 4G |
| CPUs | 2 |
| Network | bridged, other computers have to reach it |
| Login | `core` |

## Install

    hv template install zabbix
    hv network bridge                    # once, if the machine has no bridged network yet
    hv vm create monitor --cloud zabbix

At the end this shows the password for `core`. Write it down, it is not stored. Zabbix is ready after one to
five minutes. Then log in on the console:

    hv console monitor

The login shows the address of the web page and the password of its user `Admin`. It is made up for each VM,
the well-known standard password of Zabbix never works.

## What is in it

Four containers in one pod. Podman runs them, systemd starts and watches them.

| Container | What it does | Reachable from outside |
|---|---|---|
| `zabbix-web` | web page with nginx | port 443 (HTTPS) |
| `zabbix-server` | the server | port 10051, for agents |
| `zabbix-agent2` | monitors the VM itself | no |
| `zabbix-db` | PostgreSQL 17 | no |

The web page has a certificate of its own, so the browser warns at the first visit.

## Monitor a machine

Install Zabbix agent 2 on it and enter the address of the VM in `/etc/zabbix/zabbix_agent2.conf`:

    Server=ADDRESS
    ServerActive=ADDRESS
    Hostname=NAME

Then add a host with the same name on the web page.

## Updates

- Fedora CoreOS updates itself and restarts for that, only at night from Saturday to Sunday.
- The containers are updated on request: `sudo podman auto-update`. They stay within Zabbix 8.0.

## If something does not work

    sudo tail -f /var/log/zabbix-setup.log    # the installation; it is tried again every minute until it works
    sudo podman ps                            # all containers should run
    sudo podman logs zabbix-server

The password of the web page is in `/root/zabbix-password`. The data is in the Podman volume `zabbix-db`; there is
no backup of it, `hv snapshot monitor` only keeps a state on the same disks.
