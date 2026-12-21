PREFIX=/usr/local
BINDIR=${PREFIX}/bin
LIBDIR=${PREFIX}/lib

.PHONY: install bin lib test

install: dirs bin lib

dirs:
	install -d ${BINDIR} ${LIBDIR}

lib:
	cp lib/* ${LIBDIR}/

bin:
	cp bin/* ${BINDIR}/

test:
	sh test/run.sh

uninstall:
	rm ${BINDIR}/dwm.tmux
	rm ${LIBDIR}/dwm.tmux

