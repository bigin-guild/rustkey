.PHONY: app icon test-shell test-universal dmg notarize

app:
	./scripts/build.sh

icon:
	./scripts/icon.sh

test-shell:
	./scripts/test-shell.sh

test-universal:
	sh ./scripts/test-universal.sh

dmg:
	./scripts/package.sh

notarize:
	./scripts/notarize.sh
