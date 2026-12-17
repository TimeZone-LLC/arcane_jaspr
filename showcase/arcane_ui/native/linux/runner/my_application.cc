#include "my_application.h"

#include <epoxy/egl.h>
#include <flutter_linux/flutter_linux.h>
#ifdef GDK_WINDOWING_WAYLAND
#include <gdk/gdkwayland.h>
#endif
#ifdef GDK_WINDOWING_X11
#include <gdk/gdkx.h>
#endif

#include "flutter/generated_plugin_registrant.h"

struct _MyApplication {
  GtkApplication parent_instance;
  char** dart_entrypoint_arguments;
};

G_DEFINE_TYPE(MyApplication, my_application, GTK_TYPE_APPLICATION)

// Query the EGL display Flutter uses. A remote display or VM can have a real
// GPU even when no local render device is visible to the application.
static bool uses_mesa_software(GdkDisplay* display) {
  if (!epoxy_has_egl_extension(EGL_NO_DISPLAY, "EGL_EXT_device_query") ||
      !epoxy_has_egl_extension(EGL_NO_DISPLAY, "EGL_EXT_platform_base")) {
    return false;
  }
  EGLDisplay egl = EGL_NO_DISPLAY;
#ifdef GDK_WINDOWING_WAYLAND
  if (GDK_IS_WAYLAND_DISPLAY(display)) {
    egl = eglGetPlatformDisplayEXT(EGL_PLATFORM_WAYLAND_EXT,
                                   gdk_wayland_display_get_wl_display(display),
                                   nullptr);
  }
#endif
#ifdef GDK_WINDOWING_X11
  if (GDK_IS_X11_DISPLAY(display)) {
    egl = eglGetPlatformDisplayEXT(EGL_PLATFORM_X11_EXT,
                                   gdk_x11_display_get_xdisplay(display),
                                   nullptr);
  }
#endif
  // Flutter shares this display and terminates it when the engine shuts down.
  EGLAttrib device = 0;
  if (egl == EGL_NO_DISPLAY || !eglInitialize(egl, nullptr, nullptr) ||
      !eglQueryDisplayAttribEXT(egl, EGL_DEVICE_EXT, &device) || !device) {
    return false;
  }
  const char* extensions = eglQueryDeviceStringEXT(
      reinterpret_cast<EGLDeviceEXT>(device), EGL_EXTENSIONS);
  return extensions &&
         epoxy_extension_in_string(extensions, "EGL_MESA_device_software");
}

// The engine honors explicit flutter run/drive switches ahead of its project
// defaults. Impeller and Flutter GPU both require an OpenGL backing store.
static bool requested_gpu() {
  const char* count = g_getenv("FLUTTER_ENGINE_SWITCHES");
  if (!count) return false;
  const int switches = atoi(count);
  for (int i = 1; i <= switches && i <= 50; ++i) {
    g_autofree char* key = g_strdup_printf("FLUTTER_ENGINE_SWITCH_%d", i);
    const char* value = g_getenv(key);
    if (g_strcmp0(value, "enable-impeller=true") == 0 ||
        g_strcmp0(value, "enable-impeller") == 0 ||
        g_strcmp0(value, "enable-flutter-gpu=true") == 0 ||
        g_strcmp0(value, "enable-flutter-gpu") == 0) {
      return true;
    }
  }
  return false;
}

static FlView* create_view(FlDartProject* project) {
  const bool mesa_software = uses_mesa_software(gdk_display_get_default());
  g_autofree char* override = g_strdup(g_getenv("FLUTTER_LINUX_RENDERER"));
  const bool software =
      !requested_gpu() &&
      (override ? g_str_equal(override, "software") : mesa_software);
  // Running OpenGL through llvmpipe is costly. On a confirmed software
  // device, rasterize directly with Skia. Impeller cannot draw to this buffer.
  if (software) fl_dart_project_set_enable_impeller(project, FALSE);
  const char* backend = software ? "software" : "opengl";
  g_setenv("ARCANE_LINUX_RENDERER", backend, TRUE);
  g_setenv("ARCANE_MESA_SOFTWARE", mesa_software ? "1" : "0", TRUE);
  g_setenv("FLUTTER_LINUX_RENDERER", backend, TRUE);
  FlView* view = fl_view_new(project);
  // The renderer is selected during engine construction. Do not change
  // renderer preferences for programs subsequently opened by the app.
  if (override) {
    g_setenv("FLUTTER_LINUX_RENDERER", override, TRUE);
  } else {
    g_unsetenv("FLUTTER_LINUX_RENDERER");
  }
  return view;
}

// Called when first Flutter frame received.
static void first_frame_cb(MyApplication* self, FlView* view) {
  gtk_widget_show(gtk_widget_get_toplevel(GTK_WIDGET(view)));
}

// Implements GApplication::activate.
static void my_application_activate(GApplication* application) {
  MyApplication* self = MY_APPLICATION(application);
  GtkWindow* window =
      GTK_WINDOW(gtk_application_window_new(GTK_APPLICATION(application)));

  // Use a header bar when running in GNOME as this is the common style used
  // by applications and is the setup most users will be using (e.g. Ubuntu
  // desktop).
  // If running on X and not using GNOME then just use a traditional title bar
  // in case the window manager does more exotic layout, e.g. tiling.
  // If running on Wayland assume the header bar will work (may need changing
  // if future cases occur).
  gboolean use_header_bar = TRUE;
#ifdef GDK_WINDOWING_X11
  GdkScreen* screen = gtk_window_get_screen(window);
  if (GDK_IS_X11_SCREEN(screen)) {
    const gchar* wm_name = gdk_x11_screen_get_window_manager_name(screen);
    if (g_strcmp0(wm_name, "GNOME Shell") != 0) {
      use_header_bar = FALSE;
    }
  }
#endif
  if (use_header_bar) {
    GtkHeaderBar* header_bar = GTK_HEADER_BAR(gtk_header_bar_new());
    gtk_widget_show(GTK_WIDGET(header_bar));
    gtk_header_bar_set_title(header_bar, "arcane_native");
    gtk_header_bar_set_show_close_button(header_bar, TRUE);
    gtk_window_set_titlebar(window, GTK_WIDGET(header_bar));
  } else {
    gtk_window_set_title(window, "arcane_native");
  }

  gtk_window_set_default_size(window, 1280, 720);

  g_autoptr(FlDartProject) project = fl_dart_project_new();
  fl_dart_project_set_dart_entrypoint_arguments(
      project, self->dart_entrypoint_arguments);

  FlView* view = create_view(project);
  GdkRGBA background_color;
  // Background defaults to black, override it here if necessary, e.g. #00000000
  // for transparent.
  gdk_rgba_parse(&background_color, "#000000");
  fl_view_set_background_color(view, &background_color);
  gtk_widget_show(GTK_WIDGET(view));
  gtk_container_add(GTK_CONTAINER(window), GTK_WIDGET(view));

  // Show the window when Flutter renders.
  // Requires the view to be realized so we can start rendering.
  g_signal_connect_swapped(view, "first-frame", G_CALLBACK(first_frame_cb),
                           self);
  gtk_widget_realize(GTK_WIDGET(view));

  fl_register_plugins(FL_PLUGIN_REGISTRY(view));

  gtk_widget_grab_focus(GTK_WIDGET(view));
}

// Implements GApplication::local_command_line.
static gboolean my_application_local_command_line(GApplication* application,
                                                  gchar*** arguments,
                                                  int* exit_status) {
  MyApplication* self = MY_APPLICATION(application);
  // Strip out the first argument as it is the binary name.
  self->dart_entrypoint_arguments = g_strdupv(*arguments + 1);

  g_autoptr(GError) error = nullptr;
  if (!g_application_register(application, nullptr, &error)) {
    g_warning("Failed to register: %s", error->message);
    *exit_status = 1;
    return TRUE;
  }

  g_application_activate(application);
  *exit_status = 0;

  return TRUE;
}

// Implements GApplication::startup.
static void my_application_startup(GApplication* application) {
  // MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application startup.

  G_APPLICATION_CLASS(my_application_parent_class)->startup(application);
}

// Implements GApplication::shutdown.
static void my_application_shutdown(GApplication* application) {
  // MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application shutdown.

  G_APPLICATION_CLASS(my_application_parent_class)->shutdown(application);
}

// Implements GObject::dispose.
static void my_application_dispose(GObject* object) {
  MyApplication* self = MY_APPLICATION(object);
  g_clear_pointer(&self->dart_entrypoint_arguments, g_strfreev);
  G_OBJECT_CLASS(my_application_parent_class)->dispose(object);
}

static void my_application_class_init(MyApplicationClass* klass) {
  G_APPLICATION_CLASS(klass)->activate = my_application_activate;
  G_APPLICATION_CLASS(klass)->local_command_line =
      my_application_local_command_line;
  G_APPLICATION_CLASS(klass)->startup = my_application_startup;
  G_APPLICATION_CLASS(klass)->shutdown = my_application_shutdown;
  G_OBJECT_CLASS(klass)->dispose = my_application_dispose;
}

static void my_application_init(MyApplication* self) {}

MyApplication* my_application_new() {
  // Set the program name to the application ID, which helps various systems
  // like GTK and desktop environments map this running application to its
  // corresponding .desktop file. This ensures better integration by allowing
  // the application to be recognized beyond its binary name.
  g_set_prgname(APPLICATION_ID);

  return MY_APPLICATION(g_object_new(my_application_get_type(),
                                     "application-id", APPLICATION_ID, "flags",
                                     G_APPLICATION_NON_UNIQUE, nullptr));
}
