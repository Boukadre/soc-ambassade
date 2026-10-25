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

RUN awk '!done && /<\/ossec_config>/{print "  <localfile>\n    <log_format>json</log_format>\n    <location>/var/log/nginx/access.json</location>\n  </localfile>"; done=1} {print}' /var/ossec/etc/ossec.conf > /tmp/ossec.conf.new && mv /tmp/ossec.conf.new /var/ossec/etc/ossec.conf

COPY block-ip.sh /usr/local/bin/block-ip.sh
RUN chmod +x /usr/local/bin/block-ip.sh
COPY purge-blocklist.sh /usr/local/bin/purge-blocklist.sh
RUN chmod +x /usr/local/bin/purge-blocklist.sh

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]