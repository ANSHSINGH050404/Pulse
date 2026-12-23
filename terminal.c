// Linux terminal setup and timing. Sampling, animation, and rendering live in Blood.
#define _POSIX_C_SOURCE 200809L
#include <errno.h>
#include <poll.h>
#include <signal.h>
#include <stdint.h>
#include <stdlib.h>
#include <sys/ioctl.h>
#include <termios.h>
#include <time.h>
#include <unistd.h>

static struct termios saved;
static int active;
static volatile sig_atomic_t interrupted;
static unsigned int escape_state;

static void stop(int sig) {
    (void)sig;
    interrupted = 1;
}

int32_t pulse_tty_write(const uint8_t *data, size_t size) {
    while (size > 0) {
        ssize_t written = write(STDOUT_FILENO, data, size);
        if (written < 0 && errno == EINTR && !interrupted) continue;
        if (written <= 0) return -1;
        data += written;
        size -= (size_t)written;
    }
    return 0;
}

void pulse_tty_close(void) {
    if (!active) return;
    active = 0;
    tcsetattr(STDIN_FILENO, TCSANOW, &saved);
    static const uint8_t restore[] = "\033[?2026l\033[0m\033[?25h\033[?1049l";
    pulse_tty_write(restore, sizeof restore - 1);
}

int32_t pulse_tty_open(void) {
    if (!isatty(STDOUT_FILENO) || tcgetattr(STDIN_FILENO, &saved) != 0) return -1;
    struct sigaction action = {0};
    action.sa_handler = stop;
    sigemptyset(&action.sa_mask);
    if (sigaction(SIGINT, &action, NULL) || sigaction(SIGTERM, &action, NULL) ||
        sigaction(SIGHUP, &action, NULL) || sigaction(SIGQUIT, &action, NULL)) return -1;
    struct termios mode = saved;
    mode.c_lflag &= ~(ICANON | ECHO);
    mode.c_iflag &= ~(IXON | ICRNL);
    mode.c_cc[VMIN] = 0;
    mode.c_cc[VTIME] = 0;
    mode.c_cc[VSUSP] = _POSIX_VDISABLE;
    if (atexit(pulse_tty_close) != 0 || tcsetattr(STDIN_FILENO, TCSANOW, &mode) != 0) return -1;
    active = 1;
    static const uint8_t enter[] = "\033[?1049h\033[?25l\033[2J";
    if (pulse_tty_write(enter, sizeof enter - 1) == 0) return 0;
    pulse_tty_close();
    return -1;
}

uint32_t pulse_tty_size(void) {
    struct winsize size = {0};
    if (ioctl(STDOUT_FILENO, TIOCGWINSZ, &size) != 0) return 0;
    return ((uint32_t)size.ws_col << 16) | size.ws_row;
}

// Positive values are keys, 0 is a timeout, and -1 requests shutdown.
int32_t pulse_tty_key(int32_t timeout_ms) {
    if (interrupted) return -1;
    struct pollfd input = {.fd = STDIN_FILENO, .events = POLLIN};
    int ready = poll(&input, 1, timeout_ms);
    if (interrupted || (ready < 0 && errno != EINTR)) return -1;
    if (ready <= 0) return 0;
    if (!(input.revents & POLLIN)) return -1;
    unsigned char byte;
    if (read(STDIN_FILENO, &byte, 1) != 1) return -1;
    if (byte == 27) {
        escape_state = 1;
        return 0;
    }
    if (escape_state == 1 && (byte == '[' || byte == 'O')) {
        escape_state = 2;
        return 0;
    }
    if (escape_state == 2 && byte >= 0x20 && byte <= 0x3f) return 0;
    unsigned int state = escape_state;
    escape_state = 0;
    if (state == 2) {
        if (byte == 'A') return 'k';
        if (byte == 'B') return 'j';
        return 0;
    }
    return byte;
}

uint64_t pulse_now_ms(void) {
    struct timespec clock;
    clock_gettime(CLOCK_MONOTONIC, &clock);
    return (uint64_t)clock.tv_sec * 1000 + (uint64_t)clock.tv_nsec / 1000000;
}

uint64_t pulse_page_kib(void) {
    long size = sysconf(_SC_PAGESIZE);
    return size > 0 ? (uint64_t)size / 1024 : 4;
}
