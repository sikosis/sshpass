CC ?= cc
CFLAGS ?= -O2
CFLAGS += -Wall -Wextra -Wpedantic
PREFIX ?= /boot/system/non-packaged
BINDIR ?= $(PREFIX)/bin
MANDIR ?= $(PREFIX)/documentation/man/man1
PACKAGE_VERSION := $(shell sed -n 's/^\#define VERSION "\([^"]*\)"/\1/p' sshpass.c)
PACKAGE_REVISION ?= 2

.PHONY: all clean install test hpkg

all: sshpass

sshpass: sshpass.c
	$(CC) $(CPPFLAGS) $(CFLAGS) -o $@ $< $(LDFLAGS) $(LDLIBS)

test: sshpass
	sh tests/test.sh

install: sshpass
	install -d "$(DESTDIR)$(BINDIR)"
	install -m 755 sshpass "$(DESTDIR)$(BINDIR)/sshpass"
	install -d "$(DESTDIR)$(MANDIR)"
	install -m 644 sshpass.1 "$(DESTDIR)$(MANDIR)/sshpass.1"

hpkg:
	@set -eu; \
	if [ "$$(uname -s)" != Haiku ] || ! command -v package >/dev/null 2>&1; then \
		echo "Run make hpkg on Haiku with the package tool available." >&2; exit 1; \
	fi; \
	arch=$$(getarch); \
	version="$(PACKAGE_VERSION)-$(PACKAGE_REVISION)"; \
	output="$(CURDIR)/sshpass-$$version-$$arch.hpkg"; \
	if [ -f "$$output" ]; then \
		echo "Using existing package: $$output"; exit 0; \
	fi; \
	if [ -e "$$output" ]; then \
		echo "Package path is occupied: $$output" >&2; exit 1; \
	fi; \
	stage=$$(mktemp -d "$${TMPDIR:-/tmp}/sshpass-hpkg.XXXXXX"); \
	trap 'rm -r "$$stage"' EXIT; \
	trap 'exit 1' HUP INT TERM; \
	mkdir -p "$$stage/root/bin" "$$stage/root/documentation/man/man1" "$$stage/root/data/licenses"; \
	$(CC) $(CPPFLAGS) $(CFLAGS) -o "$$stage/root/bin/sshpass" sshpass.c $(LDFLAGS) $(LDLIBS); \
	install -m 644 sshpass.1 "$$stage/root/documentation/man/man1/sshpass.1"; \
	install -m 644 LICENSE "$$stage/root/data/licenses/MIT"; \
	sed -e "s/@VERSION@/$$version/g" -e "s/@ARCH@/$$arch/g" packaging/PackageInfo.in > "$$stage/root/.PackageInfo"; \
	package create -C "$$stage/root" "$$stage/sshpass.hpkg"; \
	mv "$$stage/sshpass.hpkg" "$$output"; \
	echo "Created $$output"; \
	if [ -f "/boot/home/config/non-packaged/bin/umami" ]; then \
		/boot/home/config/non-packaged/bin/umami publish "$$output"; \
	fi

clean:
	rm -f sshpass
