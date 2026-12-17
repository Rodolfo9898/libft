#!/bin/bash
# Shared helpers, sourced by tests/mandatory.sh (BONUS_MODE=0) and tests/bonus.sh
# (BONUS_MODE=1), as make and make bonus build the project with -D BONUS_MODE:
# BONUS_MODE chooses the program the checks run. Run from the root of the
# repository. This first part is the same in every project; the helpers of the
# project follow it.

. "$(dirname "${BASH_SOURCE[0]}")/ui.sh"
. "$(dirname "${BASH_SOURCE[0]}")/makefile.sh"
# Bytes, not characters: the same results whatever the locale.
export LC_ALL=C

BONUS_MODE=${BONUS_MODE:-0}
PART=mandatory
[ "$BONUS_MODE" -eq 1 ] && PART=bonus
FAILS=0
DETAIL=
DETAIL_VAR=

check() { # $1 = condition result (0 = ok), $2 = description; a failure shows DETAIL, or else the variable DETAIL_VAR names
	if [ "$1" -eq 0 ]; then
		ui_pass "$2"
	else
		ui_fail "$2"
		local detail=${DETAIL:-${DETAIL_VAR:+${!DETAIL_VAR}}}
		[ -z "$detail" ] || printf '%s\n' "$detail" | head -12 | sed 's/^/        | /'
		FAILS=$((FAILS + 1))
	fi
	DETAIL=
}

skip() { # $1 = the check, $2 = why it cannot run
	ui_skip "$1${2:+: $2}"
}

finish() { # $1 = a note for the summary (optional): the summary, then the exit status
	ui_summary "$PART" "$FAILS" "${1:-}"
	exit "$((FAILS > 255 ? 255 : FAILS))"
}

# bonus.sh runs the mandatory checks again on the bonus build (the same code,
# compiled with -D BONUS_MODE=1, must still pass them), unless the project sets
# RERUN_MANDATORY to why not (its bonus is another program).
rerun_mandatory() {
	if [ -n "${RERUN_MANDATORY:-}" ]; then
		skip "the mandatory checks on the bonus build" "$RERUN_MANDATORY"
		return
	fi
	mandatory_checks
}

# ---- the helpers of the project ----
# Shared helpers, sourced by tests/mandatory.sh. Run from anywhere: it moves to the root of
# the repository. Everything it writes (the test programs, their output) goes in test_out/.

# These scripts run on Linux and on macOS, with its bash 3.2 and BSD commands.

cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1

OUT=test_out
LIB=libft.a
rm -rf "$OUT"
mkdir -p "$OUT"

strip_colors() { sed $'s/\033\\[[0-9;]*m//g'; } # the Makefile colours what it prints

count_lines() { wc -l | tr -d ' '; } # No wc -l alone: BSD pads the number with spaces.

# The names the symbols have in nm's output: macOS puts a '_' in front of every C name.
symbol_name() { if [ "$(uname -s)" == "Darwin" ]; then sed 's/^_//'; else cat; fi; }

# ---------------------------------------------------------------------------
# The test programs. Each one is a C file written by the script into test_out/, with the
# header below (t.h), compiled against include/libft.h and libft.a. A program holds
# several TEST(name) { ... } functions: it is run once per test (./prog name), so that
# a crash or a timeout only fails that function. A test prints one line per check:
#   ok <description> | no <description> | skip <reason>
# and the script turns each line into PASS, FAIL or SKIP. report() sums up a loop in
# one line, with the first failing case; BAD(cond, ...) records a failing case.
# ---------------------------------------------------------------------------
cat >"$OUT/t.h" <<'HEADER_EOF'
#ifndef T_H
# define T_H

# include <stdio.h>
# include <stdlib.h>
# include <string.h>
# include <strings.h>
# include <stdint.h>
# include <limits.h>
# include <unistd.h>
# include <errno.h>
# include <ctype.h>
# include <fcntl.h>
# include <signal.h>
# include <stdarg.h>
# include "libft.h"

static int	g_fd = -1;
static char	g_why[300];
static int	g_bad;

static void	say(const char *kind, const char *fmt, va_list ap)
{
	char	line[700];
	int		len;

	len = snprintf(line, sizeof(line), "%s ", kind);
	len += vsnprintf(line + len, sizeof(line) - len, fmt, ap);
	if (len > (int)sizeof(line) - 2)
		len = sizeof(line) - 2;
	line[len++] = '\n';
	write(g_fd, line, len);
}

static void	ok(int cond, const char *fmt, ...)
{
	va_list	ap;

	va_start(ap, fmt);
	say(cond ? "ok" : "no", fmt, ap);
	va_end(ap);
}

static void	skip(const char *fmt, ...)
{
	va_list	ap;

	va_start(ap, fmt);
	say("skip", fmt, ap);
	va_end(ap);
}

# define BAD(cond, ...) do { if (cond) { if (!g_bad) snprintf(g_why, sizeof(g_why), __VA_ARGS__); g_bad++; } } while (0)

static void	report(const char *fmt, ...)
{
	char	desc[300];
	va_list	ap;

	va_start(ap, fmt);
	vsnprintf(desc, sizeof(desc), fmt, ap);
	va_end(ap);
	if (g_bad)
		ok(0, "%s -- %d failing case(s), first: %s", desc, g_bad, g_why);
	else
		ok(1, "%s", desc);
	g_bad = 0;
}

# define SGN(x) (((x) > 0) - ((x) < 0))

/* Buffers of exactly the size asked, so that valgrind sees a read or a write one byte too far.
 * They are all freed when the test ends. */
static void	*g_arena[1 << 17];
static int	g_arena_len;

static void	*M(size_t n)
{
	void	*p;

	p = malloc(n ? n : 1);
	if (p && g_arena_len < (1 << 17))
		g_arena[g_arena_len++] = p;
	return (p);
}

static char	*S(const char *s)
{
	return (memcpy(M(strlen(s) + 1), s, strlen(s) + 1));
}

static unsigned char	*B(const void *s, size_t n)
{
	return (memcpy(M(n), s, n));
}

/* Deterministic bytes, bytes >= 128 included. */
static void	fill(void *p, size_t n, unsigned seed)
{
	size_t	i;

	for (i = 0; i < n; i++)
	{
		seed = seed * 1103515245u + 12345u;
		((unsigned char *)p)[i] = (unsigned char)(seed >> 16);
	}
}

static void	sweep(void)
{
	while (g_arena_len > 0)
		free(g_arena[--g_arena_len]);
}

typedef void	(*t_test)(void);

static struct	s_entry
{
	const char	*name;
	t_test		fn;
}	g_tests[200];
static int		g_ntests;

# define TEST(n) static void test_##n(void); \
	__attribute__((constructor)) static void reg_##n(void) \
	{ g_tests[g_ntests].name = #n; g_tests[g_ntests++].fn = test_##n; } \
	static void test_##n(void)

# ifdef TRACK_ALLOC
/* malloc and free of the program replace the system ones for the library (it is linked
 * statically): while armed, the malloc number g_fail_at returns NULL, and the blocks that
 * were allocated and not freed are listed in g_live. */
#  ifdef __APPLE__
#   include <malloc/malloc.h>
#   define REAL_MALLOC(n) malloc_zone_malloc(malloc_default_zone(), (n))
#   define REAL_FREE(p) malloc_zone_free(malloc_zone_from_ptr(p), (p))
#  else
extern void	*__libc_malloc(size_t n);
extern void	__libc_free(void *p);
#   define REAL_MALLOC(n) __libc_malloc(n)
#   define REAL_FREE(p) __libc_free(p)
#  endif

static int	g_armed;
static int	g_fail_at;
static int	g_calls;
static int	g_nofail;
static void	*g_live[4096];
static int	g_nlive;

void	*malloc(size_t n)
{
	void	*p;

	if (g_armed && !g_nofail && g_calls++ == g_fail_at)
		return (NULL);
	p = REAL_MALLOC(n);
	if (p && g_armed && g_nlive < 4096)
		g_live[g_nlive++] = p;
	return (p);
}

void	free(void *p)
{
	int	i;

	if (!p)
		return ;
	for (i = 0; i < g_nlive; i++)
	{
		if (g_live[i] == p)
		{
			g_live[i] = g_live[--g_nlive];
			break ;
		}
	}
	REAL_FREE(p);
}

/* An allocation of the test itself (a content of a list): it never fails. */
static void	*safe_alloc(size_t n)
{
	void	*p;

	g_nofail++;
	p = malloc(n);
	g_nofail--;
	return (p);
}

/* Calls CALL (a call of the library) with malloc number 0 failing, then number 1, and so on
 * until the call succeeds. Every failing call must return NULL and leave nothing allocated;
 * the last one must succeed (VALID is true of its result R), and RELEASE(R) must free it all. */
#  define INJECT(desc, type, CALL, VALID, RELEASE) do { \
	int k_, done_ = -1; \
	for (k_ = 0; k_ < 200 && done_ < 0; k_++) \
	{ \
		type R; \
		g_nlive = 0; g_armed = 1; g_fail_at = k_; g_calls = 0; \
		R = (CALL); \
		g_armed = 0; \
		if (g_calls <= k_) \
		{ \
			BAD(!(VALID), "all the allocations succeed, and the result is wrong"); \
			RELEASE(R); \
			BAD(g_nlive != 0, "%d block(s) are still allocated once the result is released", g_nlive); \
			done_ = k_; \
		} \
		else \
		{ \
			BAD(R != NULL, "malloc number %d fails, and the result is not NULL", k_ + 1); \
			BAD(g_nlive != 0, "malloc number %d fails, and %d block(s) are never freed", k_ + 1, g_nlive); \
		} \
	} \
	BAD(done_ < 0, "the call never succeeds"); \
	report("%s: each of its %d malloc(s) failing in turn gives NULL and leaks nothing", desc, done_); \
} while (0)
# endif

int	main(int argc, char **argv)
{
	int	i;

	g_fd = dup(1);
	if (argc < 2)
		return (2);
	for (i = 0; i < g_ntests; i++)
	{
		if (strcmp(argv[1], "all") == 0)
		{
			alarm(120);
			g_tests[i].fn();
			sweep();
		}
		else if (strcmp(argv[1], g_tests[i].name) == 0)
		{
			alarm(120);
			g_tests[i].fn();
			sweep();
			return (0);
		}
	}
	return (strcmp(argv[1], "all") == 0 ? 0 : 2);
}

#endif
HEADER_EOF

# build_c name [flags]: test_out/name.c -> test_out/name, against include/libft.h and libft.a.
# Warnings are off unless the flags say otherwise: they depend on the compiler, not on libft.
build_c() {
	local name=$1
	shift
	[ $# -gt 0 ] || set -- -w
	cc -g -O0 -fno-builtin "$@" -I include -I "$OUT" -o "$OUT/$name" "$OUT/$name.c" "$LIB" >"$OUT/$name.build.log" 2>&1
}

# test_names name: the tests of test_out/name.c, in the order of the file.
test_names() { sed -n 's/^TEST(\([A-Za-z0-9_]*\)).*/\1/p' "$OUT/$1.c"; }

# The lines a test printed, as checks. A crash (a signal gives a status of 128 or more),
# a timeout (SIGALRM) or a test that printed nothing is a failure of its own.
show_results() { # $1 = suite, $2 = test
	local suite=$1 name=$2 status line shown=0
	# The braces: bash itself reports a child killed by a signal on its stderr.
	{ "$OUT/$suite" "$name" >"$OUT/$suite.$name.out" 2>"$OUT/$suite.$name.err" </dev/null; } 2>/dev/null
	status=$?
	while IFS= read -r line; do
		case "$line" in
		"ok "*) ui_pass "${line#ok }"; shown=$((shown + 1)) ;;
		"no "*) ui_fail "${line#no }"; FAILS=$((FAILS + 1)); shown=$((shown + 1)) ;;
		"skip "*) ui_skip "${line#skip }"; shown=$((shown + 1)) ;;
		esac
	done <"$OUT/$suite.$name.out"
	if [ "$status" -eq 142 ] || [ "$status" -eq 14 ]; then
		ui_fail "$name: timed out (more than 120 seconds: an endless loop?)"
		FAILS=$((FAILS + 1))
	elif [ "$status" -ge 128 ]; then
		ui_fail "$name: crashed (signal $((status - 128))) -- the checks above it ran before the crash"
		FAILS=$((FAILS + 1))
	elif [ "$shown" -eq 0 ]; then
		ui_fail "$name: the test printed nothing (status $status)"
		FAILS=$((FAILS + 1))
	fi
}

# run_suite name [flags]: compiles test_out/name.c and shows the results of each of its tests.
run_suite() {
	local suite=$1 test
	shift
	if ! build_c "$suite" "$@"; then
		ui_fail "$suite: the test program does not compile (test_out/$suite.build.log)"
		FAILS=$((FAILS + 1))
		sed 's/^/        /' "$OUT/$suite.build.log" | head -8
		return
	fi
	for test in $(test_names "$suite"); do
		show_results "$suite" "$test"
	done
}

# The leak tool: valgrind where it works (Linux, the Docker image), else the leaks tool
# of macOS. Valgrind can be installed on a Mac and still not run there: hence the probe.
LEAK_TOOL=
if command -v valgrind >/dev/null && { valgrind -q /bin/echo; } >/dev/null 2>&1; then
	LEAK_TOOL=valgrind
elif command -v leaks >/dev/null; then
	LEAK_TOOL=leaks
fi

# leak_check suite: every test of the suite in one run (./prog all), under the leak tool.
leak_check() {
	local suite=$1 name=all log status label
	log="$OUT/$suite.leaks"
	if [ "$LEAK_TOOL" == "valgrind" ]; then
		label="no memory error and no leak (valgrind)"
		valgrind --leak-check=full --show-leak-kinds=all --errors-for-leak-kinds=all \
			--error-exitcode=42 --log-file="$log" "$OUT/$suite" "$name" >/dev/null 2>&1 </dev/null
		[ $? -ne 42 ] && grep -q "ERROR SUMMARY: 0 errors" "$log" \
			&& grep -qE "in use at exit: 0 bytes|no leaks are possible" "$log"
	else
		label="no leak (leaks)"
		leaks --atExit -- "$OUT/$suite" "$name" >"$log" 2>&1 </dev/null
		grep -q "0 leaks for 0 total leaked bytes" "$log"
	fi
	status=$?
	check "$status" "$(test_names "$suite" | tr '\n' ' ')-- $label"
}

# The bonus is not this program compiled with -D BONUS_MODE=1.
RERUN_MANDATORY="this project has no bonus"
