FROM alpine:3.22
RUN apk add --no-cache socat curl jq
COPY isolator.sh /usr/local/bin/isolator.sh
RUN chmod 0755 /usr/local/bin/isolator.sh && adduser -D -H isolator
USER isolator
EXPOSE 9100
CMD ["socat", "TCP-LISTEN:9100,reuseaddr,fork", "EXEC:/usr/local/bin/isolator.sh"]
