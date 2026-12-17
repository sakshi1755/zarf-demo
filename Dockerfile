# The binary is compiled by the workflow, so no need for a base image to be pulled.
FROM scratch
COPY dist/server /server
USER 65532:65532
EXPOSE 8080
ENTRYPOINT ["/server"]
