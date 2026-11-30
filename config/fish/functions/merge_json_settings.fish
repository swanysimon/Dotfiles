# Deep merge dotfiles on top of a live settings file, dotfiles winning, so machine-local keys survive.
#   keys: dot paths of arrays to union, sort and dedupe instead of replace, e.g. permissions.allow
function merge_json_settings --description 'merge_json_settings SRC DST [ARRAY_KEY...]'
    if not set -q argv[2]
        echo "usage: merge_json_settings SRC DST [ARRAY_KEY...]" >&2
        return 1
    end
    set -l src $argv[1]
    set -l dst $argv[2]

    # keys split on ".", so a key containing a dot is unreachable; take JSON path arrays if one ever needs it
    set -l program '
        . as $docs |
        reduce .[] as $doc ({}; . * $doc) |
        reduce ($ARGS.positional[] | split(".")) as $path (.;
            if any($docs[]; getpath($path) != null) then
                setpath($path; [$docs[] | getpath($path) // [] |
                    if type == "array" then .[] else error("\($path | join(".")) is not an array") end
                ] | unique)
            end
        )
    '

    # Live file first so dotfiles win; a symlink is read through, then replaced with a standalone file
    set -l inputs $src
    test -f $dst; and set inputs $dst $src

    set -l merged "$(jq -s $program $inputs --args $argv[3..])"; or return
    mkdir -p (path dirname $dst); or return

    if test -L $dst
        rm $dst
        printf '%s\n' $merged >$dst
        echo "Converted $dst symlink to standalone file"
    else if not test -e $dst
        printf '%s\n' $merged >$dst
        echo "Created $dst from dotfiles defaults"
    else if test "$merged" = "$(jq . $dst)"
        echo "No update to $dst"
    else
        printf '%s\n' $merged >$dst
        echo "Merged $dst"
    end
end
