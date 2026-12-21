CROSS ?= i686-w64-mingw32-
PYTHON ?= python3
PROGRAMS = build/YMFON.COM build/YMFDIAG.COM build/YMBACK.COM
.PHONY: test-pci all package check test diagnostics
all: build/SETUP.COM build/YMPCI.COM
build/YMPCI.COM: src/ympci.s
COMMON = src/tcinit.inc src/tcroute.inc src/tcundo.inc src/ymfmix.inc src/power.inc src/sound.inc src/sbvol.inc
build/YMPCI.COM: $(COMMON)
build/YMFON.COM: SRC = src/ymftest.s
build/YMFON.COM: FLAGS = -Wa,--defsym,ENABLE=1
build/YMFON.COM build/YMTEST.COM: src/ymftest.s $(COMMON)
build/YMTEST.COM: SRC = src/ymftest.s
diagnostics: build/YMTEST.COM
build/YMFDIAG.COM: src/ymfdiag.s
build/YMBACK.COM: src/ymback.s
build/SETUP.COM: src/setup.s $(PROGRAMS) build/YMPCI.COM src/ymstart.bat src/dosstart.bat src/ymdos.bat src/ymexit.bat src/ymshell.bat

$(PROGRAMS) build/SETUP.COM build/YMTEST.COM build/YMPCI.COM: Makefile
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
test-pci: build/YMPCI.COM
	$(PYTHON) test_pci.py
