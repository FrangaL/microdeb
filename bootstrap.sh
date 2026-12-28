#!/bin/bash -eu

DISTRO=$1
ARCHITECTURE=$2
COMPONENTS="main contrib non-free"
SUITES="$DISTRO"
SECURITY_SUITE=""
CHECK_VALID=true

case "$DISTRO" in
  buster | bullseye)
    MIRROR=${3:-http://archive.debian.org/debian}
    SECURITY_MIRROR=${SECURITY_MIRROR:-http://archive.debian.org/debian-security}
    SECURITY_SUITE="$DISTRO-security"
    [ "$DISTRO" = buster ] && SECURITY_SUITE="buster/updates"
    SUITES="$DISTRO $DISTRO-updates"
    CHECK_VALID=false
    ;;
  bookworm | trixie | forky)
    MIRROR=${3:-http://deb.debian.org/debian}
    SECURITY_MIRROR=${SECURITY_MIRROR:-http://deb.debian.org/debian-security}
    SECURITY_SUITE="$DISTRO-security"
    SUITES="$DISTRO $DISTRO-updates"
    COMPONENTS="$COMPONENTS non-free-firmware"
    ;;
  sid)
    MIRROR=${3:-http://deb.debian.org/debian}
    COMPONENTS="$COMPONENTS non-free-firmware"
    ;;
  *)
    echo "Unsupported release: $DISTRO" >&2
    exit 1
    ;;
esac

SCRIPT="/usr/share/debootstrap/scripts/$DISTRO"
[ -e "$SCRIPT" ] || SCRIPT=/usr/share/debootstrap/scripts/sid

WORK_DIR="$ARCHITECTURE/$DISTRO"
EXCLUDE="libext2fs2 e2fsprogs ncurses-bin"

rm -rf "$WORK_DIR"
mkdir -p "$ARCHITECTURE"

echo "========================================"
echo "Building rootfs Debian $DISTRO/$ARCHITECTURE"
echo "========================================"

debootstrap --variant=minbase --components="${COMPONENTS// /,}" \
  --exclude="${EXCLUDE// /,}" --arch="$ARCHITECTURE" "$DISTRO" "$WORK_DIR" "$MIRROR" "$SCRIPT"

rm -f "$WORK_DIR"/etc/apt/sources.list
for suite in $SUITES; do
  echo "deb $MIRROR $suite $COMPONENTS"
done >"$WORK_DIR"/etc/apt/sources.list
if [ -n "$SECURITY_SUITE" ]; then
  echo "deb $SECURITY_MIRROR $SECURITY_SUITE $COMPONENTS" >>"$WORK_DIR"/etc/apt/sources.list
fi
if [ "$CHECK_VALID" = false ]; then
  echo 'Acquire::Check-Valid-Until "false";' >"$WORK_DIR"/etc/apt/apt.conf.d/docker-archive
fi

echo 'Acquire::Languages "none";' >"$WORK_DIR"/etc/apt/apt.conf.d/docker-no-languages
echo 'force-unsafe-io' >"$WORK_DIR"/etc/dpkg/dpkg.cfg.d/docker-apt-speedup

aptGetClean='"rm -f /var/cache/apt/archives/*.deb /var/cache/apt/archives/partial/*.deb /var/cache/apt/*.bin || true";'
cat >"$WORK_DIR/etc/apt/apt.conf.d/docker-clean" <<-EOF
DPkg::Post-Invoke { ${aptGetClean} };
Dir::Cache::pkgcache "";
Dir::Cache::srcpkgcache "";
EOF

cat >"$WORK_DIR"/etc/apt/apt.conf.d/99_norecommends <<EOF
APT::Install-Recommends "false";
APT::AutoRemove::RecommendsImportant "false";
APT::AutoRemove::SuggestsImportant "false";
EOF

cat >"$WORK_DIR"/etc/dpkg/dpkg.cfg.d/01_no_doc <<EOF
path-exclude /usr/lib/systemd/catalog/*
path-exclude /usr/share/doc/*
path-include /usr/share/doc/*/copyright
path-exclude /usr/share/man/*
path-exclude /usr/share/groff/*
path-exclude /usr/share/info/*
path-exclude /usr/share/lintian/*
path-exclude /usr/share/linda/*
path-exclude /usr/share/locale/*
path-include /usr/share/locale/locale.alias
EOF

cat >"$WORK_DIR/usr/sbin/policy-rc.d" <<-'EOF'
#!/bin/sh
exit 101
EOF

chmod +x "$WORK_DIR/usr/sbin/policy-rc.d"

rm -rf "$WORK_DIR"/usr/bin/qemu-* || true
rm -rf "$WORK_DIR"/var/lib/apt/lists/* || true
rm -rf "$WORK_DIR"/var/cache/apt/*.bin || true
rm -rf "$WORK_DIR"/var/cache/apt/archives/*.deb || true
rm -rf "$WORK_DIR"/usr/share/man/* || true
rm -rf "$WORK_DIR"/usr/share/locale/* || true
rm -rf "$WORK_DIR"/var/lib/dpkg/*-old || true
rm -rf "$WORK_DIR"/var/cache/debconf/*-old || true
rm -rf "$WORK_DIR"/etc/*- || true
find "$WORK_DIR"/var/log -depth -type f -print0 | xargs -0 truncate -s 0
find "$WORK_DIR"/usr/share/doc -type f ! -name copyright -delete
find "$WORK_DIR"/usr/share/doc -mindepth 1 -type d -empty -delete
mkdir -p "$WORK_DIR"/var/lib/apt/lists/partial

echo "Creating $ARCHITECTURE.$DISTRO.minbase.tar.xz ..."
tar -I 'pixz -1' -C "$WORK_DIR" -pcf $ARCHITECTURE.$DISTRO.minbase.tar.xz .
