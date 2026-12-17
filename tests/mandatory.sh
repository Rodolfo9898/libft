#!/bin/bash
# Mandatory checks of libft (libft.pdf, chapter IV): the Makefile, what libft.a holds, the
# three parts of the subject (libc functions, additional functions, linked list) against
# the libc of this machine, the failure of malloc, the leaks and the Norm.
# The libft of the subject has no bonus: the list functions are its Part 3.
# Exit status: the number of failed checks.
# bonus.sh runs mandatory_checks again, on the bonus build.

# What the bonus build must do too (the body is not indented: its strings stay as they were).
mandatory_checks() {
# The 43 functions of the subject, by part (IV.2, IV.3, IV.4).
PART1="ft_isalpha ft_isdigit ft_isalnum ft_isascii ft_isprint ft_strlen ft_memset ft_bzero ft_memcpy ft_memmove ft_strlcpy ft_strlcat ft_toupper ft_tolower
	ft_strchr ft_strrchr ft_strncmp ft_memchr ft_memcmp ft_strnstr ft_atoi ft_calloc ft_strdup"
PART2="ft_substr ft_strjoin ft_strtrim ft_split ft_itoa ft_strmapi ft_striteri ft_putchar_fd ft_putstr_fd ft_putendl_fd ft_putnbr_fd"
PART3="ft_lstnew ft_lstadd_front ft_lstsize ft_lstlast ft_lstadd_back ft_lstdelone ft_lstclear ft_lstiter ft_lstmap"
FUNCTIONS="$PART1 $PART2 $PART3"
SOURCES=$(find sources -name '*.c' | count_lines)

# The objects of the build, wherever the Makefile puts them (test_out/ holds our own).
objects_and_library() { find . -path "./$OUT" -prune -o \( -name '*.o' -o -name "$LIB" \) -print; }

# make_log name args: make with these arguments, its output kept in test_out/name.log
# (as it is) and test_out/name.txt (colours removed).
make_log() {
	local name=$1
	shift
	make "$@" >"$OUT/$name.log" 2>&1
	local status=$?
	strip_colors <"$OUT/$name.log" >"$OUT/$name.txt"
	return $status
}

# compiles name: "<compile commands> <of which -Wall -Wextra -Werror with cc>" in test_out/name.txt.
compile_lines() { awk '/ -c / { n++ } /^cc / && / -c / && / -Wall / && / -Wextra / && / -Werror / { f++ } END { print n + 0, f + 0 }' "$OUT/$1.txt"; }

# unchanged make args: the library and the objects keep their date after this make.
unchanged() {
	touch "$OUT/marker"
	sleep 1
	make "$@" >"$OUT/relink.log" 2>&1 || return 1
	[ -z "$(find . -path "./$OUT" -prune -o \( -name '*.o' -o -name "$LIB" \) -newer "$OUT/marker" -print)" ]
}

ui_section "Makefile (libft.pdf II and IV.1): the rules, cc -Wall -Wextra -Werror, ar, no relink"
for rule in "$LIB" all clean fclean re; do
	make -n "$rule" >/dev/null 2>&1
	check $? "the Makefile has the rule $rule"
done
! make -n no_such_rule_in_libft >/dev/null 2>&1
check $? "(control) make -n of a rule that does not exist fails, so the checks above mean something"
make_log fclean fclean
[ -z "$(objects_and_library)" ]
check $? "make fclean leaves no object and no $LIB"
make_log build
check $? "make builds the library"
[ -f "$LIB" ]
check $? "$LIB is created at the root of the repository"
ar t "$LIB" >"$OUT/members.txt" 2>&1
check $? "$LIB is an archive that ar can read"
[ -s "$OUT/members.txt" ] && ! grep -v '\.o$' "$OUT/members.txt" | grep -qv '^__\.SYMDEF'
check $? "the archive holds object files only"
set -- $(compile_lines build)
[ "$1" -eq "$SOURCES" ]
check $? "every .c file is compiled, once ($1 compile commands for $SOURCES files in sources/)"
[ "$2" -eq "$SOURCES" ]
check $? "every .c file is compiled by cc with -Wall -Wextra -Werror ($2 of $SOURCES)"
[ "$(grep -c "^ar rcs $LIB " "$OUT/build.txt")" -eq 1 ]
check $? "the library is made with ar rcs, once"
! grep -hv '^[[:space:]]*#' Makefile mk/*.mk | grep -qw libtool
check $? "libtool is not used (the subject forbids it; comments aside)"
! grep -hv '^[[:space:]]*#' Makefile mk/*.mk | grep -q -- '-std=c99'
check $? "-std=c99 is not used (the subject forbids it with restrict)"
unchanged
check $? "make again: nothing is rebuilt, no relink"
unchanged all
check $? "make all again: nothing is rebuilt"
unchanged "$LIB"
check $? "make $LIB again: nothing is rebuilt"
touch "$(find sources -name ft_isalpha.c | head -1)"
make_log touched
set -- $(compile_lines touched)
[ "$1" -eq 1 ] && grep -q "^ar rcs $LIB " "$OUT/touched.txt"
check $? "one source changed: only its object is recompiled, then the library is made again ($1 compile command)"
unchanged
check $? "and then nothing is left to do"
touch include/libft.h
make_log header
set -- $(compile_lines header)
[ "$1" -eq "$SOURCES" ]
check $? "libft.h changed: every object is recompiled ($1 of $SOURCES)"
make_log clean clean
[ -f "$LIB" ] && [ -z "$(find . -path "./$OUT" -prune -o -name '*.o' -print)" ]
check $? "make clean removes the objects and keeps $LIB"
make clean >/dev/null 2>&1
check $? "make clean when there is nothing to clean is not an error"
make_log fclean fclean
[ -z "$(objects_and_library)" ]
check $? "make fclean removes the objects and $LIB"
make fclean >/dev/null 2>&1
check $? "make fclean when there is nothing to remove is not an error"
make_log all all
[ -f "$LIB" ]
check $? "make all builds $LIB from nothing"
touch "$OUT/marker"
sleep 1
make_log re re
status=$?
set -- $(compile_lines re)
[ "$status" -eq 0 ] && [ "$1" -eq "$SOURCES" ] && [ "$LIB" -nt "$OUT/marker" ]
check $? "make re rebuilds everything: $1 of $SOURCES files compiled, $LIB made again"
make_log final
[ -f "$LIB" ]
check $? "make leaves libft.a built for the tests that follow"

ui_section "libft.a: what the library holds (libft.pdf IV.1 to IV.4)"
nm -g "$LIB" 2>/dev/null | awk 'NF == 3 && $2 == "T" { print $3 }' | symbol_name | sort >"$OUT/defined.txt"
for function in $FUNCTIONS; do echo "$function"; done | sort >"$OUT/expected.txt"
missing=$(comm -13 "$OUT/defined.txt" "$OUT/expected.txt" | tr '\n' ' ')
[ -z "$missing" ]
check $? "libft.a defines the $(echo $FUNCTIONS | wc -w | tr -d ' ') functions of the subject${missing:+ (missing: $missing)}"
extra=$(comm -23 "$OUT/defined.txt" "$OUT/expected.txt" | tr '\n' ' ')
[ -z "$extra" ]
check $? "libft.a defines nothing else: the helper functions are static${extra:+ (also global: $extra)}"
nm "$LIB" 2>/dev/null | awk 'NF == 3 && $2 ~ /^[BbDdCGgVv]$/ { print $3 }' | symbol_name >"$OUT/variables.txt"
[ ! -s "$OUT/variables.txt" ]
check $? "no global variable (nor a static one): no data or bss symbol in libft.a$([ -s "$OUT/variables.txt" ] && echo " ($(tr '\n' ' ' <"$OUT/variables.txt"))")"
mkdir "$OUT/objects"
(cd "$OUT/objects" && ar x "../../$LIB") >/dev/null 2>&1
bad_files=
for function in $FUNCTIONS; do
	[ -f "$OUT/objects/$function.o" ] || bad_files="$bad_files $function"
done
[ -z "$bad_files" ]
check $? "each function is in its own file, ft_<name>.o${bad_files:+ (not found:$bad_files)}"

# The external functions the subject allows each function (IV.2 to IV.4): none, unless listed.
allowed_externals() {
	case $1 in
	ft_calloc | ft_strdup | ft_substr | ft_strjoin | ft_strtrim | ft_itoa | ft_strmapi | ft_lstnew) echo malloc ;;
	ft_split | ft_lstmap) echo "malloc free" ;;
	ft_lstdelone | ft_lstclear) echo free ;;
	ft_putchar_fd | ft_putstr_fd | ft_putendl_fd | ft_putnbr_fd) echo write ;;
	esac
}
# nm -u prints "U name" on Linux and the bare name on macOS: the last field is the name on both.
# What the compiler may add by itself, on either system.
compiler_support='^(__stack_chk_fail|__stack_chk_guard|_GLOBAL_OFFSET_TABLE_|__chkstk_darwin)$'

externals_of() { # $1 = function: the undefined symbols of its object that are not libft's own
	nm -u "$OUT/objects/$1.o" 2>/dev/null | awk 'NF >= 1 && $NF !~ /:$/ { print $NF }' | symbol_name | grep -Ev "^ft_|$compiler_support" | sort -u | tr '\n' ' '
}
for part in "Part 1 (libc functions: no external function but malloc for calloc and strdup)|$PART1" \
	"Part 2 (additional functions: only the external functions the subject lists)|$PART2" \
	"Part 3 (linked list: only malloc and free where the subject lists them)|$PART3"; do
	bad=
	for function in ${part#*|}; do
		used=$(externals_of "$function")
		# A function may use less than the subject allows: only a function outside the list is wrong.
		for symbol in $used; do
			case " $(allowed_externals "$function") " in
			*" $symbol "*) ;;
			*) bad="$bad $function->$symbol" ;;
			esac
		done
	done
	[ -z "$bad" ]
	check $? "${part%%|*}${bad:+ -- uses:$bad}"
done
ui_skip "libft.pdf IV.1: \"all files at the root of the repository\" -- this project keeps sources/ and include/ on purpose: not checked"

ui_section "Prototypes (libft.pdf IV.2 to IV.4): each function has the prototype of the subject, libft.h stands alone"
cat >"$OUT/protos.c" <<'EOF'
#include "libft.h"
#include "libft.h"

/* Each function is assigned to a pointer of the exact type of the subject (no restrict): the compiler, with
 * -Werror, refuses a prototype that differs, in a parameter, in a const, or in the return type. */
int				(*p_isalpha)(int) = ft_isalpha;
int				(*p_isdigit)(int) = ft_isdigit;
int				(*p_isalnum)(int) = ft_isalnum;
int				(*p_isascii)(int) = ft_isascii;
int				(*p_isprint)(int) = ft_isprint;
int				(*p_toupper)(int) = ft_toupper;
int				(*p_tolower)(int) = ft_tolower;
size_t			(*p_strlen)(const char *) = ft_strlen;
void			*(*p_memset)(void *, int, size_t) = ft_memset;
void			(*p_bzero)(void *, size_t) = ft_bzero;
void			*(*p_memcpy)(void *, const void *, size_t) = ft_memcpy;
void			*(*p_memmove)(void *, const void *, size_t) = ft_memmove;
void			*(*p_memchr)(const void *, int, size_t) = ft_memchr;
int				(*p_memcmp)(const void *, const void *, size_t) = ft_memcmp;
void			*(*p_calloc)(size_t, size_t) = ft_calloc;
size_t			(*p_strlcpy)(char *, const char *, size_t) = ft_strlcpy;
size_t			(*p_strlcat)(char *, const char *, size_t) = ft_strlcat;
char			*(*p_strchr)(const char *, int) = ft_strchr;
char			*(*p_strrchr)(const char *, int) = ft_strrchr;
int				(*p_strncmp)(const char *, const char *, size_t) = ft_strncmp;
char			*(*p_strnstr)(const char *, const char *, size_t) = ft_strnstr;
char			*(*p_strdup)(const char *) = ft_strdup;
int				(*p_atoi)(const char *) = ft_atoi;
char			*(*p_itoa)(int) = ft_itoa;
char			*(*p_substr)(char const *, unsigned int, size_t) = ft_substr;
char			*(*p_strjoin)(char const *, char const *) = ft_strjoin;
char			*(*p_strtrim)(char const *, char const *) = ft_strtrim;
char			**(*p_split)(char const *, char) = ft_split;
char			*(*p_strmapi)(char const *, char (*)(unsigned int, char)) = ft_strmapi;
void			(*p_striteri)(char *, void (*)(unsigned int, char *)) = ft_striteri;
void			(*p_putchar_fd)(char, int) = ft_putchar_fd;
void			(*p_putstr_fd)(char *, int) = ft_putstr_fd;
void			(*p_putendl_fd)(char *, int) = ft_putendl_fd;
void			(*p_putnbr_fd)(int, int) = ft_putnbr_fd;
t_list			*(*p_lstnew)(void *) = ft_lstnew;
void			(*p_lstadd_front)(t_list **, t_list *) = ft_lstadd_front;
unsigned int	(*p_lstsize)(t_list *) = ft_lstsize;
t_list			*(*p_lstlast)(t_list *) = ft_lstlast;
void			(*p_lstadd_back)(t_list **, t_list *) = ft_lstadd_back;
void			(*p_lstdelone)(t_list *, void (*)(void *)) = ft_lstdelone;
void			(*p_lstclear)(t_list **, void (*)(void *)) = ft_lstclear;
void			(*p_lstiter)(t_list *, void (*)(void *)) = ft_lstiter;
t_list			*(*p_lstmap)(t_list *, void *(*)(void *), void (*)(void *)) = ft_lstmap;

/* The structure of IV.4: t_list is struct s_list, with content (void *) then next (struct s_list *). */
struct s_list	*p_node = (t_list *)0;
void			**p_content = &((t_list *)0)->content;
struct s_list	**p_next = &((t_list *)0)->next;

int	main(void)
{
	t_list	node;

	node.content = (void *)0;
	node.next = (struct s_list *)0;
	return (sizeof(node) != 2 * sizeof(void *) || sizeof(unsigned int) != sizeof(ft_lstsize((t_list *)0)));
}
EOF
if cc -Wall -Wextra -Werror -I include -o "$OUT/protos" "$OUT/protos.c" "$LIB" >"$OUT/protos.build.log" 2>&1; then
	"$OUT/protos"
	check $? "the 43 prototypes are those of the subject, t_list is { void *content; struct s_list *next; }, libft.h can be included twice"
else
	check 1 "the prototypes of libft.h are those of the subject (test_out/protos.build.log)"
	sed 's/^/        /' "$OUT/protos.build.log" | head -12
fi
! grep -rqw restrict include sources
check $? "no prototype nor code uses restrict (the subject forbids it)"

ui_section "Part 1 - Libc functions: characters (isalpha isdigit isalnum isascii isprint toupper tolower)"
cat >"$OUT/chars.c" <<'EOF'
#include "t.h"

/* Every int the libc defines: EOF and the 256 bytes. The subject asks for 1 or 0, not "non zero". */
static void	class_test(const char *name, int (*ft)(int), int (*libc)(int))
{
	int	c;

	for (c = -1; c <= 255; c++)
		BAD(ft(c) != (libc(c) != 0), "c = %d: got %d, the libc says %d", c, ft(c), libc(c) != 0);
	report("%s: 1 when the libc says yes, 0 when it says no, for EOF and every byte 0..255", name);
}

TEST(ft_isalpha)
{
	class_test("ft_isalpha", ft_isalpha, isalpha);
	ok(ft_isalpha('a') == 1 && ft_isalpha('Z') == 1 && ft_isalpha('0') == 0 && ft_isalpha('@') == 0
		&& ft_isalpha('[') == 0 && ft_isalpha('`') == 0 && ft_isalpha('{') == 0 && ft_isalpha(0xe9) == 0,
		"ft_isalpha: the edges of both ranges, and a byte >= 128");
}

TEST(ft_isdigit)
{
	class_test("ft_isdigit", ft_isdigit, isdigit);
	ok(ft_isdigit('0') == 1 && ft_isdigit('9') == 1 && ft_isdigit('/') == 0 && ft_isdigit(':') == 0,
		"ft_isdigit: '0' and '9' are digits, '/' and ':' are not");
}

TEST(ft_isalnum)
{
	class_test("ft_isalnum", ft_isalnum, isalnum);
	ok(ft_isalnum('a') == 1 && ft_isalnum('9') == 1 && ft_isalnum('Z') == 1 && ft_isalnum('_') == 0 && ft_isalnum(' ') == 0,
		"ft_isalnum: letters and digits, not '_' nor ' '");
}

TEST(ft_isascii)
{
	class_test("ft_isascii", ft_isascii, isascii);
	ok(ft_isascii(0) == 1 && ft_isascii(127) == 1 && ft_isascii(128) == 0 && ft_isascii(255) == 0,
		"ft_isascii: 0 and 127 are ASCII, 128 and 255 are not");
}

TEST(ft_isprint)
{
	class_test("ft_isprint", ft_isprint, isprint);
	ok(ft_isprint(' ') == 1 && ft_isprint('~') == 1 && ft_isprint(31) == 0 && ft_isprint(127) == 0 && ft_isprint(200) == 0,
		"ft_isprint: from ' ' to '~', not 31, 127 nor a byte >= 128");
}

static void	case_test(const char *name, int (*ft)(int), int (*libc)(int))
{
	int	c;

	for (c = -1; c <= 255; c++)
		BAD(ft(c) != libc(c), "c = %d: got %d, the libc says %d", c, ft(c), libc(c));
	report("%s: the same as the libc for EOF and every byte 0..255 (bytes >= 128 unchanged)", name);
}

TEST(ft_toupper)
{
	case_test("ft_toupper", ft_toupper, toupper);
	ok(ft_toupper('a') == 'A' && ft_toupper('z') == 'Z' && ft_toupper('A') == 'A' && ft_toupper('`') == '`'
		&& ft_toupper('{') == '{' && ft_toupper('0') == '0', "ft_toupper: only a..z change");
}

TEST(ft_tolower)
{
	case_test("ft_tolower", ft_tolower, tolower);
	ok(ft_tolower('A') == 'a' && ft_tolower('Z') == 'z' && ft_tolower('a') == 'a' && ft_tolower('@') == '@'
		&& ft_tolower('[') == '[' && ft_tolower('0') == '0', "ft_tolower: only A..Z change");
}
EOF
run_suite chars
ui_skip "characters: an int outside EOF and 0..255 is undefined for the libc functions: not compared"

ui_section "Part 1 - Libc functions: memory (memset bzero memcpy memmove memchr memcmp calloc)"
cat >"$OUT/memory.c" <<'EOF'
#include "t.h"

/* A buffer of n bytes inside a bigger one, the 16 bytes before and after filled with a pattern. */
static unsigned char	*framed(size_t n, unsigned seed)
{
	unsigned char	*p;

	p = M(n + 32);
	fill(p, n + 32, seed);
	return (p + 16);
}

TEST(ft_memset)
{
	int				values[] = {0, 65, 127, 128, 200, 255, 256 + 66, -1, -128, INT_MAX};
	unsigned char	*a;
	unsigned char	*b;
	size_t			n;
	size_t			v;

	for (v = 0; v < sizeof(values) / sizeof(*values); v++)
	{
		for (n = 0; n <= 40; n++)
		{
			a = framed(n, 7);
			b = framed(n, 7);
			memset(a, values[v], n);
			BAD(ft_memset(b, values[v], n) != b, "n = %zu, value %d: the return value is not the pointer", n, values[v]);
			BAD(memcmp(a - 16, b - 16, n + 32) != 0, "n = %zu, value %d: the buffer (or the bytes around it) differs from the libc's", n, values[v]);
		}
	}
	report("ft_memset: the same bytes as the libc for n = 0..40 and ten values (0, 255, 322, -1, INT_MAX...), nothing written outside n, returns the pointer");
	a = M(100000);
	b = M(100000);
	memset(a, 0x80, 100000);
	ft_memset(b, 0x80, 100000);
	ok(memcmp(a, b, 100000) == 0, "ft_memset: 100000 bytes of 0x80");
}

TEST(ft_bzero)
{
	unsigned char	*a;
	unsigned char	*b;
	size_t			n;

	for (n = 0; n <= 40; n++)
	{
		a = framed(n, 9);
		b = framed(n, 9);
		bzero(a, n);
		ft_bzero(b, n);
		BAD(memcmp(a - 16, b - 16, n + 32) != 0, "n = %zu: the buffer (or the bytes around it) differs from the libc's", n);
	}
	report("ft_bzero: the same bytes as the libc for n = 0..40 (n = 0 touches nothing, nothing written outside n)");
}

TEST(ft_memcpy)
{
	unsigned char	*src;
	unsigned char	*a;
	unsigned char	*b;
	size_t			n;
	size_t			off;

	for (n = 0; n <= 64; n++)
	{
		for (off = 0; off < 8; off++)
		{
			src = M(n + 8);
			fill(src, n + 8, 3 + n);
			a = framed(n + 8, 5);
			b = framed(n + 8, 5);
			memcpy(a + off, src + 7 - off, n);
			BAD(ft_memcpy(b + off, src + 7 - off, n) != b + off, "n = %zu: the return value is not dest", n);
			BAD(memcmp(a - 16, b - 16, n + 8 + 32) != 0, "n = %zu, offset %zu: differs from the libc's (bytes >= 128 included)", n, off);
		}
	}
	report("ft_memcpy: the same bytes as the libc for n = 0..64 and 8 alignments, nothing written outside n, returns dest");
	src = M(1 << 20);
	a = M(1 << 20);
	fill(src, 1 << 20, 1);
	ft_memcpy(a, src, 1 << 20);
	ok(memcmp(a, src, 1 << 20) == 0, "ft_memcpy: 1 MiB");
}

TEST(ft_memmove)
{
	unsigned char	a[96];
	unsigned char	b[96];
	size_t			len;
	size_t			from;
	size_t			to;
	unsigned char	*src;
	unsigned char	*dst;

	for (len = 0; len <= 32; len++)
	{
		for (from = 0; from <= 32; from++)
		{
			for (to = 0; to <= 32; to++)
			{
				fill(a, sizeof(a), len);
				memcpy(b, a, sizeof(a));
				memmove(a + to, a + from, len);
				BAD(ft_memmove(b + to, b + from, len) != b + to, "the return value is not dest");
				BAD(memcmp(a, b, sizeof(a)) != 0, "len %zu, src +%zu, dest +%zu: %s", len, from, to,
					to > from ? "dest after src (the copy must go backwards)" : "dest before src");
			}
		}
	}
	report("ft_memmove: the same as the libc for every overlap: len 0..32, src and dest 0..32 apart in one buffer (forward, backward, same address)");
	src = M(5000);
	fill(src, 5000, 4);
	dst = M(5000);
	memcpy(dst, src, 5000);
	ft_memmove(dst + 1, dst, 4999);
	ok(memcmp(dst + 1, src, 4999) == 0 && dst[0] == src[0], "ft_memmove: 4999 bytes moved one byte up, overlapping");
	ft_memmove(dst, dst + 1, 4999);
	ok(memcmp(dst, src, 4999) == 0, "ft_memmove: and back one byte down");
	a[0] = 42;
	ft_memmove(a, a + 1, 0);
	ok(a[0] == 42, "ft_memmove: n = 0 changes nothing");
}

static const int	g_search[] = {0, 1, 'a', 127, 128, 200, 255, 256 + 'a', -1, -56, 1000};

TEST(ft_memchr)
{
	unsigned char	*s;
	size_t			n;
	size_t			k;
	size_t			i;

	for (n = 0; n <= 24; n++)
	{
		s = M(n);
		fill(s, n, 100 + n);
		if (n > 3)
			s[n - 2] = 'a';
		for (i = 0; i < sizeof(g_search) / sizeof(*g_search); i++)
		{
			for (k = 0; k <= n; k++)
				BAD(ft_memchr(s, g_search[i], k) != memchr(s, g_search[i], k),
					"n = %zu, c = %d, searching %zu byte(s): got %p, the libc says %p", n, g_search[i], k,
					ft_memchr(s, g_search[i], k), memchr(s, g_search[i], k));
		}
		for (k = 0; k < n; k++)
			BAD(ft_memchr(s, s[k], n) != memchr(s, s[k], n), "n = %zu: looking for the byte at %zu", n, k);
	}
	report("ft_memchr: the same pointer as the libc for 11 values of c (255, 321 = 'a' + 256, -1...), every n and every length searched, and for each byte of the buffer");
	s = B("abc", 3);
	ok(ft_memchr(s, 'c', 2) == NULL, "ft_memchr: does not look at the byte at index n");
	ok(ft_memchr(s, 'a', 0) == NULL, "ft_memchr: n = 0 finds nothing, even when the first byte matches");
	s = B("a\0b", 3);
	ok(ft_memchr(s, 'b', 3) == s + 2 && ft_memchr(s, 0, 3) == s + 1, "ft_memchr: goes past a NUL byte, and finds it");
	s = B("xaxa", 4);
	ok(ft_memchr(s, 'a', 4) == s + 1, "ft_memchr: the first match");
}

TEST(ft_memcmp)
{
	static const unsigned char	alphabet[] = {0, 127, 128, 255};
	unsigned char				x[3];
	unsigned char				y[3];
	unsigned char				*a;
	unsigned char				*b;
	size_t						n;
	int							i;
	int							j;

	for (i = 0; i < 64; i++)
	{
		for (j = 0; j < 64; j++)
		{
			x[0] = alphabet[i & 3];
			x[1] = alphabet[(i >> 2) & 3];
			x[2] = alphabet[(i >> 4) & 3];
			y[0] = alphabet[j & 3];
			y[1] = alphabet[(j >> 2) & 3];
			y[2] = alphabet[(j >> 4) & 3];
			for (n = 0; n <= 3; n++)
			{
				a = B(x, 3);
				b = B(y, 3);
				BAD(SGN(ft_memcmp(a, b, n)) != SGN(memcmp(a, b, n)), "n = %zu, %02x%02x%02x vs %02x%02x%02x: got %d, the libc says %d",
					n, x[0], x[1], x[2], y[0], y[1], y[2], ft_memcmp(a, b, n), memcmp(a, b, n));
			}
		}
	}
	report("ft_memcmp: the same sign as the libc for every pair of 3 bytes among 00 7f 80 ff, for n = 0..3 (bytes are unsigned: 80 > 7f)");
	a = B("abc\0x", 5);
	b = B("abc\0y", 5);
	ok(ft_memcmp(a, b, 4) == 0 && ft_memcmp(a, b, 5) < 0, "ft_memcmp: goes past a NUL byte, and stops at n");
	ok(ft_memcmp(a, b, 0) == 0, "ft_memcmp: n = 0 gives 0");
	ok(ft_memcmp(a, a, 5) == 0, "ft_memcmp: the same buffer gives 0");
	a = B("\xff", 1);
	b = B("\x01", 1);
	ok(ft_memcmp(a, b, 1) > 0 && ft_memcmp(b, a, 1) < 0, "ft_memcmp: 0xff > 0x01 (unsigned bytes)");
}

TEST(ft_calloc)
{
	static const size_t	sizes[][2] = {{1, 1}, {7, 13}, {100, 100}, {1, 100000}, {3, 1}, {1, 4096}, {64, 8}};
	size_t				i;
	size_t				k;
	unsigned char		*p;
	unsigned char		*q;

	for (i = 0; i < sizeof(sizes) / sizeof(*sizes); i++)
	{
		p = ft_calloc(sizes[i][0], sizes[i][1]);
		BAD(!p, "calloc(%zu, %zu) returns NULL", sizes[i][0], sizes[i][1]);
		for (k = 0; p && k < sizes[i][0] * sizes[i][1]; k++)
			BAD(p[k] != 0, "calloc(%zu, %zu): byte %zu is not 0", sizes[i][0], sizes[i][1], k);
		if (p)
			memset(p, 0xaa, sizes[i][0] * sizes[i][1]);
		free(p);
	}
	report("ft_calloc: the whole block is zeroed and usable, for 7 sizes (nmemb * size bytes)");
	p = malloc(4096);
	memset(p, 0xaa, 4096);
	free(p);
	q = ft_calloc(1, 4096);
	for (k = 0; k < 4096; k++)
		BAD(q && q[k] != 0, "byte %zu is not 0", k);
	report("ft_calloc: zeroed even over memory that has just been freed full of 0xaa");
	free(q);
	p = ft_calloc(0, 0);
	q = ft_calloc(0, 0);
	ok(p != NULL && q != NULL && p != q, "ft_calloc(0, 0): a unique pointer that can be freed (subject, IV.2)");
	free(p);
	free(q);
	p = ft_calloc(0, 10);
	q = ft_calloc(10, 0);
	ok(p != NULL && q != NULL && p != q, "ft_calloc: nmemb = 0, or size = 0, gives a unique pointer that can be freed");
	free(p);
	free(q);
	p = ft_calloc(SIZE_MAX, 0);
	ok(p != NULL, "ft_calloc(SIZE_MAX, 0): size 0 is a valid pointer, whatever nmemb is");
	free(p);
	ok(ft_calloc(SIZE_MAX, 2) == NULL, "ft_calloc(SIZE_MAX, 2): nmemb * size overflows: NULL");
	ok(ft_calloc(2, SIZE_MAX) == NULL, "ft_calloc(2, SIZE_MAX): nmemb * size overflows: NULL");
	ok(ft_calloc(SIZE_MAX / 2 + 1, 2) == NULL, "ft_calloc(SIZE_MAX / 2 + 1, 2): the product is exactly 2^64: NULL, not a block of 0 bytes");
	ok(ft_calloc(SIZE_MAX, SIZE_MAX) == NULL, "ft_calloc(SIZE_MAX, SIZE_MAX): NULL");
	ok(ft_calloc((size_t)1 << (sizeof(size_t) * 4), (size_t)1 << (sizeof(size_t) * 4)) == NULL, "ft_calloc(2^32, 2^32): the product wraps to 0: NULL");
}
EOF
run_suite memory

ui_section "Part 1 - Libc functions: strings (strlen strlcpy strlcat strchr strrchr strncmp strnstr strdup)"
cat >"$OUT/strings.c" <<'EOF'
#include "t.h"

/* strlcpy, strlcat and strnstr are not in every libc (glibc has no strnstr, and only
 * recent ones have strlcpy and strlcat): these are the definitions of OpenBSD. */
static size_t	ref_strlcpy(char *dst, const char *src, size_t dsize)
{
	const char	*osrc = src;
	size_t		nleft = dsize;

	if (nleft != 0)
	{
		while (--nleft != 0)
		{
			if ((*dst++ = *src++) == '\0')
				break ;
		}
	}
	if (nleft == 0)
	{
		if (dsize != 0)
			*dst = '\0';
		while (*src++)
			;
	}
	return (src - osrc - 1);
}

static size_t	ref_strlcat(char *dst, const char *src, size_t dsize)
{
	const char	*odst = dst;
	const char	*osrc = src;
	size_t		n = dsize;
	size_t		dlen;

	while (n-- != 0 && *dst != '\0')
		dst++;
	dlen = dst - odst;
	n = dsize - dlen;
	if (n-- == 0)
		return (dlen + strlen(src));
	while (*src != '\0')
	{
		if (n != 0)
		{
			*dst++ = *src;
			n--;
		}
		src++;
	}
	*dst = '\0';
	return (dlen + (src - osrc));
}

static char	*ref_strnstr(const char *s, const char *find, size_t len)
{
	size_t	flen = strlen(find);

	if (flen == 0)
		return ((char *)s);
	for (; len >= flen && *s; s++, len--)
	{
		if (*s == *find && strncmp(s, find, flen) == 0)
			return ((char *)s);
	}
	return (NULL);
}

static char	*text(size_t len, int high)
{
	char	*s;
	size_t	i;

	s = M(len + 1);
	for (i = 0; i < len; i++)
		s[i] = high ? (char)(0xe0 + i % 16) : (char)('a' + i % 26);
	s[len] = '\0';
	return (s);
}

TEST(ft_strlen)
{
	size_t	len;
	char	*s;

	for (len = 0; len <= 300; len++)
	{
		s = text(len, 0);
		BAD(ft_strlen(s) != strlen(s), "length %zu: got %zu", len, ft_strlen(s));
		s = text(len, 1);
		BAD(ft_strlen(s) != strlen(s), "length %zu, bytes >= 128: got %zu", len, ft_strlen(s));
	}
	report("ft_strlen: the same as the libc for the lengths 0..300 (the empty string included), with bytes >= 128 too");
	s = text(1 << 20, 0);
	ok(ft_strlen(s) == (size_t)(1 << 20), "ft_strlen: a string of 1 MiB");
	s = B("ab\0cd", 5);
	ok(ft_strlen(s) == 2, "ft_strlen: stops at the first NUL");
}

TEST(ft_strlcpy)
{
	size_t	dsize;
	size_t	slen;
	int		high;
	char	*src;
	char	*a;
	char	*b;
	char	*c;
	size_t	r1;
	size_t	r2;

	for (high = 0; high < 2; high++)
	{
		for (dsize = 0; dsize <= 12; dsize++)
		{
			for (slen = 0; slen <= 10; slen++)
			{
				src = text(slen, high);
				a = M(dsize + 4);
				b = M(dsize + 4);
				memset(a, 'Z', dsize + 4);
				memset(b, 'Z', dsize + 4);
				r1 = ref_strlcpy(a, src, dsize);
				r2 = ft_strlcpy(b, src, dsize);
				BAD(r1 != r2, "size %zu, src of %zu char(s): returns %zu, expected %zu", dsize, slen, r2, r1);
				BAD(memcmp(a, b, dsize + 4) != 0, "size %zu, src of %zu char(s): the buffer is \"%.*s\", expected \"%.*s\" (NUL, and nothing written after size)",
					dsize, slen, (int)dsize + 4, b, (int)dsize + 4, a);
				if (dsize > 0)
				{
					c = M(dsize);
					BAD(ft_strlcpy(c, src, dsize) != r1 || strcmp(a, c) != 0, "size %zu, src of %zu char(s), buffer of exactly size bytes", dsize, slen);
				}
			}
		}
	}
	report("ft_strlcpy: the same return value and bytes as strlcpy (OpenBSD) for sizes 0..12 and sources of 0..10 chars, with bytes >= 128 (size 0 touches nothing, always a NUL, nothing after size)");
	src = S("hello");
	a = M(6);
	ok(ft_strlcpy(a, src, SIZE_MAX) == 5 && strcmp(a, "hello") == 0, "ft_strlcpy: size SIZE_MAX copies the string, no more");
}

TEST(ft_strlcat)
{
	size_t	dsize;
	size_t	dlen;
	size_t	slen;
	char	*src;
	char	*a;
	char	*b;
	char	*c;
	size_t	bs;
	size_t	r1;
	size_t	r2;

	for (dlen = 0; dlen <= 6; dlen++)
	{
		for (dsize = 0; dsize <= 14; dsize++)
		{
			for (slen = 0; slen <= 8; slen++)
			{
				bs = (dsize > dlen + 1 ? dsize : dlen + 1) + 4;
				src = text(slen, slen % 2);
				a = M(bs);
				b = M(bs);
				memset(a, 'Z', bs);
				memset(b, 'Z', bs);
				memset(a, 'D', dlen);
				memset(b, 'D', dlen);
				a[dlen] = b[dlen] = '\0';
				r1 = ref_strlcat(a, src, dsize);
				r2 = ft_strlcat(b, src, dsize);
				BAD(r1 != r2, "dest of %zu, size %zu, src of %zu: returns %zu, expected %zu", dlen, dsize, slen, r2, r1);
				BAD(memcmp(a, b, bs) != 0, "dest of %zu, size %zu, src of %zu: the buffer is \"%.*s\", expected \"%.*s\"", dlen, dsize, slen,
					(int)bs, b, (int)bs, a);
				if (dsize > 0 && dsize <= dlen)
				{
					c = M(dsize);
					memset(c, 'D', dsize);
					r2 = ft_strlcat(c, src, dsize);
					BAD(r2 != dsize + slen, "dest not terminated within size %zu: returns %zu, expected %zu", dsize, r2, dsize + slen);
					BAD(memcmp(c, "DDDDDDDDDDDDDD", dsize) != 0, "dest not terminated within size %zu: modified", dsize);
				}
			}
		}
	}
	report("ft_strlcat: the same return value and bytes as strlcat (OpenBSD) for dest of 0..6 chars, sizes 0..14, sources of 0..8 (size <= len(dest): returns size + len(src), dest not read past size nor written)");
	a = M(20);
	strcpy(a, "Hello, ");
	ok(ft_strlcat(a, "World!", 20) == 13 && strcmp(a, "Hello, World!") == 0, "ft_strlcat: \"Hello, \" + \"World!\"");
	a = M(8);
	strcpy(a, "Hello, ");
	ok(ft_strlcat(a, "World!", 8) == 13 && strcmp(a, "Hello, ") == 0, "ft_strlcat: no room left: size 8 keeps \"Hello, \", returns 13");
}

static const char	*g_strs[] = {"", "a", "abc", "abca", "hello world", "\xe9\xe9" "a\xff", "zzz"};
static const int	g_chars[] = {0, 'a', 'b', 'z', 'l', ' ', 0xe9, 233, 255, -1, -23, 256 + 'a', 321, 1000};

static void	find_test(const char *name, char *(*ft)(const char *, int), char *(*libc)(const char *, int))
{
	size_t	i;
	size_t	k;
	char	*s;

	for (i = 0; i < sizeof(g_strs) / sizeof(*g_strs); i++)
	{
		for (k = 0; k < sizeof(g_chars) / sizeof(*g_chars); k++)
		{
			s = S(g_strs[i]);
			BAD(ft(s, g_chars[k]) != libc(s, g_chars[k]), "s = \"%s\", c = %d: got offset %ld, the libc says %ld", g_strs[i], g_chars[k],
				ft(s, g_chars[k]) ? (long)(ft(s, g_chars[k]) - s) : -1L, libc(s, g_chars[k]) ? (long)(libc(s, g_chars[k]) - s) : -1L);
		}
	}
	report("%s: the same pointer as the libc for 7 strings (empty, bytes >= 128...) and 14 values of c (0, 233, 255, -1, 321 = 'a' + 256...)", name);
}

TEST(ft_strchr)
{
	char	*s;

	find_test("ft_strchr", ft_strchr, strchr);
	s = S("");
	ok(ft_strchr(s, 0) == s, "ft_strchr: c = 0 in the empty string is the terminator, at its start");
	s = S("abcabc");
	ok(ft_strchr(s, 'c') == s + 2 && ft_strchr(s, 0) == s + 6, "ft_strchr: the first match, and the terminator for c = 0");
}

TEST(ft_strrchr)
{
	char	*s;

	find_test("ft_strrchr", ft_strrchr, strrchr);
	s = S("abcabc");
	ok(ft_strrchr(s, 'c') == s + 5 && ft_strrchr(s, 'a') == s + 3 && ft_strrchr(s, 0) == s + 6, "ft_strrchr: the last match, and the terminator for c = 0");
	ok(ft_strrchr(s, 'z') == NULL, "ft_strrchr: NULL when c is not there");
}

TEST(ft_strncmp)
{
	static const char	*list[] = {"", "a", "ab", "abc", "abd", "b", "\x80", "\x7f", "\xff", "a\xe9", "a\x7f", "abcdefgh", "abcdefgx"};
	static const size_t	ns[] = {0, 1, 2, 3, 4, 5, 8, 9, 100, SIZE_MAX};
	size_t				i;
	size_t				j;
	size_t				k;
	char				*a;
	char				*b;

	for (i = 0; i < sizeof(list) / sizeof(*list); i++)
	{
		for (j = 0; j < sizeof(list) / sizeof(*list); j++)
		{
			for (k = 0; k < sizeof(ns) / sizeof(*ns); k++)
			{
				a = S(list[i]);
				b = S(list[j]);
				BAD(SGN(ft_strncmp(a, b, ns[k])) != SGN(strncmp(a, b, ns[k])), "\"%s\" vs \"%s\", n = %zu: got %d, the libc says %d",
					list[i], list[j], ns[k], ft_strncmp(a, b, ns[k]), strncmp(a, b, ns[k]));
			}
		}
	}
	report("ft_strncmp: the same sign as the libc for 13 strings (empty, bytes >= 128), every pair, and n = 0, 1... 100, SIZE_MAX (unsigned chars: \\x80 > \\x7f)");
	a = B("abc\0def", 8);
	b = B("abc\0xyz", 8);
	ok(ft_strncmp(a, b, 7) == 0, "ft_strncmp: stops at the NUL: what follows is not compared");
	ok(ft_strncmp("abc", "abd", 0) == 0, "ft_strncmp: n = 0 gives 0");
	ok(ft_strncmp("abc", "abc", 3) == 0 && ft_strncmp("abc", "abcd", 3) == 0 && ft_strncmp("abc", "abcd", 4) < 0, "ft_strncmp: n stops the comparison");
	ok(ft_strncmp("a", "\xe9", 1) < 0 && ft_strncmp("\xe9", "a", 1) > 0, "ft_strncmp: 'a' < 0xe9 (the bytes are unsigned)");
}

TEST(ft_strnstr)
{
	static const char	*hay[] = {"", "a", "abc", "hello world", "aaab", "abcabc", "lorem ipsum dolor sit amet", "\xe9\xe9x"};
	static const char	*needle[] = {"", "a", "abc", "ab", "c", "world", "aab", "zzz", "abcd", "lo w", "bcab", "\xe9x", "sit", "t"};
	size_t				i;
	size_t				j;
	size_t				len;
	char				*h;
	char				*n;

	for (i = 0; i < sizeof(hay) / sizeof(*hay); i++)
	{
		for (j = 0; j < sizeof(needle) / sizeof(*needle); j++)
		{
			for (len = 0; len <= strlen(hay[i]) + 3; len++)
			{
				h = S(hay[i]);
				n = S(needle[j]);
				BAD(ft_strnstr(h, n, len) != ref_strnstr(h, n, len), "\"%s\" in \"%s\", len = %zu: got offset %ld, expected %ld", needle[j], hay[i], len,
					ft_strnstr(h, n, len) ? (long)(ft_strnstr(h, n, len) - h) : -1L, ref_strnstr(h, n, len) ? (long)(ref_strnstr(h, n, len) - h) : -1L);
			}
			h = S(hay[i]);
			n = S(needle[j]);
			BAD(ft_strnstr(h, n, SIZE_MAX) != ref_strnstr(h, n, SIZE_MAX), "\"%s\" in \"%s\", len = SIZE_MAX", needle[j], hay[i]);
		}
	}
	report("ft_strnstr: the same pointer as strnstr (BSD) for 8 haystacks, 14 needles, every len from 0 to strlen + 3, and SIZE_MAX");
	h = S("hello world");
	ok(ft_strnstr(h, "world", 11) == h + 6, "ft_strnstr: \"world\" in \"hello world\", len 11");
	ok(ft_strnstr(h, "world", 10) == NULL, "ft_strnstr: \"world\" is cut by len 10");
	h = S("abc");
	ok(ft_strnstr(h, "", 0) == h, "ft_strnstr: an empty needle gives the haystack, even with len 0");
	ok(ft_strnstr(h, "abcd", 10) == NULL, "ft_strnstr: a needle longer than the haystack");
}

TEST(ft_strdup)
{
	static const char	*list[] = {"", "a", "hello world", "\xe9\xff\x80z"};
	size_t				i;
	char				*s;
	char				*d;

	for (i = 0; i < sizeof(list) / sizeof(*list); i++)
	{
		s = S(list[i]);
		d = ft_strdup(s);
		BAD(!d || d == s || strcmp(d, list[i]) != 0, "\"%s\": the copy is wrong or is not a new block", list[i]);
		free(d);
	}
	report("ft_strdup: an equal string in a new block, for the empty string, 1 char, bytes >= 128");
	s = text(10000, 0);
	d = ft_strdup(s);
	ok(d && strcmp(d, s) == 0 && d != s, "ft_strdup: 10000 chars");
	if (d)
		d[0] = '#';
	ok(s[0] == 'a', "ft_strdup: the copy is independent of the original");
	free(d);
}
EOF
run_suite strings

ui_section "Part 1 and 2 - conversions (atoi itoa)"
cat >"$OUT/convert.c" <<'EOF'
#include "t.h"

TEST(ft_atoi)
{
	static const char	*list[] = {"0", "1", "-1", "+1", "42", "-42", "+42", "  42", "\t\n\v\f\r 42", "\n-7", " +7", "2147483647", "-2147483648",
		"00000000000000000000000000000042", "-0", "+0", "000", "42abc", "abc", "", " ", "-", "+", "--5", "++5", "+-5", "-+5", "- 5", "+ 5", "5-", "5 6",
		"4 2", "0x1A", "1e5", "\b5", "\x1f" "5", "\xa0" "5", "  -  5", "12345678", "-12345678", "2147483646", "-2147483647", "0042", "-0042", "1.9",
		"\xe2\x82\xac" "5", "9", "10", "99", "100", "-99", "-100", "0 1"};
	char				buf[64];
	char				*s;
	size_t				i;
	int					n;

	for (i = 0; i < sizeof(list) / sizeof(*list); i++)
	{
		s = S(list[i]);
		BAD(ft_atoi(s) != atoi(s), "\"%s\": got %d, the libc says %d", list[i], ft_atoi(s), atoi(s));
	}
	report("ft_atoi: the same as the libc for %d strings: signs, the 6 white spaces, leading zeros, INT_MIN and INT_MAX, text, an empty string, \"--5\", \"- 5\"...", (int)(sizeof(list) / sizeof(*list)));
	for (n = -3000; n <= 3000; n++)
	{
		snprintf(buf, sizeof(buf), "%d", n);
		s = S(buf);
		BAD(ft_atoi(s) != n, "\"%s\": got %d", buf, ft_atoi(s));
		snprintf(buf, sizeof(buf), "  %+d xyz", n);
		s = S(buf);
		BAD(ft_atoi(s) != n, "\"%s\": got %d", buf, ft_atoi(s));
	}
	report("ft_atoi: every number from -3000 to 3000, plain and with a space, a sign and text around it");
	skip("ft_atoi: a number that does not fit an int is undefined (C11 7.22.1): not compared with the libc");
}

TEST(ft_itoa)
{
	static const int	list[] = {0, 1, -1, 9, 10, -9, -10, 11, 99, 100, -100, 999, 1000, 12345, -12345, 1000000000, -1000000000, 2147483647,
		-2147483647, INT_MIN, INT_MIN + 1, INT_MAX - 1};
	char				expected[64];
	unsigned			seed;
	char				*r;
	size_t				i;
	int					n;

	for (i = 0; i < sizeof(list) / sizeof(*list); i++)
	{
		r = ft_itoa(list[i]);
		snprintf(expected, sizeof(expected), "%d", list[i]);
		BAD(!r || strcmp(r, expected) != 0, "%d: got \"%s\", expected \"%s\"", list[i], r ? r : "(null)", expected);
		free(r);
	}
	report("ft_itoa: 0, 1, -1, the powers of ten and their neighbours, INT_MAX, INT_MIN, and the negatives");
	for (n = -2000; n <= 2000; n++)
	{
		r = ft_itoa(n);
		snprintf(expected, sizeof(expected), "%d", n);
		BAD(!r || strcmp(r, expected) != 0, "%d: got \"%s\"", n, r ? r : "(null)");
		free(r);
	}
	report("ft_itoa: every number from -2000 to 2000");
	seed = 1;
	for (i = 0; i < 3000; i++)
	{
		seed = seed * 1103515245u + 12345u;
		n = (int)seed;
		r = ft_itoa(n);
		snprintf(expected, sizeof(expected), "%d", n);
		BAD(!r || strcmp(r, expected) != 0, "%d: got \"%s\"", n, r ? r : "(null)");
		free(r);
	}
	report("ft_itoa: 3000 numbers over the whole range of int");
	r = ft_itoa(-2147483647 - 1);
	ok(r && strlen(r) == 11, "ft_itoa(INT_MIN): 11 characters, a block of 12 bytes (valgrind checks the size)");
	free(r);
}
EOF
run_suite convert

ui_section "Part 2 - Additional functions: new strings (substr strjoin strtrim split strmapi striteri)"
cat >"$OUT/newstr.c" <<'EOF'
#include "t.h"

static int	same(const char *got, const char *want)
{
	return (got && strcmp(got, want) == 0);
}

TEST(ft_substr)
{
	static const struct	s_case
	{
		const char		*s;
		unsigned int	start;
		size_t			len;
		const char		*want;
	}	cases[] = {
		{"hello world", 6, 5, "world"}, {"hello world", 0, 5, "hello"}, {"hello world", 0, 0, ""}, {"hello world", 3, 1, "l"},
		{"hello world", 0, 100, "hello world"}, {"hello world", 6, 100, "world"}, {"hello world", 10, 100, "d"},
		{"hello world", 11, 5, ""}, {"hello world", 12, 5, ""}, {"hello world", 1000, 5, ""}, {"hello world", UINT_MAX, 5, ""},
		{"hello world", 0, SIZE_MAX, "hello world"}, {"hello world", 5, SIZE_MAX, " world"}, {"hello world", 11, SIZE_MAX, ""},
		{"", 0, 0, ""}, {"", 0, 5, ""}, {"", 1, 5, ""}, {"a", 0, 1, "a"}, {"a", 1, 1, ""}, {"a", 0, 2, "a"}, {"\xe9\xff\x80", 1, 5, "\xff\x80"}};
	size_t				i;
	char				*s;
	char				*r;

	for (i = 0; i < sizeof(cases) / sizeof(*cases); i++)
	{
		s = S(cases[i].s);
		r = ft_substr(s, cases[i].start, cases[i].len);
		BAD(!same(r, cases[i].want), "(\"%s\", %u, %zu): got %s%s%s, expected \"%s\"", cases[i].s, cases[i].start, cases[i].len,
			r ? "\"" : "", r ? r : "NULL", r ? "\"" : "", cases[i].want);
		BAD(r && (r >= s && r <= s + strlen(s)), "(\"%s\", %u, %zu): the result is not a new block", cases[i].s, cases[i].start, cases[i].len);
		BAD(strcmp(s, cases[i].s) != 0, "(\"%s\", %u, %zu): s was modified", cases[i].s, cases[i].start, cases[i].len);
		free(r);
	}
	report("ft_substr: %d cases: len longer than what is left, start at the end, past the end, UINT_MAX, len SIZE_MAX (start + len must not wrap), empty strings: always a string, never NULL", (int)(sizeof(cases) / sizeof(*cases)));
}

TEST(ft_strjoin)
{
	static const char	*cases[][3] = {{"hello", " world", "hello world"}, {"", "x", "x"}, {"x", "", "x"}, {"", "", ""}, {"a", "b", "ab"},
		{"\xe9\xff", "\x80z", "\xe9\xff\x80z"}, {"abc", "abc", "abcabc"}};
	size_t				i;
	char				*a;
	char				*b;
	char				*r;

	for (i = 0; i < sizeof(cases) / sizeof(*cases); i++)
	{
		a = S(cases[i][0]);
		b = S(cases[i][1]);
		r = ft_strjoin(a, b);
		BAD(!same(r, cases[i][2]), "(\"%s\", \"%s\"): got %s, expected \"%s\"", cases[i][0], cases[i][1], r ? r : "NULL", cases[i][2]);
		BAD(r && (r == a || r == b), "(\"%s\", \"%s\"): not a new block", cases[i][0], cases[i][1]);
		BAD(strcmp(a, cases[i][0]) != 0 || strcmp(b, cases[i][1]) != 0, "(\"%s\", \"%s\"): an argument was modified", cases[i][0], cases[i][1]);
		free(r);
	}
	report("ft_strjoin: %d cases, empty strings (one or both) and bytes >= 128 included: a new block, the arguments untouched", (int)(sizeof(cases) / sizeof(*cases)));
	a = M(10001);
	memset(a, 'x', 10000);
	a[10000] = '\0';
	r = ft_strjoin(a, a);
	ok(r && strlen(r) == 20000 && r[19999] == 'x', "ft_strjoin: two strings of 10000 chars");
	free(r);
}

TEST(ft_strtrim)
{
	static const char	*cases[][3] = {{"  hello  ", " ", "hello"}, {"xxhixx", "x", "hi"}, {"abcHELLOcba", "abc", "HELLO"}, {"hello", "", "hello"},
		{"", "abc", ""}, {"", "", ""}, {"aaaa", "a", ""}, {"abc", "cba", ""}, {"  a b  ", " ", "a b"}, {"hello", "xyz", "hello"},
		{"\t\n x \n\t", " \t\n", "x"}, {"xaxbx", "x", "axb"}, {"a", "a", ""}, {"a", "b", "a"}, {"\xe9" "ab\xe9", "\xe9", "ab"},
		{"aabbaa", "aaab", ""}, {"  \t hello", " \t", "hello"}, {"hello  ", " ", "hello"}, {"abcabc", "ab", "cabc"}, {"a b", " ", "a b"}};
	size_t				i;
	char				*s;
	char				*set;
	char				*r;

	for (i = 0; i < sizeof(cases) / sizeof(*cases); i++)
	{
		s = S(cases[i][0]);
		set = S(cases[i][1]);
		r = ft_strtrim(s, set);
		BAD(!same(r, cases[i][2]), "(\"%s\", \"%s\"): got %s%s%s, expected \"%s\"", cases[i][0], cases[i][1], r ? "\"" : "", r ? r : "NULL", r ? "\"" : "", cases[i][2]);
		BAD(r && r == s, "(\"%s\", \"%s\"): not a new block (s1 returned as it is)", cases[i][0], cases[i][1]);
		BAD(strcmp(s, cases[i][0]) != 0, "(\"%s\", \"%s\"): s1 was modified", cases[i][0], cases[i][1]);
		free(r);
	}
	report("ft_strtrim: %d cases: only the two ends are trimmed, an empty set trims nothing, everything in the set gives \"\", bytes >= 128", (int)(sizeof(cases) / sizeof(*cases)));
}

static const struct	s_split
{
	const char	*s;
	char		c;
	const char	*want[10];
}	g_splits[] = {
	{"hello world", ' ', {"hello", "world", NULL}},
	{"  hello   world  ", ' ', {"hello", "world", NULL}},
	{"", ' ', {NULL}},
	{"     ", ' ', {NULL}},
	{"abc", ' ', {"abc", NULL}},
	{"a", ' ', {"a", NULL}},
	{" a", ' ', {"a", NULL}},
	{"a ", ' ', {"a", NULL}},
	{"a,b,,c,", ',', {"a", "b", "c", NULL}},
	{",,,", ',', {NULL}},
	{"hello", 'l', {"he", "o", NULL}},
	{"xxhixx", 'x', {"hi", NULL}},
	{"a b c d e f g", ' ', {"a", "b", "c", "d", "e", "f", "g", NULL}},
	{"split  this for   me  !", ' ', {"split", "this", "for", "me", "!", NULL}},
	{"\xe9" "a\xe9" "b", (char)0xe9, {"a", "b", NULL}},
	{"tab\tsep", '\t', {"tab", "sep", NULL}},
	{"lorem ipsum", 'z', {"lorem ipsum", NULL}},
	{"a\nb", '\n', {"a", "b", NULL}}};

static char	*join(char **r, char *buf, size_t size)
{
	size_t	i;
	size_t	len;

	len = snprintf(buf, size, "[");
	for (i = 0; r && r[i] && len < size - 40; i++)
		len += snprintf(buf + len, size - len, "%s\"%s\"", i ? ", " : "", r[i]);
	if (!r)
		snprintf(buf, size, "NULL");
	else
		snprintf(buf + len, size - len, "%s]", i ? ", NULL" : "NULL");
	return (buf);
}

static int	words_are(char **r, const char *const *want)
{
	size_t	i;

	if (!r)
		return (0);
	for (i = 0; want[i] || r[i]; i++)
	{
		if (!want[i] || !r[i] || strcmp(r[i], want[i]) != 0)
			return (0);
	}
	return (1);
}

static void	free_split(char **r)
{
	size_t	i;

	for (i = 0; r && r[i]; i++)
		free(r[i]);
	free(r);
}

TEST(ft_split)
{
	size_t	i;
	char	**r;
	char	*s;
	char	got[300];
	char	want[300];
	char	*w[12];
	size_t	k;

	for (i = 0; i < sizeof(g_splits) / sizeof(*g_splits); i++)
	{
		s = S(g_splits[i].s);
		r = ft_split(s, g_splits[i].c);
		for (k = 0; g_splits[i].want[k]; k++)
			w[k] = (char *)g_splits[i].want[k];
		w[k] = NULL;
		BAD(!words_are(r, g_splits[i].want), "(\"%s\", '%c'): got %s, expected %s", g_splits[i].s, g_splits[i].c, join(r, got, sizeof(got)), join(w, want, sizeof(want)));
		BAD(strcmp(s, g_splits[i].s) != 0, "(\"%s\", '%c'): s was modified", g_splits[i].s, g_splits[i].c);
		free_split(r);
	}
	report("ft_split: %d cases: consecutive, leading and trailing separators, the empty string, only separators, no separator, bytes >= 128, a NULL at the end", (int)(sizeof(g_splits) / sizeof(*g_splits)));
	r = ft_split(S("a b"), ' ');
	ok(r && r[0] && r[1] && r[2] == NULL && r[0] != r[1] && strcmp(r[0], "a") == 0 && strcmp(r[1], "b") == 0, "ft_split: each word is its own block, the array ends with NULL");
	free_split(r);
	s = M(10001 * 2);
	for (i = 0; i < 10000; i++)
	{
		s[2 * i] = 'w';
		s[2 * i + 1] = ' ';
	}
	s[20000] = '\0';
	r = ft_split(s, ' ');
	for (k = 0; r && r[k]; k++)
		BAD(strcmp(r[k], "w") != 0, "word %zu is \"%s\"", k, r[k]);
	BAD(k != 10000, "%zu words instead of 10000", k);
	report("ft_split: 10000 words");
	free_split(r);
}

static unsigned int	g_seen[64];
static int			g_calls;

static char	f_shift(unsigned int i, char c)
{
	if (g_calls < 64)
		g_seen[g_calls] = i;
	g_calls++;
	return ((char)(c + 1));
}

static char	f_same(unsigned int i, char c)
{
	(void)i;
	return (c);
}

static char	f_upper_odd(unsigned int i, char c)
{
	return (i % 2 && c >= 'a' && c <= 'z' ? (char)(c - 32) : c);
}

TEST(ft_strmapi)
{
	char	*s;
	char	*r;
	int		i;

	g_calls = 0;
	s = S("abcde");
	r = ft_strmapi(s, f_shift);
	ok(same(r, "bcdef"), "ft_strmapi: f is applied to every char: \"abcde\" gives \"bcdef\"");
	for (i = 0; i < 5; i++)
		BAD(g_seen[i] != (unsigned int)i, "call %d got the index %u", i, g_seen[i]);
	BAD(g_calls != 5, "f was called %d times, not 5", g_calls);
	report("ft_strmapi: f is called once per char, with the index 0, 1, 2...");
	ok(strcmp(s, "abcde") == 0 && r != s, "ft_strmapi: a new string, the original is untouched");
	free(r);
	g_calls = 0;
	r = ft_strmapi(S(""), f_shift);
	ok(same(r, "") && g_calls == 0, "ft_strmapi: the empty string gives \"\" (a block, not NULL) and f is never called");
	free(r);
	r = ft_strmapi(S("hello world"), f_upper_odd);
	ok(same(r, "hElLo wOrLd"), "ft_strmapi: the index decides: odd positions in capitals");
	free(r);
	s = S("\xe9\xff\x80z");
	r = ft_strmapi(s, f_same);
	ok(same(r, "\xe9\xff\x80z"), "ft_strmapi: bytes >= 128 pass through");
	free(r);
}

static void	g_iter_shift(unsigned int i, char *c)
{
	if (g_calls < 64)
		g_seen[g_calls] = i;
	g_calls++;
	*c = (char)(*c + 1);
}

static char	*g_addr[64];

static void	g_iter_addr(unsigned int i, char *c)
{
	if (i < 64)
		g_addr[i] = c;
}

TEST(ft_striteri)
{
	char	*s;
	int		i;

	g_calls = 0;
	s = S("abcde");
	ft_striteri(s, g_iter_shift);
	ok(strcmp(s, "bcdef") == 0, "ft_striteri: f changes each char in place: \"abcde\" gives \"bcdef\"");
	for (i = 0; i < 5; i++)
		BAD(g_seen[i] != (unsigned int)i, "call %d got the index %u", i, g_seen[i]);
	BAD(g_calls != 5, "f was called %d times, not 5", g_calls);
	report("ft_striteri: f is called once per char, with the index 0, 1, 2...");
	s = S("xyz");
	ft_striteri(s, g_iter_addr);
	ok(g_addr[0] == s && g_addr[1] == s + 1 && g_addr[2] == s + 2, "ft_striteri: each char is passed by address (its address in s)");
	g_calls = 0;
	s = S("");
	ft_striteri(s, g_iter_shift);
	ok(g_calls == 0 && s[0] == '\0', "ft_striteri: the empty string: f is never called");
}
EOF
run_suite newstr

ui_section "Part 2 - Additional functions: output (putchar_fd putstr_fd putendl_fd putnbr_fd)"
cat >"$OUT/output.c" <<'EOF'
#include "t.h"

# define FILE_NAME "test_out/put.tmp"

/* Runs a write function on a fd and returns what the file holds. The fd is a file opened here,
 * or 1 or 2, which are pointed at the file for the time of the call. */
typedef void	(*t_writer)(int fd, const void *arg);

static size_t	capture(int target, t_writer w, const void *arg, char *buf, size_t max)
{
	int		file;
	int		saved;
	ssize_t	n;

	file = open(FILE_NAME, O_RDWR | O_CREAT | O_TRUNC, 0600);
	saved = -1;
	if (target > 0)
	{
		saved = dup(target);
		dup2(file, target);
		w(target, arg);
		dup2(saved, target);
		close(saved);
	}
	else
		w(file, arg);
	lseek(file, 0, SEEK_SET);
	n = read(file, buf, max);
	close(file);
	return (n < 0 ? 0 : (size_t)n);
}

static void	w_char(int fd, const void *arg)
{
	ft_putchar_fd(*(const char *)arg, fd);
}

static void	w_str(int fd, const void *arg)
{
	ft_putstr_fd((char *)arg, fd);
}

static void	w_endl(int fd, const void *arg)
{
	ft_putendl_fd((char *)arg, fd);
}

static void	w_nbr(int fd, const void *arg)
{
	ft_putnbr_fd(*(const int *)arg, fd);
}

static const int	g_targets[] = {0, 1, 2};

TEST(ft_putchar_fd)
{
	static const char	chars[] = {'a', 'Z', '\n', ' ', 0, (char)0xe9, (char)0xff, (char)0x80, '~'};
	char				buf[16];
	size_t				i;
	size_t				t;

	for (t = 0; t < 3; t++)
	{
		for (i = 0; i < sizeof(chars); i++)
		{
			memset(buf, 0x55, sizeof(buf));
			BAD(capture(g_targets[t], w_char, &chars[i], buf, sizeof(buf)) != 1 || buf[0] != chars[i], "fd %d, char 0x%02x: not exactly that byte",
				g_targets[t] ? g_targets[t] : 3, (unsigned char)chars[i]);
		}
	}
	report("ft_putchar_fd: exactly one byte is written, on a file and on fds 1 and 2: letters, '\\n', NUL, bytes >= 128");
	ft_putchar_fd('x', -1);
	ft_putchar_fd('x', 987);
	ok(1, "ft_putchar_fd: a fd that is not open (-1, 987): no crash");
}

TEST(ft_putstr_fd)
{
	static const char	*list[] = {"", "a", "hello", "hello\nworld\n", "tab\there", "\xe9\xff\x80 end", "no newline at the end"};
	char				buf[200];
	char				*big;
	char				*back;
	size_t				n;
	size_t				i;
	size_t				t;

	for (t = 0; t < 3; t++)
	{
		for (i = 0; i < sizeof(list) / sizeof(*list); i++)
		{
			n = capture(g_targets[t], w_str, list[i], buf, sizeof(buf));
			BAD(n != strlen(list[i]) || memcmp(buf, list[i], n) != 0, "fd %d, \"%s\": %zu byte(s) written, expected %zu", g_targets[t] ? g_targets[t] : 3, list[i], n, strlen(list[i]));
		}
	}
	report("ft_putstr_fd: the string and nothing else (no newline, nothing for \"\"), on a file and on fds 1 and 2");
	big = M(100001);
	back = M(100001);
	memset(big, 'q', 100000);
	big[100000] = '\0';
	n = capture(0, w_str, big, back, 100001);
	ok(n == 100000 && memcmp(big, back, 100000) == 0, "ft_putstr_fd: 100000 chars");
	ft_putstr_fd("x", -1);
	ok(1, "ft_putstr_fd: a fd that is not open: no crash");
}

TEST(ft_putendl_fd)
{
	static const char	*list[] = {"", "a", "hello", "two\nlines", "\xe9\xff\x80"};
	char				buf[200];
	char				want[200];
	size_t				n;
	size_t				i;
	size_t				t;

	for (t = 0; t < 3; t++)
	{
		for (i = 0; i < sizeof(list) / sizeof(*list); i++)
		{
			n = capture(g_targets[t], w_endl, list[i], buf, sizeof(buf));
			snprintf(want, sizeof(want), "%s\n", list[i]);
			BAD(n != strlen(want) || memcmp(buf, want, n) != 0, "fd %d, \"%s\": %zu byte(s) written, expected the string and one '\\n' (%zu)",
				g_targets[t] ? g_targets[t] : 3, list[i], n, strlen(want));
		}
	}
	report("ft_putendl_fd: the string, then one '\\n' (just \"\\n\" for \"\"), on a file and on fds 1 and 2");
	ft_putendl_fd("x", -1);
	ok(1, "ft_putendl_fd: a fd that is not open: no crash");
}

TEST(ft_putnbr_fd)
{
	static const int	list[] = {0, 1, -1, 9, 10, -9, -10, 42, -42, 100, 12345, -12345, 1000000000, -1000000000, 2147483647, -2147483647, INT_MIN, INT_MAX - 1};
	char				buf[64];
	char				want[64];
	unsigned			seed;
	size_t				n;
	size_t				i;
	size_t				t;
	int					v;

	for (t = 0; t < 3; t++)
	{
		for (i = 0; i < sizeof(list) / sizeof(*list); i++)
		{
			n = capture(g_targets[t], w_nbr, &list[i], buf, sizeof(buf));
			snprintf(want, sizeof(want), "%d", list[i]);
			BAD(n != strlen(want) || memcmp(buf, want, n) != 0, "fd %d, %d: wrote \"%.*s\", expected \"%s\"", g_targets[t] ? g_targets[t] : 3, list[i], (int)n, buf, want);
		}
	}
	report("ft_putnbr_fd: the decimal number and nothing else (no newline): 0, negatives, INT_MIN, INT_MAX, on a file and on fds 1 and 2");
	seed = 7;
	for (i = 0; i < 2000; i++)
	{
		seed = seed * 1103515245u + 12345u;
		v = (int)seed;
		n = capture(0, w_nbr, &v, buf, sizeof(buf));
		snprintf(want, sizeof(want), "%d", v);
		BAD(n != strlen(want) || memcmp(buf, want, n) != 0, "%d: wrote \"%.*s\"", v, (int)n, buf);
	}
	report("ft_putnbr_fd: 2000 numbers over the whole range of int");
	ft_putnbr_fd(42, -1);
	ok(1, "ft_putnbr_fd: a fd that is not open: no crash");
}
EOF
run_suite output

ui_section "Part 3 - Linked list (lstnew lstadd_front lstsize lstlast lstadd_back lstdelone lstclear lstiter lstmap)"
cat >"$OUT/list.c" <<'EOF'
#include "t.h"

/* Nodes made here by hand, so that each function is checked with the others out of the way. */
static t_list	*node(void *content)
{
	t_list	*n;

	n = malloc(sizeof(t_list));
	n->content = content;
	n->next = NULL;
	return (n);
}

static t_list	*chain(int count)
{
	t_list	*head;
	t_list	*last;
	int		i;

	head = NULL;
	last = NULL;
	for (i = 0; i < count; i++)
	{
		if (!last)
			head = last = node((void *)(intptr_t)(i + 1));
		else
			last = last->next = node((void *)(intptr_t)(i + 1));
	}
	return (head);
}

static void	drop(t_list *l)
{
	t_list	*next;

	while (l)
	{
		next = l->next;
		free(l);
		l = next;
	}
}

static int	g_dels;
static void	*g_deleted[64];

static void	del_count(void *p)
{
	if (g_dels < 64)
		g_deleted[g_dels] = p;
	g_dels++;
	free(p);
}

static int	was_deleted(void *p)
{
	int	i;
	int	times;

	times = 0;
	for (i = 0; i < g_dels && i < 64; i++)
		times += g_deleted[i] == p;
	return (times);
}

TEST(ft_lstnew)
{
	t_list	*n;
	t_list	*m;
	int		x;

	n = ft_lstnew(&x);
	ok(n != NULL && n->content == &x && n->next == NULL, "ft_lstnew: a node holding the content given, next is NULL");
	m = ft_lstnew(NULL);
	ok(m != NULL && m->content == NULL && m->next == NULL && m != n, "ft_lstnew(NULL): a node with a NULL content, a different block each time");
	free(n);
	free(m);
	n = ft_lstnew(S("text"));
	ok(n && strcmp((char *)n->content, "text") == 0, "ft_lstnew: the content is the pointer itself, not a copy");
	free(n);
}

TEST(ft_lstadd_front)
{
	t_list	*lst;
	t_list	*a;
	t_list	*b;
	t_list	*c;

	a = node((void *)1);
	b = node((void *)2);
	c = node((void *)3);
	lst = NULL;
	ft_lstadd_front(&lst, a);
	ok(lst == a && a->next == NULL, "ft_lstadd_front: on an empty list (a pointer to NULL), the new node becomes the list");
	ft_lstadd_front(&lst, b);
	ok(lst == b && b->next == a && a->next == NULL, "ft_lstadd_front: the new node is the first, and points to the old first");
	ft_lstadd_front(&lst, c);
	ok(lst == c && c->next == b && b->next == a && a->next == NULL, "ft_lstadd_front: three nodes added in front come in reverse order");
	drop(lst);
}

TEST(ft_lstsize)
{
	t_list	*l;

	ok(ft_lstsize(NULL) == 0, "ft_lstsize: 0 for an empty list");
	l = chain(1);
	ok(ft_lstsize(l) == 1, "ft_lstsize: 1 node");
	drop(l);
	l = chain(2);
	ok(ft_lstsize(l) == 2, "ft_lstsize: 2 nodes");
	drop(l);
	l = chain(57);
	ok(ft_lstsize(l) == 57, "ft_lstsize: 57 nodes");
	ok(ft_lstsize(l->next->next) == 55, "ft_lstsize: counts from the node it is given");
	drop(l);
	l = chain(200000);
	ok(ft_lstsize(l) == 200000, "ft_lstsize: 200000 nodes (a loop, not a recursion)");
	drop(l);
}

TEST(ft_lstlast)
{
	t_list	*l;
	t_list	*p;

	ok(ft_lstlast(NULL) == NULL, "ft_lstlast: NULL for an empty list");
	l = chain(1);
	ok(ft_lstlast(l) == l, "ft_lstlast: the only node of a list of 1");
	drop(l);
	l = chain(5);
	for (p = l; p->next; p = p->next)
		;
	ok(ft_lstlast(l) == p && ft_lstlast(l)->next == NULL && (intptr_t)ft_lstlast(l)->content == 5, "ft_lstlast: the last node of a list of 5");
	ok(ft_lstlast(l->next) == p, "ft_lstlast: from the middle of a list, the same last node");
	drop(l);
	l = chain(200000);
	ok(ft_lstlast(l) != NULL && (intptr_t)ft_lstlast(l)->content == 200000, "ft_lstlast: 200000 nodes");
	drop(l);
}

TEST(ft_lstadd_back)
{
	t_list	*lst;
	t_list	*a;
	t_list	*b;
	t_list	*c;

	a = node((void *)1);
	b = node((void *)2);
	c = node((void *)3);
	lst = NULL;
	ft_lstadd_back(&lst, a);
	ok(lst == a && a->next == NULL, "ft_lstadd_back: on an empty list (a pointer to NULL), the new node becomes the list");
	ft_lstadd_back(&lst, b);
	ok(lst == a && a->next == b && b->next == NULL, "ft_lstadd_back: the new node is after the last one, the first does not change");
	ft_lstadd_back(&lst, c);
	ok(lst == a && a->next == b && b->next == c && c->next == NULL, "ft_lstadd_back: three nodes added at the back keep their order, the last one ends the list");
	drop(lst);
}

TEST(ft_lstdelone)
{
	t_list	*l;
	t_list	*second;
	void	*content;

	g_dels = 0;
	l = node(strdup("first"));
	second = node(S("second"));
	l->next = second;
	content = l->content;
	ft_lstdelone(l, del_count);
	ok(g_dels == 1 && was_deleted(content) == 1, "ft_lstdelone: del is called once, with the content of the node");
	ok(strcmp((char *)second->content, "second") == 0 && second->next == NULL, "ft_lstdelone: does not free the next node (it is still readable)");
	free(second);
	/* the node itself is freed: valgrind or leaks tells if it is not (see the memory section) */
	g_dels = 0;
	l = node(NULL);
	ft_lstdelone(l, del_count);
	ok(g_dels == 1, "ft_lstdelone: del is also called for a NULL content, and the node freed");
}

TEST(ft_lstclear)
{
	t_list	*l;
	t_list	*n;
	void	*contents[5];
	int		i;

	g_dels = 0;
	l = NULL;
	for (i = 4; i >= 0; i--)
	{
		contents[i] = strdup("content");
		n = node(contents[i]);
		n->next = l;
		l = n;
	}
	ft_lstclear(&l, del_count);
	ok(l == NULL, "ft_lstclear: the pointer to the list is NULL afterwards");
	for (i = 0; i < 5; i++)
		BAD(was_deleted(contents[i]) != 1, "the content of node %d was deleted %d times", i, was_deleted(contents[i]));
	BAD(g_dels != 5, "del was called %d times, for 5 nodes", g_dels);
	report("ft_lstclear: del is called once for the content of each of the 5 nodes, and every node is freed");
	g_dels = 0;
	l = NULL;
	ft_lstclear(&l, del_count);
	ok(l == NULL && g_dels == 0, "ft_lstclear: an empty list: nothing deleted, no crash");
	l = chain(1);
	l->content = strdup("x");
	ft_lstclear(&l, del_count);
	ok(l == NULL && g_dels == 1, "ft_lstclear: a list of 1 node");
	g_dels = 0;
	l = chain(100000);
	for (n = l; n; n = n->next)
		n->content = NULL;
	ft_lstclear(&l, del_count);
	ok(l == NULL && g_dels == 100000, "ft_lstclear: 100000 nodes (a loop, not a recursion)");
}

static int	g_order[16];
static int	g_n;

static void	f_record(void *p)
{
	if (g_n < 16)
		g_order[g_n] = (int)(intptr_t)p;
	g_n++;
}

static void	f_incr(void *p)
{
	(*(int *)p)++;
}

TEST(ft_lstiter)
{
	t_list	*l;
	int		values[3];
	t_list	*a;
	t_list	*b;
	t_list	*c;

	g_n = 0;
	l = chain(5);
	ft_lstiter(l, f_record);
	ok(g_n == 5 && g_order[0] == 1 && g_order[1] == 2 && g_order[2] == 3 && g_order[3] == 4 && g_order[4] == 5,
		"ft_lstiter: f is called with the content of each node, from the first to the last");
	ok(ft_lstsize(l) == 5 && l->next->next->next->next->next == NULL, "ft_lstiter: the list is not changed");
	drop(l);
	g_n = 0;
	ft_lstiter(NULL, f_record);
	ok(g_n == 0, "ft_lstiter: an empty list: f is never called");
	values[0] = 10;
	values[1] = 20;
	values[2] = 30;
	a = node(&values[0]);
	b = node(&values[1]);
	c = node(&values[2]);
	a->next = b;
	b->next = c;
	ft_lstiter(a, f_incr);
	ok(values[0] == 11 && values[1] == 21 && values[2] == 31, "ft_lstiter: f can change the contents");
	drop(a);
}

static void	*f_double(void *p)
{
	int	*r;

	r = malloc(sizeof(int));
	*r = *(int *)p * 2;
	return (r);
}

static int	g_f_calls;

static void	*f_count_double(void *p)
{
	g_f_calls++;
	return (f_double(p));
}

TEST(ft_lstmap)
{
	t_list	*l;
	t_list	*r;
	t_list	*p;
	t_list	*q;
	int		values[4];
	int		i;

	for (i = 0; i < 4; i++)
		values[i] = i + 1;
	l = NULL;
	for (i = 3; i >= 0; i--)
	{
		p = node(&values[i]);
		p->next = l;
		l = p;
	}
	g_f_calls = 0;
	g_dels = 0;
	r = ft_lstmap(l, f_count_double, del_count);
	ok(r != NULL && ft_lstsize(r) == 4, "ft_lstmap: a list with as many nodes as the original");
	for (p = l, q = r, i = 0; p && q; p = p->next, q = q->next, i++)
		BAD(*(int *)q->content != values[i] * 2 || q == p || q->content == p->content, "node %d: content %d, expected %d (or the node is the original one)", i, *(int *)q->content, values[i] * 2);
	report("ft_lstmap: f is applied to each content, in order, into new nodes");
	ok(g_f_calls == 4 && g_dels == 0, "ft_lstmap: f is called once per node, del is not called when everything works");
	ok(values[0] == 1 && values[3] == 4 && l->content == &values[0] && ft_lstsize(l) == 4, "ft_lstmap: the original list is untouched");
	ft_lstclear(&r, free);
	drop(l);
	g_f_calls = 0;
	ok(ft_lstmap(NULL, f_count_double, del_count) == NULL && g_f_calls == 0, "ft_lstmap: an empty list gives NULL, f is never called");
}
EOF
run_suite list

ui_section "allocations: each malloc failing in turn (subject: \"NULL if the allocation fails\"), and what is freed"
# The program replaces malloc and free (the library is linked statically, so it calls these):
# the n-th malloc returns NULL, and what is allocated and not freed is counted. The same count
# tells whether ft_lstdelone and ft_lstclear free the nodes, on any system.
cat >"$OUT/failing.c" <<'EOF'
#include "t.h"

static void	free_split(char **r)
{
	size_t	i;

	for (i = 0; r && r[i]; i++)
		free(r[i]);
	free(r);
}

static void	free_list(t_list *l)
{
	ft_lstclear(&l, free);
}

static char	f_same(unsigned int i, char c)
{
	(void)i;
	return (c);
}

/* strdup, but through the malloc above: the libc's own may not be counted (it is on Linux, not on macOS). */
static char	*dup_tracked(const char *s)
{
	return (memcpy(safe_alloc(strlen(s) + 1), s, strlen(s) + 1));
}

static void	*f_double(void *p)
{
	int	*r;

	r = safe_alloc(sizeof(int));
	*r = *(int *)p * 2;
	return (r);
}

TEST(ft_strdup)
{
	char	*s;

	s = S("hello");
	INJECT("ft_strdup", char *, ft_strdup(s), R && strcmp(R, "hello") == 0, free);
}

TEST(ft_calloc)
{
	void	*p;

	INJECT("ft_calloc(4, 8)", void *, ft_calloc(4, 8), R != NULL, free);
	g_armed = 1;
	g_fail_at = 1000;
	g_calls = 0;
	p = ft_calloc(SIZE_MAX, 2);
	g_armed = 0;
	ok(p == NULL && g_calls == 0, "ft_calloc: an overflowing nmemb * size is refused before malloc is called");
	g_nlive = 0;
}

TEST(ft_substr)
{
	char	*s;

	s = S("hello world");
	INJECT("ft_substr", char *, ft_substr(s, 3, 5), R && strcmp(R, "lo wo") == 0, free);
	INJECT("ft_substr (start past the end: \"\")", char *, ft_substr(s, 50, 5), R && strcmp(R, "") == 0, free);
}

TEST(ft_strjoin)
{
	char	*a;
	char	*b;

	a = S("hello ");
	b = S("world");
	INJECT("ft_strjoin", char *, ft_strjoin(a, b), R && strcmp(R, "hello world") == 0, free);
}

TEST(ft_strtrim)
{
	char	*s;
	char	*set;

	s = S("  trim me  ");
	set = S(" ");
	INJECT("ft_strtrim", char *, ft_strtrim(s, set), R && strcmp(R, "trim me") == 0, free);
}

TEST(ft_split)
{
	char	*s;

	s = S(" one two  three four ");
	INJECT("ft_split", char **, ft_split(s, ' '),
		R && R[0] && !strcmp(R[0], "one") && !strcmp(R[3], "four") && R[4] == NULL, free_split);
	s = S("");
	INJECT("ft_split (empty string)", char **, ft_split(s, ' '), R && R[0] == NULL, free_split);
}

TEST(ft_itoa)
{
	INJECT("ft_itoa(-123456)", char *, ft_itoa(-123456), R && strcmp(R, "-123456") == 0, free);
	INJECT("ft_itoa(INT_MIN)", char *, ft_itoa(INT_MIN), R && strcmp(R, "-2147483648") == 0, free);
}

TEST(ft_strmapi)
{
	char	*s;

	s = S("map me");
	INJECT("ft_strmapi", char *, ft_strmapi(s, f_same), R && strcmp(R, "map me") == 0, free);
}

TEST(ft_lstnew)
{
	int	x;

	INJECT("ft_lstnew", t_list *, ft_lstnew(&x), R && R->content == &x && R->next == NULL, free);
}

TEST(ft_lstdelone)
{
	t_list	*l;
	t_list	*second;

	g_nlive = 0;
	g_armed = 1;
	g_fail_at = -1;
	l = ft_lstnew(dup_tracked("first"));
	second = ft_lstnew(dup_tracked("second"));
	l->next = second;
	g_armed = 0;
	ok(g_nlive == 4, "ft_lstdelone: (setup) two nodes and their two contents are allocated");
	ft_lstdelone(l, free);
	ok(g_nlive == 2 && strcmp((char *)second->content, "second") == 0, "ft_lstdelone: frees the node and its content with del, and only that node: the next one is still allocated and intact");
	ft_lstdelone(second, free);
	ok(g_nlive == 0, "ft_lstdelone: with the second one deleted too, nothing is left allocated");
}

TEST(ft_lstclear)
{
	t_list	*l;
	int		i;

	g_nlive = 0;
	g_armed = 1;
	g_fail_at = -1;
	l = NULL;
	for (i = 0; i < 5; i++)
		ft_lstadd_front(&l, ft_lstnew(dup_tracked("content")));
	g_armed = 0;
	ok(g_nlive == 10, "ft_lstclear: (setup) five nodes and five contents are allocated");
	ft_lstclear(&l, free);
	ok(g_nlive == 0 && l == NULL, "ft_lstclear: frees every node and every content, and sets the list to NULL");
}

TEST(ft_lstmap)
{
	t_list	*l;
	int		values[3];
	int		i;

	for (i = 0; i < 3; i++)
	{
		values[i] = i + 1;
		g_arena[g_arena_len++] = l = ft_lstnew(&values[i]);
		l->next = i ? g_arena[g_arena_len - 2] : NULL;
	}
	INJECT("ft_lstmap (f allocates the contents, del frees them)", t_list *, ft_lstmap(l, f_double, free),
		R && ft_lstsize(R) == 3 && *(int *)R->content == 6 && *(int *)R->next->next->content == 2, free_list);
}
EOF
run_suite failing -DTRACK_ALLOC

if [ -n "$LEAK_TOOL" ]; then
	ui_section "memory ($LEAK_TOOL): every test of each program again, under the tool"
	for suite in chars memory strings convert newstr output list; do
		leak_check "$suite"
	done
else
	ui_skip "neither valgrind nor leaks is available: leak checks skipped (see the README)"
fi

ui_section "The Norm (libft.pdf II: the code follows the Norm)"
if command -v norminette >/dev/null; then
	norminette include sources >"$OUT/norm.log" 2>&1
	check $? "include/ and sources/ pass norminette"
	grep -E 'Error!|^Error:' "$OUT/norm.log" | sed 's/^/        /' | head -40
else
	ui_skip "norminette is not installed (it is in the Docker image)"
fi
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
	BONUS_MODE=0
	source "$(dirname "$0")/setup.sh"
	makefile_checks
	mandatory_checks
	finish "details in $OUT/"
fi
