// A modifier-only virtual keyboard. No key events or input devices are read.
#define _GNU_SOURCE
#include <poll.h>
#include <sys/inotify.h>
#include <sys/file.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>
#include <wayland-client.h>
#include <xkbcommon/xkbcommon.h>

// virtual-keyboard-unstable-v1, version 1.
static const struct wl_message requests[] = {
    {"keymap", "uhu", NULL}, {"key", "uuu", NULL},
    {"modifiers", "uuuu", NULL}, {"destroy", "", NULL}
};
static const struct wl_interface keyboard = {"zwp_virtual_keyboard_v1", 1, 4, requests, 0, NULL};
static const struct wl_interface *types[] = {&wl_seat_interface, &keyboard};
static const struct wl_message create[] = {{"create_virtual_keyboard", "on", types}};
static const struct wl_interface manager = {"zwp_virtual_keyboard_manager_v1", 1, 1, create, 0, NULL};
static struct wl_proxy *factory;
static struct wl_seat *seat;

static void global(void *data, struct wl_registry *r, uint32_t id, const char *name, uint32_t version) {
    if (!strcmp(name, manager.name)) factory = wl_registry_bind(r, id, &manager, 1);
    if (!seat && !strcmp(name, wl_seat_interface.name)) seat = wl_registry_bind(r, id, &wl_seat_interface, 1);
}
static void removed(void *data, struct wl_registry *r, uint32_t id) {}

int main(void) {
    const char *runtime = getenv("XDG_RUNTIME_DIR");
    if (!runtime || chdir(runtime)) return 1;
    int state = open("macmode-super", O_RDONLY | O_CLOEXEC | O_NOFOLLOW);
    if (state < 0 || flock(state, LOCK_EX | LOCK_NB)) return 1;
    int watch = inotify_init1(IN_CLOEXEC);
    if (watch < 0 || inotify_add_watch(watch, "macmode-super", IN_CLOSE_WRITE | IN_DELETE_SELF) < 0) return 1;
    struct wl_display *d = wl_display_connect(NULL);
    if (!d) return 1;
    struct wl_registry *registry = wl_display_get_registry(d);
    const struct wl_registry_listener listener = {global, removed};
    wl_registry_add_listener(registry, &listener, NULL);
    if (wl_display_roundtrip(d) < 0 || !factory || !seat) return 1;
    struct wl_proxy *kbd = wl_proxy_marshal_constructor(factory, 0, &keyboard, seat, NULL);
    struct xkb_context *ctx = xkb_context_new(0);
    struct xkb_keymap *map = xkb_keymap_new_from_names(ctx, NULL, 0);
    if (!map || !kbd) return 1;
    char *s = xkb_keymap_get_as_string(map, XKB_KEYMAP_FORMAT_TEXT_V1);
    int fd = memfd_create("macmode", MFD_CLOEXEC);
    if (!s || fd < 0 || write(fd,s,strlen(s)+1) != (ssize_t)strlen(s)+1) return 1;
    wl_proxy_marshal(kbd, 0, 1, fd, (uint32_t)strlen(s)+1);
    close(fd);
    free(s);
    unsigned super = 1u << xkb_keymap_mod_get_index(map, XKB_MOD_NAME_LOGO);
    xkb_keymap_unref(map);
    xkb_context_unref(ctx);
    if (wl_display_roundtrip(d) < 0) return 1;

    struct pollfd inputs[] = {{watch, POLLIN, 0}, {wl_display_get_fd(d), POLLIN, 0}};
    for (;;) {
        char action = '-';
        if (pread(state, &action, 1, 0) != 1) break;
        wl_proxy_marshal(kbd, 2, action == '+' ? super : 0u, 0u, 0u, 0u);
        if (wl_display_flush(d) < 0) break;
        // Also release if the compositor reloads or a release event goes missing.
        int n = poll(inputs, 2, action == '+' ? 30000 : 60000);
        if (n <= 0) break;
        if (inputs[0].revents) {
            char events[4096];
            if (read(watch, events, sizeof(events)) <= 0) break;
        }
        if (inputs[1].revents && wl_display_dispatch(d) < 0) break;
    }
    wl_proxy_marshal(kbd, 2, 0u, 0u, 0u, 0u);
    wl_display_roundtrip(d);
    wl_proxy_marshal(kbd, 3);
    wl_display_flush(d);
    wl_display_disconnect(d);
}
