# Linux test image for libft: builds libft.a from scratch, with the flags of
# mk/config.mk (-Wall -Wextra -Werror), then runs tests/mandatory.sh against it:
# the Makefile rules, the 43 functions against the glibc of the image, malloc
# failing, valgrind for the leaks, and norminette for the Norm. The exit status
# is the number of failed checks. The subject's libft has no bonus.
#
#   make docker-mandatory                              # tests/mandatory.sh in the image
#   make docker-shell                                  # bash inside the image
#   make docker-build && docker run --rm libft-test    # the same, by hand
#   make docker-clean                                  # removes the image
FROM debian:trixie

# The toolchain (cc, make, ar), valgrind for the leak checks, and norminette for
# the Norm check of the tests (a test tool only: nothing of the project uses it).
RUN apt-get update \
	&& DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
		build-essential valgrind python3-pip \
	&& rm -rf /var/lib/apt/lists/* \
	&& pip3 install --no-cache-dir --break-system-packages norminette

WORKDIR /work
COPY . .
RUN make

CMD ["bash", "-c", "bash tests/mandatory.sh; m=$?; bash tests/bonus.sh; exit $((m + $?))"]
