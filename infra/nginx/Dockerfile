FROM nginx:1.27

COPY cache/deps/*.deb /tmp/deps/
RUN apt-get update -qq \
 && dpkg -i /tmp/deps/*.deb || true \
 && dpkg -i /tmp/deps/*.deb || true \
 && dpkg --configure -a \
 && apt-get install -y socat \
 && rm -rf /tmp/deps

COPY cache/wazuh-agent_4.14.8-1_amd64.deb /tmp/wazuh-agent.deb
RUN WAZUH_MANAGER='wazuh.manager' dpkg -i /tmp/wazuh-agent.deb \
 && rm -f /tmp/wazuh-agent.deb

COPY block-ip.sh /usr/local/bin/block-ip.sh
RUN chmod +x /usr/local/bin/block-ip.sh

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]