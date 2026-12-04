#define _GNU_SOURCE
#include <dbus/dbus.h>
#include <dlfcn.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define DBUS_FUNCTIONS(X)                                                      \
  X(dbus_message_iter_init_append)                                             \
  X(dbus_message_iter_open_container)                                          \
  X(dbus_message_iter_close_container)                                         \
  X(dbus_message_iter_abandon_container)                                       \
  X(dbus_message_iter_append_basic)                                            \
  X(dbus_message_is_method_call)                                               \
  X(dbus_message_has_destination)                                              \
  X(dbus_message_has_path)

#define DECLARE(name) static __typeof__(&name) real_##name;
DBUS_FUNCTIONS(DECLARE)
#undef DECLARE

static pthread_once_t once = PTHREAD_ONCE_INIT;

static void resolve(void) {
  void *handle = dlopen("libdbus-1.so.3", RTLD_NOW | RTLD_LOCAL | RTLD_NOLOAD);
  if (!handle)
    handle = dlopen("libdbus-1.so.3", RTLD_NOW | RTLD_LOCAL);
  if (!handle) {
    fprintf(stderr, "[portal-source] %s\n", dlerror());
    abort();
  }
#define RESOLVE(name)                                                          \
  real_##name = (__typeof__(real_##name))dlsym(handle, #name);                 \
  if (!real_##name) {                                                          \
    fprintf(stderr, "[portal-source] Missing symbol: %s\n", #name);            \
    abort();                                                                   \
  }
  DBUS_FUNCTIONS(RESOLVE)
#undef RESOLVE
}

/* Track only the top-level a{sv} after the session object path.
 * Unsupported or interleaved marshalling patterns are not rewritten. */
static _Thread_local struct {
  DBusMessageIter *root;
  DBusMessageIter *options;
  DBusMessageIter *entry;
  DBusMessageIter *variant;
  dbus_bool_t session_written;
  dbus_bool_t types_key;
} state;

void dbus_message_iter_init_append(DBusMessage *message,
                                   DBusMessageIter *iter) {
  pthread_once(&once, resolve);
  real_dbus_message_iter_init_append(message, iter);
  memset(&state, 0, sizeof(state));
  if (real_dbus_message_is_method_call(
          message, "org.freedesktop.portal.ScreenCast", "SelectSources") &&
      real_dbus_message_has_destination(message,
                                        "org.freedesktop.portal.Desktop") &&
      real_dbus_message_has_path(message, "/org/freedesktop/portal/desktop"))
    state.root = iter;
}

dbus_bool_t dbus_message_iter_open_container(DBusMessageIter *iter, int type,
                                             const char *signature,
                                             DBusMessageIter *sub) {
  pthread_once(&once, resolve);
  dbus_bool_t result =
      real_dbus_message_iter_open_container(iter, type, signature, sub);
  if (!result)
    return result;

  if (iter == state.root) {
    if (state.session_written && type == DBUS_TYPE_ARRAY && signature &&
        strcmp(signature, "{sv}") == 0)
      state.options = sub;
    state.root = NULL;
  } else if (iter == state.options && type == DBUS_TYPE_DICT_ENTRY) {
    state.entry = sub;
    state.types_key = FALSE;
  } else if (iter == state.entry) {
    if (state.types_key && type == DBUS_TYPE_VARIANT && signature &&
        strcmp(signature, "u") == 0)
      state.variant = sub;
    state.types_key = FALSE;
  }
  return result;
}

static void forget(DBusMessageIter *sub) {
  if (sub == state.options) {
    state.options = NULL;
    state.entry = NULL;
    state.variant = NULL;
    state.types_key = FALSE;
  } else if (sub == state.entry) {
    state.entry = NULL;
    state.variant = NULL;
    state.types_key = FALSE;
  } else if (sub == state.variant) {
    state.variant = NULL;
  }
}

dbus_bool_t dbus_message_iter_close_container(DBusMessageIter *iter,
                                              DBusMessageIter *sub) {
  pthread_once(&once, resolve);
  forget(sub);
  return real_dbus_message_iter_close_container(iter, sub);
}

void dbus_message_iter_abandon_container(DBusMessageIter *iter,
                                         DBusMessageIter *sub) {
  pthread_once(&once, resolve);
  forget(sub);
  real_dbus_message_iter_abandon_container(iter, sub);
}

dbus_bool_t dbus_message_iter_append_basic(DBusMessageIter *iter, int type,
                                           const void *value) {
  pthread_once(&once, resolve);

  if (iter == state.variant) {
    state.variant = NULL;
    if (type == DBUS_TYPE_UINT32 && value &&
        *(const dbus_uint32_t *)value == 1) {
      const dbus_uint32_t replacement = 3;
      dbus_bool_t result =
          real_dbus_message_iter_append_basic(iter, type, &replacement);
      if (result)
        fputs("[portal-source] Rewrote types: 1 -> 3\n", stderr);
      return result;
    }
  }

  dbus_bool_t result = real_dbus_message_iter_append_basic(iter, type, value);
  if (iter == state.root) {
    if (result && !state.session_written && type == DBUS_TYPE_OBJECT_PATH)
      state.session_written = TRUE;
    else
      state.root = NULL;
  } else if (iter == state.entry) {
    state.types_key = result && type == DBUS_TYPE_STRING && value &&
                      strcmp(*(const char *const *)value, "types") == 0;
  }
  return result;
}
