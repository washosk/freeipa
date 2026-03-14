#!/bin/bash
# Self-healing script to fix GSSProxy permissions during IPA installation
# Using numeric GID 289 for ipaapi/apache group compatibility

echo "Starting FreeIPA permission fixer (Aggressive mode)..."

# Resolve IPv6 loopback if disabled
if [ "$(cat /proc/sys/net/ipv6/conf/all/disable_ipv6)" -eq 1 ]; then
    echo "Enabling IPv6 loopback..."
    sysctl -w net.ipv6.conf.all.disable_ipv6=0 2>/dev/null
fi

LAST_FIXED_TIME=0

while true; do
  if [ -d /var/lib/ipa/gssproxy ]; then
    # Use numeric GID 289 (ipaapi group)
    STAT_OUT=$(stat -c '%u:%g:%a' /var/lib/ipa/gssproxy 2>/dev/null)
    if [ "$STAT_OUT" != "0:289:770" ]; then
        chown 0:289 /var/lib/ipa/gssproxy/ 2>/dev/null
        chmod 770 /var/lib/ipa/gssproxy/ 2>/dev/null
        echo "Fixed /var/lib/ipa/gssproxy ownership (0:289) and permissions (770)."
    fi
    
    if [ -f /var/lib/ipa/gssproxy/http.keytab ]; then
        STAT_FILE=$(stat -c '%u:%g:%a' /var/lib/ipa/gssproxy/http.keytab 2>/dev/null)
        if [ "$STAT_FILE" != "0:289:660" ]; then
            chown 0:289 /var/lib/ipa/gssproxy/http.keytab 2>/dev/null
            chmod 660 /var/lib/ipa/gssproxy/http.keytab 2>/dev/null
            echo "Fixed /var/lib/ipa/gssproxy/http.keytab ownership (0:289) and permissions (660)."
            
            # Restart gssproxy to ensure it picks up the keytab if it failed earlier
            if systemctl is-active gssproxy >/dev/null 2>&1; then
                systemctl restart gssproxy
                echo "Restarted gssproxy to reload keytab."
            fi
        fi
    fi
  fi
  sleep 0.5
done
