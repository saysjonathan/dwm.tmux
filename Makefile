PREFIX=/usr/local
BINDIR=${PREFIX}/bin
LIBDIR=${PREFIX}/lib

.PHONY: install dirs bin lib test uninstall

install: dirs bin lib

dirs:
	install -d ${DESTDIR}${BINDIR} ${DESTDIR}${LIBDIR}

lib:
	cp lib/* ${DESTDIR}${LIBDIR}/

bin:
	cp bin/* ${DESTDIR}${BINDIR}/

test:
	sh test/run.sh

uninstall:
	rm -f ${DESTDIR}${BINDIR}/dwm.tmux
	rm -f ${DESTDIR}${LIBDIR}/dwm.tmux

