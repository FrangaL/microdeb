# Debian slim versions for docker

A minimalist Debian based image built specifically to be used as a base image for containers.

### Use Microdeb

You can use the image directly, e.g.

`docker run --rm -it microdeb/trixie bash`

### There are tags for the different Debian releases.

| Image               | Debian | Status (December 2026)         | Mirror             |
|---------------------|--------|--------------------------------|--------------------|
| `microdeb/buster`   | 10     | End of life                    | archive.debian.org |
| `microdeb/bullseye` | 11     | End of life                    | archive.debian.org |
| `microdeb/bookworm` | 12     | Oldstable (LTS)                | deb.debian.org     |
| `microdeb/trixie`   | 13     | Stable                         | deb.debian.org     |
| `microdeb/forky`    | 14     | Testing                        | deb.debian.org     |
| `microdeb/sid`      | -      | Unstable                       | deb.debian.org     |

Architectures: `amd64`, `arm64` and `armhf`.

End of life images receive no security updates.
