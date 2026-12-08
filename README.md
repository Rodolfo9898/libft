*This project has been created as part of the 42 curriculum by rperez-t.*

# libft

## Description

libft is a static C library, `libft.a`, that re-implements part of the C
standard library and adds string, output and linked-list helpers. It is the
first project of the 42 common core: later projects may link it instead of
the standard functions. Its goal is to understand how these functions work
(memory, strings, edge cases) by writing them from scratch.

### Library contents

All prototypes are declared in `include/libft.h`, grouped by folder; it
includes `include/core/libft_libs.h` (system headers, `limits.h` included) and
`include/core/libft_structs.h` (`t_list`). Only `malloc`, `free` and `write`
are used from outside the library.

Each function has its own file, `ft_<name>.c`, under `sources/`, in one folder
per theme: `char/`, `memory/`, `string/`, `convert/`, `new_string/`,
`output/` and `list/`.

**Libc functions** (same prototype and behaviour as the original, prefixed
with `ft_`):

| Category | Functions |
|---|---|
| Character tests | `ft_isalpha`, `ft_isdigit`, `ft_isalnum`, `ft_isascii`, `ft_isprint` |
| Character conversion | `ft_toupper`, `ft_tolower` |
| Memory | `ft_memset`, `ft_bzero`, `ft_memcpy`, `ft_memmove`, `ft_memchr`, `ft_memcmp`, `ft_calloc` |
| Strings | `ft_strlen`, `ft_strlcpy`, `ft_strlcat`, `ft_strchr`, `ft_strrchr`, `ft_strncmp`, `ft_strnstr`, `ft_strdup` |
| Conversion | `ft_atoi` |

**Additional functions** (not in the libc, or in a different form):

| Function | Purpose |
|---|---|
| `ft_substr` | New string from `s`, starting at `start`, at most `len` chars |
| `ft_strjoin` | New string `s1` followed by `s2` |
| `ft_strtrim` | New string with characters of `set` removed from both ends |
| `ft_split` | NULL-terminated array of the words of `s` separated by `c` |
| `ft_itoa` | String representation of an `int`, negatives included |
| `ft_strmapi` | New string where each char is `f(index, char)` |
| `ft_striteri` | Calls `f(index, &char)` on each char in place |
| `ft_putchar_fd`, `ft_putstr_fd`, `ft_putendl_fd`, `ft_putnbr_fd` | Write a char, string, line or number to a file descriptor |

**Linked list** functions, built on this node type:

```c
typedef struct s_list
{
	void			*content;
	struct s_list	*next;
}					t_list;
```

| Function | Purpose |
|---|---|
| `ft_lstnew` | Allocates a node holding `content` |
| `ft_lstadd_front` / `ft_lstadd_back` | Adds a node at the start / end of a list |
| `ft_lstsize` / `ft_lstlast` | Counts the nodes / returns the last node |
| `ft_lstdelone` / `ft_lstclear` | Frees one node / a whole list, using `del` on the content |
| `ft_lstiter` | Applies `f` to every node's content |
| `ft_lstmap` | New list with `f` applied to each content; frees everything on failure |

Functions that allocate return `NULL` when the allocation fails and free
anything they had already allocated.

### Technical choices

- **`ft_atoi` overflow:** the digits are accumulated in a `long` that is
  clamped to `LONG_MAX` / `LONG_MIN`, then cast to `int`. This gives the same
  result as glibc's `atoi`, which is `(int)strtol(str, NULL, 10)`.
- **`ft_calloc(0, n)` / `ft_calloc(n, 0)`:** allocates one byte, so the result
  is a unique pointer that can be passed to `free()`, as the subject requires.
  `nmemb * size` is checked for overflow before calling `malloc`.
- **NULL arguments:** the libc copies (`ft_strlen`, `ft_strdup`, ...) behave like
  the originals and do not check for `NULL`. The one exception is `ft_memcpy`,
  which returns `dest` without copying when both `dest` and `src` are `NULL`,
  so a common tester case does not crash; any other `NULL` pointer with `n > 0`
  still crashes, as the original does. The additional and list functions
  return `NULL` or do nothing when given a `NULL` string, list or callback.
- **`ft_lstmap`** keeps a pointer to the last `next` field, so building the new
  list is linear instead of walking it again for every node.

## Instructions

Requirements: `cc`, `make` and `ar`.

```sh
make        # builds libft.a at the root of the repository
make clean  # removes the object files
make fclean # removes the object files and libft.a
make re     # fclean, then make

make docker-mandatory  # the tests on Linux, in Docker (see below)
make docker-shell      # a bash shell in the Docker image, libft.a built
make docker-build      # builds the image (the two rules above do it for you)
make docker-clean      # removes the image
```

The output is coloured (`mk/colors.mk`): commands in green, errors in red, warnings in
yellow. `clean` and `fclean` say in blue what they remove, or warn in yellow when there
is nothing to remove.

Every file is compiled with `-Wall -Wextra -Werror`.

To use the library in a program:

```c
#include "libft.h"

int	main(void)
{
	char	*s;

	s = ft_itoa(-42);
	if (!s)
		return (1);
	ft_putendl_fd(s, 1);
	free(s);
	return (0);
}
```

```sh
cc -Wall -Wextra -Werror main.c -I include -L. -lft
```

### Tests

`tests/mandatory.sh` checks the whole subject (`libft.pdf`, chapter IV; its libft has
no bonus, the list functions are Part 3). It prints in the style of the other projects
(`tests/setup.sh` and `tests/ui.sh`: `PASS`, `FAIL`, `SKIP`, a summary) and its exit
status is the number of failed checks. The test programs are small C files that the
script writes into `test_out/` (ignored by git), compiles against `include/libft.h` and
`libft.a`, and runs one test (one function) at a time: a crash or an endless loop only
fails that function.

```sh
make && bash tests/mandatory.sh    # on this machine
make docker-mandatory              # on Linux (Debian trixie, gcc, valgrind, norminette)
```

What it covers:

| Subject | Checks |
|---|---|
| Makefile (II, IV.1) | the rules `libft.a`, `all`, `clean`, `fclean`, `re`; every file compiled once by `cc -Wall -Wextra -Werror`; `ar rcs`, no `libtool`, no `-std=c99`; no relink (`make`, `make all`, `make libft.a` again); one source edited rebuilds one object; `libft.h` edited rebuilds all; what `clean`, `fclean` and `re` leave |
| The library (IV.1 to IV.4) | the 43 functions are defined, nothing else is global (helpers are `static`); no global variable (no data or bss symbol); one `ft_<name>.o` per function; each object calls only the external functions the subject allows (`malloc`, `free`, `write`, none for the rest); every prototype is that of the subject, `t_list` is the structure of IV.4, no `restrict`, `libft.h` included twice |
| Part 1, libc functions | `ft_isalpha` to `ft_tolower`, `ft_memset`, `ft_bzero`, `ft_memcpy`, `ft_memmove` (every overlap), `ft_memchr`, `ft_memcmp`, `ft_strlen`, `ft_strchr`, `ft_strrchr`, `ft_strncmp`, `ft_atoi`, `ft_strdup` against the libc of the machine, with the edge cases: `n = 0`, bytes >= 128, `c` converted to a char, empty strings; `ft_calloc` (zeroed, size 0 gives a unique pointer, `SIZE_MAX` products give `NULL`). `ft_strlcpy`, `ft_strlcat` and `ft_strnstr` are not in every libc: the test holds the OpenBSD definitions |
| Part 2, additional functions | `ft_substr` (start past the end, `len` = `SIZE_MAX`), `ft_strjoin`, `ft_strtrim` (empty set, everything trimmed), `ft_split` (consecutive, leading and trailing separators), `ft_itoa` (`INT_MIN`), `ft_strmapi`, `ft_striteri` (indexes, address), and the four `ft_put*_fd` (a file, and the fds 1 and 2) |
| Part 3, linked list | the nine functions, on empty lists, one node, 200000 nodes (no recursion); `del` called once per content; `ft_lstmap` keeps the original list intact |
| malloc fails | the test program replaces `malloc` and `free` and makes each `malloc` of `ft_strdup`, `ft_calloc`, `ft_substr`, `ft_strjoin`, `ft_strtrim`, `ft_split`, `ft_itoa`, `ft_strmapi`, `ft_lstnew` and `ft_lstmap` fail in turn: the result must be `NULL` and nothing may stay allocated; also what `ft_lstdelone` and `ft_lstclear` free |
| Memory | every test program again under valgrind (invalid reads and writes, leaks), or `leaks --atExit` on macOS |
| The Norm | `norminette include sources` |

What is skipped, and why (it shows as `SKIP`, never as a failure):

- `ft_atoi` with a number that does not fit an `int`, and the character functions with an
  `int` outside EOF and 0..255: undefined in the C standard, so the libc is no oracle.
- The "all files at the root of the repository" line of the subject: this project keeps
  `sources/` and `include/` on purpose.
- Memory: valgrind where it runs (Linux, the Docker image); on macOS `leaks` is used when
  valgrind is missing or does not run (it finds leaks, not invalid accesses); if neither is
  there the section is skipped.
- The Norm: skipped when `norminette` is not installed (the Docker image has it).

### A terminal with everything installed: `make docker-shell`

`make docker-shell` installs every dependency of the project in a Docker image (build-essential, valgrind, norminette), then opens a bash terminal inside it, in the project, with `libft.a` already built. Only Docker is needed on this computer. From that terminal you can build, test and run the project as on a Linux machine that has everything installed:

```sh
make docker-shell        # on this computer: builds the image, opens the terminal
make                     # inside: build and run
bash tests/mandatory.sh  # inside: the tests
exit                     # leaves the terminal; the container is removed
```

The terminal works on a copy of the project taken when the image was built: after changing the sources on this computer, type `exit` and run `make docker-shell` again.

### Testing on Linux with Docker

The `Dockerfile` builds libft in Debian, from scratch and with the same flags
(`-Wall -Wextra -Werror`), so the result does not depend on your machine, then runs
`tests/mandatory.sh` there. valgrind and norminette are installed in the image, so no
check is skipped for lack of a tool. `.dockerignore` keeps the objects, `libft.a` and
`test_out/` out of the image, so it never reuses a build made on your machine.

```sh
make docker-mandatory                              # tests/mandatory.sh in the image
make docker-shell                                  # bash inside the image
make docker-build && docker run --rm libft-test    # the same, by hand
make docker-clean                                  # remove the image
```

Each rule rebuilds the image first, so it always tests the current sources.
`make docker-mandatory` fails (its exit status is the number of failed checks) if the
library does not compile or a check fails.

A plain `make` that fails also prints, in yellow, `dependencies missing: run make
docker-shell to have them all inside the docker container` (`mk/hint.mk`). The build
runs as always, in a second `make`, and its exit status is kept: the line only comes
after its errors. Only the plain `make` does it: `make clean`, `make re`, any other
rule, a Ctrl-C and a `make` inside the container print nothing extra. A mistake in your
own code shows it too, so read the errors above it first. A project that builds this library with `make -C` stays quiet about it: only its own `make` says the line. `make docker-shell` gives a
shell in the Linux image, with `libft.a` built.

## Resources

- The man pages of each original function ([`man 3 strlcat`](https://man.openbsd.org/strlcat.3), [`man 3 memmove`](https://man7.org/linux/man-pages/man3/memmove.3.html), ...).
- The 42 subject `libft.pdf` and the norm [`en.norm.pdf`](https://github.com/42School/norminette/blob/master/pdf/en.norm.pdf).
- [Linux man pages online](https://man7.org/linux/man-pages/)
- [OpenBSD `strlcpy(3)` / `strlcat(3)`, the original definition of these functions](https://man.openbsd.org/strlcpy.3)
- [The C11 standard draft (N1570), for `memcpy` vs `memmove` and integer overflow](https://www.open-std.org/jtc1/sc22/wg14/www/docs/n1570.pdf)
- [Beej's Guide to C Programming, for pointers and memory](https://beej.us/guide/bgc/)

**Use of AI.** An AI assistant (Claude) reviewed the finished project against the subject, pointed out failures and explained why they did not match the subject, and proposed fixes.
