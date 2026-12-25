PREFIX ?= /usr/local
TCLSH ?= tclsh9.1
PACKAGE_DIR = $(DESTDIR)$(PREFIX)/lib/ttrek-web-ai0.2.0

.PHONY: install test
install:
	install -d "$(PACKAGE_DIR)"
	cp -R pkgIndex.tcl LICENSE app.json i18n library docs "$(PACKAGE_DIR)/"

test:
	$(TCLSH) tests/ai.test
