# Base comes from the pull-through mirror because registry-1.docker.io is not
# reachable from the lab network.
FROM docker.1ms.run/library/busybox:1.36

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 8080
CMD ["/entrypoint.sh"]
