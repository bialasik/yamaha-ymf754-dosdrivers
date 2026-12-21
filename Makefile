CROSS ?= i686-w64-mingw32-
PYTHON ?= python3
PROGRAMS = build/YMFON.COM build/YMFDIAG.COM build/YMBACK.COM
.PHONY: all package check test diagnostics
all: build/SETUP.COM
build/YMFON.COM: SRC = src/ymftest.s
build/YMFON.COM: FLAGS = -Wa,--defsym,ENABLE=1
build/YMFON.COM build/YMTEST.COM: src/ymftest.s src/ymfmix.inc
build/YMTEST.COM: SRC = src/ymftest.s
diagnostics: build/YMTEST.COM
build/YMFDIAG.COM: src/ymfdiag.s
build/YMBACK.COM: src/ymback.s
build/SETUP.COM: src/setup.s $(PROGRAMS) $(wildcard src/*.bat)

$(PROGRAMS) build/SETUP.COM build/YMTEST.COM: Makefile
	mkdir -p build
	$(CROSS)gcc -Wa,-Isrc $(FLAGS) -c -o $@.o $(or $(SRC),$(firstword $(filter %.s,$^)))
	$(CROSS)ld --image-base 0 --section-start .text=0x100 -e 0x100 -o $@.exe $@.o
	$(CROSS)objcopy -O binary -j .text $@.exe $@
check: all
	$(PYTHON) package.py check
package: check
	$(PYTHON) package.py zip
test: package
	$(PYTHON) test.py
