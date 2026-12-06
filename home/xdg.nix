# Default applications and the standard home folders.
{ ... }:

{
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      # Brave is the default browser.
      "text/html" = "brave-browser.desktop";
      "x-scheme-handler/http" = "brave-browser.desktop";
      "x-scheme-handler/https" = "brave-browser.desktop";
      "x-scheme-handler/about" = "brave-browser.desktop";
      "x-scheme-handler/unknown" = "brave-browser.desktop";

      "text/x-patch" = "org.gnome.Meld.desktop";
      "text/plain" = "code.desktop";
    };
    associations.added = {
      "text/x-patch" = "org.gnome.Meld.desktop";
      "text/plain" = "code.desktop";
    };
  };

  # Desktop, Documents, Downloads, Music, Pictures, Projects, Public,
  # Templates and Videos, all directly under the home directory.
  xdg.userDirs = {
    enable = true;
    createDirectories = true;
  };
}
