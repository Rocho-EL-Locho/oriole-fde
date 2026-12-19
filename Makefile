# oriole-fde - build and install
CC ?= gcc
CFLAGS ?= -O2
LDFLAGS ?=
PREFIX ?= /usr
DESTDIR ?=
WARN = -Wall -Wextra

all: bin/oriole-fde bin/oriole-fde-charging bin/oriole-weaver

bin:
	mkdir -p bin

bin/oriole-fde: src/oriole-fde.c src/weaver.h | bin
	$(CC) $(CFLAGS) $(WARN) -o $@ src/oriole-fde.c $(LDFLAGS) -lcryptsetup -ldevmapper -lcrypto

bin/oriole-fde-charging: src/oriole-fde-charging.c src/glyphs.h | bin
	$(CC) $(CFLAGS) $(WARN) -o $@ src/oriole-fde-charging.c $(LDFLAGS) -lm

bin/oriole-weaver: src/oriole-weaver.c src/weaver.h | bin
	$(CC) $(CFLAGS) $(WARN) -o $@ src/oriole-weaver.c $(LDFLAGS)

install: all
	install -Dm755 bin/oriole-fde bin/oriole-fde-charging bin/oriole-weaver -t "$(DESTDIR)$(PREFIX)/bin/"
	install -Dm644 initramfs/unl0kr.conf "$(DESTDIR)$(PREFIX)/share/unl0kr/unl0kr.conf.d/50-oriole.conf"
	install -Dm755 initramfs/50-oriole-fde.sh -t "$(DESTDIR)$(PREFIX)/share/mkinitfs/hooks-extra/"
	install -Dm644 initramfs/oriole-fde.files "$(DESTDIR)$(PREFIX)/share/mkinitfs/files-extra/50-oriole-fde.files"
	install -Dm644 initramfs/oriole-fde.modules "$(DESTDIR)$(PREFIX)/share/mkinitfs/modules-extra/50-oriole-fde.modules"
	install -Dm644 initramfs/initramfs-modprobe.conf -t "$(DESTDIR)$(PREFIX)/share/oriole-fde/"
	install -Dm755 initramfs/cryptsetup-shim -t "$(DESTDIR)$(PREFIX)/share/oriole-fde/"
	mkdir -p "$(DESTDIR)$(PREFIX)/share/mkinitfs-triggers"
	touch "$(DESTDIR)$(PREFIX)/share/mkinitfs-triggers/oriole-fde"

# compile everything with warnings as errors (output discarded) and syntax-check the hook
check:
	$(CC) $(CFLAGS) $(WARN) -Werror -o /dev/null src/oriole-fde.c $(LDFLAGS) -lcryptsetup -ldevmapper -lcrypto
	$(CC) $(CFLAGS) $(WARN) -Werror -o /dev/null src/oriole-fde-charging.c $(LDFLAGS) -lm
	$(CC) $(CFLAGS) $(WARN) -Werror -o /dev/null src/oriole-weaver.c $(LDFLAGS)
	sh -n initramfs/50-oriole-fde.sh

clean:
	rm -rf bin

.PHONY: all install check clean
