# SSH client config. The keys themselves are not in this repository: copy
# ~/.ssh/id_ed25519_github (and .pub) over by hand, see docs/post-install.md.
{ ... }:

{
  home.file.".ssh/config".source = ./files/ssh-config;
}
