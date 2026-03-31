export def load-pkgs []: nothing -> list<string> {
    open $"($env.HOME)/.config/patch-update/repos.txt" | lines
}

export def update-pkgs [] {
    load-pkgs | each { |pkg| update-pkg $pkg }
}

export def update-pkg [pkg]: string -> nothing {
    # Implementation for updating a specific package
    print $"Updating package: ($pkg)"

    let latest_tag = latest-tag $pkg
    
    if ($latest_tag | is-empty) {
        error make {msg: "No valid tags found"}
    }

    print $"Latest tag for ($pkg): ($latest_tag)"

    let pkg_ver = get-pkg-ver $pkg

    if ($pkg_ver | is-empty) {
        error make {msg: "Could not read pkgver from PKGBUILD"}
    }

    print $"Current pkgver for ($pkg): ($pkg_ver)"

    if $latest_tag == $pkg_ver {
        print "No update needed."
        return
    }

    print "New version detected. Rebuilding..."
    update-pkg-ver $pkg $latest_tag
    rebuild-pkg $pkg
    
    let pkg_file = get-pkg-file $pkg
    print $"Built package file: ($pkg_file)"

    print "Updating repository..."
    update-repo $pkg_file
    print "Package update complete."
}

export def latest-tag [pkg: string]: nothing -> string {
    # Implementation for getting the latest tag for a specific package
    let repo_url = $"https://github.com/($pkg).git"
    git ls-remote --tags $repo_url
    | lines
    | parse "{hash}\trefs/tags/{tag}"
    | get tag
    | where ($it | str starts-with "epoch-")
    | str replace "epoch-" ""
    | str replace "^{}" ""
    | sort
    | last
}

export def get-pkg-ver [pkg: string]: nothing -> string {
    # Implementation for getting the package version for a specific package
    let pkgbuild_path = pkg-build-path $pkg
    open $pkgbuild_path
    | lines
    | where ($it | str starts-with "pkgver=")
    | first
    | str replace "pkgver=" ""
    | str trim
}

export def update-pkg-ver [pkg: string, new_ver: string] {
    # Implementation for getting the package version for a specific package
    let pkgbuild_path = pkg-build-path $pkg
    let updated = (open $pkgbuild_path
    | lines
    | each { |line| if ($line | str starts-with "pkgver=") { $"pkgver=($new_ver)" } else { $line } }
    | str join "\n")

    $updated | save --force $pkgbuild_path
}

def rebuild-pkg [pkg: string] {
    let pkgbuild_path = pkg-build-path $pkg
    cd ($pkgbuild_path | path dirname)
    makepkg -Csf
}

def get-pkg-file [pkg: string]: nothing -> string {
    let pkgbuild_path = pkg-build-path $pkg
    ls $"($pkgbuild_path)/*.pkg.tar.zst"
    | sort-by modified
    | last
    | get name
}

def pkg-build-path [pkg: string]: nothing -> string {
    $"($env.HOME)/code/aur/($pkg)/PKGBUILD"
}

def update-repo [pkgfile: string] {
    let repo_dir = $"($env.HOME)/repo/x86_64"
    mkdir repo_dir
    cp $pkgfile $repo_dir
    cd $repo_dir
    repo-add tsuru.db.tar.gz *.pkg.tar.zst
}