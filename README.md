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

make docker-mandatory  # make re on Linux, in Docker (see below)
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

### Testing on Linux with Docker

The `Dockerfile` builds libft in Debian, from scratch and with the same flags
(`-Wall -Wextra -Werror`), so the result does not depend on your machine. valgrind is
installed there to test the library with your own programs. The project has no test
scripts: the image proves that the library builds on Linux. `.dockerignore` keeps the
objects and `libft.a` out of the image, so it never reuses a build made on your machine.

```sh
make docker-mandatory                              # make re in the image
make docker-shell                                  # bash inside the image
make docker-build && docker run --rm libft-test    # the same, by hand
make docker-clean                                  # remove the image
```

Each rule rebuilds the image first, so it always builds the current sources.
`make docker-mandatory` fails if the library does not compile.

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
