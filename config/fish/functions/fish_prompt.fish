function fish_prompt
    set -f last_command_status $status

    # First line: current directory and vcs branch information
    echo -s (set_color yellow) (pwd) (set_color normal) (jj_fish_prompt) (aws_sso_fish_prompt) (git_fish_prompt)

    # Second line: result of previous command and prompt
    if [ $last_command_status -eq 0 ]
        echo -ns (set_color green) "✓"
    else
        echo -ns (set_color red) $last_command_status " ✗"
    end
    echo -ns (set_color normal) " "
end


function jj_fish_prompt
    # Renders: <bookmark>[+N] [⇡a⇣b|⊘] <@ change id><state>
    #   bookmark  nearest local bookmark in ::@ ("??" if conflicted)
    #   +N        commits stacked on that bookmark up to @ (a blank, undescribed @ doesn't count)
    #   ⇡a⇣b      bookmark vs each tracked remote: a to push, b to pull; ⊘ = no tracked remote
    #   state     ◦ dirty, ⚠ conflict, ⑂ divergent
    # First call snapshots the working copy and fails outside a jj repo; the rest skip the snapshot
    set -f at (jj log -r @ --no-graph --color=never -T '
        change_id.shortest() ++ if(conflict, "⚠", if(!empty, "◦")) ++ if(divergent, "⑂")
    ' 2>/dev/null); or return

    # Newest first; the last line is the bookmarked commit
    set -f chain (jj log --ignore-working-copy --no-graph --color=never \
        -r 'latest(::@ & bookmarks())::@ ~ (@ & empty() & description(exact:"") & ~bookmarks())' \
        -T 'local_bookmarks.map(|b| b.name()).join(" ") ++ "\n"' 2>/dev/null)

    echo -ns " "
    if set -q chain[1]
        set -f names (string split " " -- $chain[-1])
        set -f sync (jj bookmark list --ignore-working-copy --all-remotes --color=never \
            -T 'if(!remote, if(conflict, name ++ " ?? \n"),
                if(remote != "git" && tracked, name ++ " " ++ remote ++ " "
                    ++ tracking_behind_count.lower() ++ " " ++ tracking_ahead_count.lower() ++ "\n"))' \
            "exact:"$names 2>/dev/null)
        for name in $names
            echo -ns (set_color magenta) $name
            set -l remotes (string match -- "$name *" $sync | string replace -- "$name " "")
            if not string match -q -- "\?\?*" $remotes
                test -z "$remotes"; and echo -ns (set_color yellow) "⊘"
            end
            for r in $remotes
                set -l f (string split " " -- $r)
                if test "$f[1]" = "??"
                    echo -ns (set_color red) "??"
                    continue
                end
                test "$f[2]" -gt 0; and echo -ns (set_color cyan) "⇡$f[2]"
                test "$f[3]" -gt 0; and echo -ns (set_color red) "⇣$f[3]"
                test "$f[2]$f[3]" != 00; and test "$f[1]" != origin; and echo -ns (set_color brblack) "@$f[1]"
            end
            echo -ns " "
        end
        set -l stacked (math (count $chain) - 1)
        test $stacked -gt 0; and echo -ns (set_color magenta) "+$stacked "
    end
    echo -ns (set_color brblack) $at (set_color normal)
end


function git_fish_prompt
    # When not in a git repository, don't change anything
    if not git rev-parse &>/dev/null
        return
    end

    # jj colocated repos leave git in detached HEAD; let jj_fish_prompt handle those
    if jj root &>/dev/null
        return
    end

    # The inital git commit state breaks many of the other git commands run; handle this early
    if not git rev-parse --verify HEAD &>/dev/null
        echo -ns " " (set_color blue) "<initial git commit>" (set_color normal)
        return
    end

    git update-index -q --really-refresh &>/dev/null

    echo -ns " " (set_color magenta)

    # Show repository dirty state
    if not git diff-index --quiet HEAD; or string length -q -- (git ls-files -om --exclude-standard)
        echo -ns "◦"
    end

    # Get display name for current branch
    set -f git_current_branch (
        if git rebase --show-current-patch &>/dev/null
            echo "rebasing"
        else
            set -l current_branch (git branch --show-current 2>/dev/null)
            if [ -z $current_branch ]
                echo detached
            else
                echo $current_branch
            end
        end
    )

    # Attempt to identify upstream branch
    set -f git_upstream_branch (
        if [ $git_current_branch = "rebasing" ]
            git branch --list | grep "^*" | sed -e 's:.*(no branch, rebasing \(.*\)):\1:'
        else if [ $git_current_branch = "detached" ]
            git branch --list | grep "^*" | sed -e 's:.*(HEAD detached from refs/heads/\(.*\)):\1:'
        else
            git rev-parse --abbrev-ref "@{upstream}" 2>/dev/null
        end
    )

    # Find deviation from upstream branch
    set -f git_commit_count (
        git rev-list --count --left-right --cherry-mark HEAD...$git_upstream_branch 2>/dev/null
    )

    # Special case: no tracking branch breaks next git commands; handle early
    if [ -z $git_commit_count ]
        echo -s $git_current_branch "|<unknown upstream>" (set_color normal)
        return
    end

    set -f git_display_branch (
        echo -n $git_current_branch
        set -l git_commits_ahead (echo $git_commit_count | cut -f 1)
        [ $git_commits_ahead -gt 0 ]; and echo "↑"$git_commits_ahead
    )
    if [ $git_current_branch != "rebasing" ]; and [ $git_current_branch != "detached" ]
        set -l git_remote_name (git config branch.$git_current_branch.remote)
        if [ $git_upstream_branch = $git_remote_name"/"$git_current_branch ]
            set -f git_is_tracking_same_named_branch true
            set git_display_branch $git_display_branch"{"$git_remote_name"}"
        end
    end

    set -f git_display_upstream ""
    if not set -q git_is_tracking_same_named_branch
        set git_display_upstream "|"$git_upstream_branch
    end
    set -l git_commits_behind (echo $git_commit_count | cut -f 2)
    [ $git_commits_behind -gt 0 ]; and set git_display_upstream $git_display_upstream"↓"$git_commits_behind

    echo -s $git_display_branch $git_display_upstream (set_color normal)
end
