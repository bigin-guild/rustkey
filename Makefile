.PHONY: app icon test-shell test-universal dmg notarize release bench bench-apps bench-report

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

release:
	./scripts/release.sh

# Engine micro-benchmark: Rustkey's engine, and OpenKey's when it can be fetched.
bench:
	sh ./bench/engine.sh

# One guided app run: make bench-apps APP=rustkey|builtin|evkey|openkey [RUN=n]
bench-apps:
	sh ./bench/run-apps.sh $(APP) $(RUN)

# docs/benchmarks.md from one or more results folders: make bench-report RESULTS="bench/results/<run> ..."
bench-report:
	python3 ./bench/report.py $(RESULTS)
