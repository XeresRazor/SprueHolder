# Sprue holder tasks.
#
#   make          build and run the models (swift run sprue-holder)
#   make serve    build the web customizer and serve it locally
#   make update   update the package dependencies (the Cadova fork) and rewrite Package.resolved
#   make test     run the test suite
#   make docs     regenerate docs/glossary.md, the diagrams and the help SVGs
#
# Override the port with: make serve PORT=9000

PORT ?= 8000

.PHONY: all run serve customizer update test docs

all: run

run:
	swift run sprue-holder

customizer:
	swift package --allow-network-connections all:443 --allow-writing-to-package-directory generate-customizer --product sprue-holder

serve: customizer
	@echo "Serving the customizer at http://localhost:$(PORT)"
	python3 -m http.server --directory Customizer $(PORT)

update:
	swift package update

test:
	swift test

docs:
	swift run sprue-holder-diagrams docs Sources/Resources
