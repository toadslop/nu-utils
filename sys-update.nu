export def system-update () {
  print "Updating device firmware...\n"
  try { fwupdmgr refresh } catch { }
  sudo fwupdmgr update

  print "Updating patched pacman packages...\n"
  update-pkgs

  print "Updating system with pacman...\n"
  sudo pacman -Syu

  print "Updating all yay packages...\n"
  yay -Sua

  print "Updating all rust binaries...\n"
  cargo install-update --all --locked

  print "Updating all mise managed packages...\n"
  mise upgrade --bump

  print "Updating rust..."
  rustup upgrade

  print "Updating node packages..."
  npm update --global

  print "Done!"
}