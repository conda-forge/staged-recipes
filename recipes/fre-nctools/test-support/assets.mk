.PHONY: package-test-assets
package-test-assets: $(check_PROGRAMS)
	mkdir -p ../package-tests/tests ../package-tests/helpers
	for file in $(sort $(filter-out init.sh,$(EXTRA_DIST))); do \
	    mkdir -p "../package-tests/tests/$$(dirname "$$file")" && \
	    cp -p "$$file" "../package-tests/tests/$$file" || exit 1; \
	done
	cp -p $(check_PROGRAMS) ../package-tests/helpers/
	printf '%s\n' $(TESTS) > ../package-tests/test-list
