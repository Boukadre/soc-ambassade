FROM vulnerables/web-dvwa

# Dépôt Debian stretch archivé (OS obsolète du scénario d'ambassade)
RUN echo 'deb [trusted=yes] http://archive.debian.org/debian stretch main' > /etc/apt/sources.list

COPY cache/deps/*.deb /tmp/deps/
RUN dpkg -i /tmp/deps/*.deb || true \
 && dpkg -i /tmp/deps/*.deb || true \
 && dpkg --configure -a \
 && rm -rf /tmp/deps
 
COPY cache/wazuh-agent_4.14.8-1_amd64.deb /tmp/wazuh-agent.deb
RUN WAZUH_MANAGER='wazuh.manager' dpkg -i /tmp/wazuh-agent.deb \
 && rm -f /tmp/wazuh-agent.deb

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]