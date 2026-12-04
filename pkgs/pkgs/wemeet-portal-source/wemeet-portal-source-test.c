#include <dbus/dbus.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define REQUIRE(condition)                                                     \
  do {                                                                         \
    if (!(condition)) {                                                        \
      fprintf(stderr, "[FAIL] %s:%d: %s\n", __FILE__, __LINE__, #condition);   \
      exit(EXIT_FAILURE);                                                      \
    }                                                                          \
  } while (0)

#define DESTINATION "org.freedesktop.portal.Desktop"
#define PATH "/org/freedesktop/portal/desktop"
#define INTERFACE "org.freedesktop.portal.ScreenCast"
#define MEMBER "SelectSources"

static void append_option(DBusMessageIter *options, const char *key, int type,
                          const char *signature, const void *value) {
  DBusMessageIter entry, variant;
  REQUIRE(dbus_message_iter_open_container(options, DBUS_TYPE_DICT_ENTRY, NULL,
                                           &entry));
  REQUIRE(dbus_message_iter_append_basic(&entry, DBUS_TYPE_STRING, &key));
  REQUIRE(dbus_message_iter_open_container(&entry, DBUS_TYPE_VARIANT, signature,
                                           &variant));
  REQUIRE(dbus_message_iter_append_basic(&variant, type, value));
  REQUIRE(dbus_message_iter_close_container(&entry, &variant));
  REQUIRE(dbus_message_iter_close_container(options, &entry));
}

static void expect_option(DBusMessageIter *options, const char *key, int type,
                          dbus_uint32_t expected) {
  DBusMessageIter entry, variant;
  const char *actual_key;
  dbus_uint32_t actual;
  REQUIRE(dbus_message_iter_get_arg_type(options) == DBUS_TYPE_DICT_ENTRY);
  dbus_message_iter_recurse(options, &entry);
  REQUIRE(dbus_message_iter_get_arg_type(&entry) == DBUS_TYPE_STRING);
  dbus_message_iter_get_basic(&entry, &actual_key);
  REQUIRE(strcmp(actual_key, key) == 0);
  REQUIRE(dbus_message_iter_next(&entry));
  REQUIRE(dbus_message_iter_get_arg_type(&entry) == DBUS_TYPE_VARIANT);
  dbus_message_iter_recurse(&entry, &variant);
  REQUIRE(dbus_message_iter_get_arg_type(&variant) == type);
  dbus_message_iter_get_basic(&variant, &actual);
  REQUIRE(actual == expected);
  REQUIRE(!dbus_message_iter_next(&variant));
  REQUIRE(!dbus_message_iter_next(&entry));
  dbus_message_iter_next(options);
}

static void check_message(const char *destination, const char *path,
                          const char *interface, const char *member,
                          dbus_uint32_t input, dbus_uint32_t expected) {
  const char *session = "/org/freedesktop/portal/desktop/session/test/test";
  const char *actual_session;
  const dbus_uint32_t one = 1;
  const dbus_bool_t multiple = FALSE;
  DBusMessageIter root, options;
  DBusMessage *message =
      dbus_message_new_method_call(destination, path, interface, member);
  REQUIRE(message);
  dbus_message_iter_init_append(message, &root);
  REQUIRE(
      dbus_message_iter_append_basic(&root, DBUS_TYPE_OBJECT_PATH, &session));
  REQUIRE(dbus_message_iter_open_container(&root, DBUS_TYPE_ARRAY, "{sv}",
                                           &options));
  append_option(&options, "cursor_mode", DBUS_TYPE_UINT32, "u", &one);
  append_option(&options, "persist_mode", DBUS_TYPE_UINT32, "u", &one);
  append_option(&options, "multiple", DBUS_TYPE_BOOLEAN, "b", &multiple);
  append_option(&options, "types", DBUS_TYPE_UINT32, "u", &input);
  REQUIRE(dbus_message_iter_close_container(&root, &options));

  REQUIRE(dbus_message_has_signature(message, "oa{sv}"));
  REQUIRE(dbus_message_iter_init(message, &root));
  dbus_message_iter_get_basic(&root, &actual_session);
  REQUIRE(strcmp(actual_session, session) == 0);
  REQUIRE(dbus_message_iter_next(&root));
  dbus_message_iter_recurse(&root, &options);
  expect_option(&options, "cursor_mode", DBUS_TYPE_UINT32, 1);
  expect_option(&options, "persist_mode", DBUS_TYPE_UINT32, 1);
  expect_option(&options, "multiple", DBUS_TYPE_BOOLEAN, FALSE);
  expect_option(&options, "types", DBUS_TYPE_UINT32, expected);
  REQUIRE(dbus_message_iter_get_arg_type(&options) == DBUS_TYPE_INVALID);
  dbus_message_unref(message);
}

int main(int argc, char **argv) {
  REQUIRE(argc == 2);
  REQUIRE(strcmp(argv[1], "1") == 0 || strcmp(argv[1], "3") == 0);
  const dbus_uint32_t expected = (dbus_uint32_t)(argv[1][0] - '0');
  check_message(DESTINATION, PATH, INTERFACE, MEMBER, 1, expected);
  check_message(DESTINATION, PATH, INTERFACE, MEMBER, 2, 2);
  check_message(DESTINATION, PATH, INTERFACE, MEMBER, 3, 3);
  check_message(DESTINATION, PATH, INTERFACE, "OtherMethod", 1, 1);
  check_message(DESTINATION, PATH, "org.example.Other", MEMBER, 1, 1);
  check_message("org.example.Other", PATH, INTERFACE, MEMBER, 1, 1);
  check_message(DESTINATION, "/org/example/Other", INTERFACE, MEMBER, 1, 1);
  printf("[PASS] %s: target and unrelated messages verified\n",
         expected == 1 ? "baseline" : "preload");
  return EXIT_SUCCESS;
}
