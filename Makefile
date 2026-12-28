# Build, install and uninstall the scripts in this repository.
#
# Any directory under scripts/ that contains a main.sh is a module, and is
# compiled into a single executable named after that directory.

PREFIX ?= $(HOME)/.local
BINDIR ?= $(PREFIX)/bin

BUILD_DIR := build
MODULES   := $(patsubst scripts/%/main.sh,%,$(wildcard scripts/*/main.sh))
TARGETS   := $(addprefix $(BUILD_DIR)/,$(MODULES))
SOURCES   := $(wildcard scripts/*/*)

.DEFAULT_GOAL := build
.PHONY: build install uninstall clean help

build: $(TARGETS)

$(TARGETS): $(BUILD_DIR)/%: scripts/%/main.sh $(SOURCES) tools/bundle.sh
	bash tools/bundle.sh $< $@

install: build
	install -d "$(DESTDIR)$(BINDIR)"
	install -m 755 $(TARGETS) "$(DESTDIR)$(BINDIR)"
	@echo "Installed to $(DESTDIR)$(BINDIR): $(MODULES)"
	@case ":$$PATH:" in \
		*":$(BINDIR):"*) ;; \
		*) echo 'NOTE: $(BINDIR) is not on your PATH. Add this to your shell profile:'; \
		   echo '  export PATH="$(BINDIR):$$PATH"' ;; \
	esac

uninstall:
	rm -f $(foreach m,$(MODULES),"$(DESTDIR)$(BINDIR)/$(m)")
	@echo "Removed from $(DESTDIR)$(BINDIR): $(MODULES)"

clean:
	rm -rf $(BUILD_DIR)

help:
	@echo "make            Compile every module into $(BUILD_DIR)/"
	@echo "make install    Compile and install to $(BINDIR)"
	@echo "make uninstall  Remove the installed scripts from $(BINDIR)"
	@echo "make clean      Delete $(BUILD_DIR)/"
	@echo ""
	@echo "Override the location with PREFIX=/usr/local or BINDIR=/some/dir."
