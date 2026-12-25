# Linux build. Override tools or folders, e.g. make LAZBUILD=/opt/lazarus/lazbuild
LAZBUILD ?= lazbuild
PREFIX   ?= /usr/local
DESTDIR  ?=
ARGS     ?=

.PHONY: all gui cli run run-cli test install uninstall clean help

all: gui cli

gui:
	$(LAZBUILD) RayDesk.lpi

cli:
	$(LAZBUILD) RayDeskCli.lpi

run: gui
	./bin/RayDesk $(ARGS)

run-cli: cli
	./bin/raydesk-cli $(ARGS)

test: cli
	sh tests/smoke.sh

install: all
	install -Dm755 bin/RayDesk $(DESTDIR)$(PREFIX)/bin/RayDesk
	install -Dm755 bin/raydesk-cli $(DESTDIR)$(PREFIX)/bin/raydesk-cli

uninstall:
	rm -f $(DESTDIR)$(PREFIX)/bin/RayDesk $(DESTDIR)$(PREFIX)/bin/raydesk-cli

clean:
	rm -rf bin lib backup

help:
	@echo "Targets: all gui cli run run-cli test install uninstall clean"
