# Shown at the login: how far it is, then address and password
if [ -n "${PS1:-}" ] && [ -t 1 ]; then
  ip=$(hostname -I | cut -d' ' -f1)
  if sudo -n test -s /root/zabbix-password 2>/dev/null; then
    printf '\nZabbix is ready:  https://%s/\n  user Admin, password %s\n  agents send to %s, port 10051\n  containers: sudo podman ps    updates: sudo podman auto-update\n\n' "$ip" "$(sudo -n cat /root/zabbix-password)" "$ip"
  else
    printf '\nZabbix is being installed, that takes 1 to 5 minutes.\n  progress: sudo tail -f /var/log/zabbix-setup.log\n\n'
  fi
fi
