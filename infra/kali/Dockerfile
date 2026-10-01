FROM kalilinux/kali-rolling
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      curl ca-certificates iputils-ping nmap hydra sqlmap slowhttptest \
 && rm -rf /var/lib/apt/lists/*
CMD ["sleep", "infinity"]