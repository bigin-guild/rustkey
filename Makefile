.PHONY: app icon test-shell dmg notarize

app:
	./scripts/build.sh

icon:
	./scripts/icon.sh

test-shell:
	./scripts/test-shell.sh

dmg:
	./scripts/package.sh

notarize:
	./scripts/notarize.sh
