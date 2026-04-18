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

def load-pkgs []: nothing -> list<string> {
    open $"($env.HOME)/.config/patch-update/repos.txt" | lines
}

export def update-pkgs [] {
    load-pkgs | each { |pkg| update-pkg $pkg }
}

def update-pkg [pkg]: string -> nothing {
    print $"Updating package: ($pkg)"

    let pkg_dir = $"($env.HOME)/code/aur/($pkg)"
    cd $pkg_dir

    # Fetch latest changes
    git fetch origin

    # Check if origin/main has new commits
    let ahead = (git rev-list --count main..origin/main | str trim | into int)
    if $ahead == 0 {
        print "No new changes in arch repo."
        return
    }

    print $"New changes detected: ($ahead) commits ahead."

    # Pull changes
    git pull origin main

    # Checkout patch branch, create if not exists
    if (git branch --list patch | is-empty) {
        git checkout -b patch
    } else {
        git checkout patch
    }

    # Rebase patch onto main
    git rebase main
    print "Rebased patch branch onto main."

    # Now rebuild from patch branch
    rebuild-pkg $pkg
    
    let pkg_file = get-pkg-file $pkg
    print $"Built package file: ($pkg_file)"

    print "Updating repository..."
    update-repo $pkg_file
    print "Package update complete."
}

def rebuild-pkg [pkg: string] {
    let pkgbuild_path = pkg-build-path $pkg
    cd ($pkgbuild_path | path dirname)
    makepkg -Csf
}

def get-pkg-file [pkg: string]: nothing -> string {
    let pkgbuild_path = pkg-build-path $pkg | path dirname
    ls $pkgbuild_path
    | where name ends-with ".pkg.tar.zst"
    | where not ($it.name | str contains "debug")
    | sort-by modified
    | last
    | get name
}

def pkg-build-path [pkg: string]: nothing -> string {
    $"($env.HOME)/code/aur/($pkg)/PKGBUILD"
}

def update-repo [pkgfile: string] {
    let repo_dir = $"($env.HOME)/repo/x86_64"
    mkdir $repo_dir
    cp $pkgfile $repo_dir
    cd $repo_dir
    repo-add tsuru.db.tar.gz *.pkg.tar.zst
}