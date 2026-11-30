function symlink --description 'symlink SRC DST...'
    if not set -q argv[2]
        echo "usage: symlink SRC DST..." >&2
        return 1
    end

    set -l src $argv[1]
    for dst in $argv[2..]
        _symlink $src $dst
    end
end

function _symlink --argument-names src dst
    if test -L $dst; and test (path resolve $dst) = (path resolve $src)
        echo "No update to $dst"
        return
    end

    if not test -d (path dirname $dst)
        mkdir -pv (path dirname $dst)
    end

    # ln cannot unlink a real directory, and without -h it links inside the directory instead
    if test -d $dst; and not test -L $dst
        rm -ri $dst
    end

    # A declined prompt exits non-zero; skip that link rather than aborting the run
    ln -shvi $src $dst; or echo "Skipping $dst"
end
