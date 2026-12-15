# Sprue holder tasks.
#
#   make          build and run the models (swift run sprue-holder)
#   make serve    build the web customizer and serve it locally, with the development test tabs
#   make serve-release  build the customizer as CI does, without the development tabs, and serve it
#   make update   update the package dependencies (the Cadova fork) and rewrite Package.resolved
#   make test     run the test suite
#   make docs     regenerate docs/glossary.md, the diagrams and the help SVGs
#
# Override the port with: make serve PORT=9000
#
# The development test tabs (Test plate, Test: rear skin, Test: spring, Test: guides, Test: spring
# grid) are compiled in under the TEST_MODELS condition: in debug builds (make run, make test) and
# whenever SPRUE_TEST_MODELS=1 is set. make customizer and make serve set it, so the local page
# has every tab. The deployed page (CI) does not set it and has Base, Jaw, Assembly, Labels, Test:
# slot sweep, Test: jaw and Test: label slots. make serve-release builds and serves that page, unsetting the variable
# even if your shell has it set. Both targets write to Customizer/, so rebuild when you switch.

PORT ?= 8000

.PHONY: all run serve serve-release customizer customizer-release update test docs

all: run

run:
	swift run sprue-holder

customizer: export SPRUE_TEST_MODELS=1
customizer:
	swift package --allow-network-connections all:443 --allow-writing-to-package-directory generate-customizer --product sprue-holder

serve: export SPRUE_TEST_MODELS=1
serve: customizer
	@echo "Serving the customizer at http://localhost:$(PORT)"
	python3 -m http.server --directory Customizer $(PORT)

customizer-release:
	env -u SPRUE_TEST_MODELS swift package --allow-network-connections all:443 --allow-writing-to-package-directory generate-customizer --product sprue-holder

serve-release: customizer-release
	@echo "Serving the release customizer at http://localhost:$(PORT)"
	python3 -m http.server --directory Customizer $(PORT)

update:
	swift package update

test:
	swift test

docs:
	swift run sprue-holder-diagrams docs Sources/Resources
