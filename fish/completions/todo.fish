# fish completion for todo.txt-cli (todo.sh)

function __fish_todo_cmd
    set -l words (commandline -opc)
    if test (count $words) -gt 0
        echo $words[1]
    else
        echo todo.sh
    end
end

function __fish_todo_exec
    set -l cmd (__fish_todo_cmd)
    env TODOTXT_VERBOSE=0 $cmd $argv 2>/dev/null
end

function __fish_todo_addons
    __fish_todo_exec command listaddons
end

function __fish_todo_files
    __fish_todo_exec command listfile
end

function __fish_todo_projects
    __fish_todo_exec command listproj
end

function __fish_todo_projects_done
    env TODOTXT_VERBOSE=0 TODOTXT_SOURCEVAR=\$DONE_FILE (__fish_todo_cmd) command listproj 2>/dev/null
end

function __fish_todo_contexts
    __fish_todo_exec command listcon
end

function __fish_todo_contexts_done
    env TODOTXT_VERBOSE=0 TODOTXT_SOURCEVAR=\$DONE_FILE (__fish_todo_cmd) command listcon 2>/dev/null
end

function __fish_todo_complete
    set -l opts -@ -@@ -+ -++ -d -f -h -p -P -PP -a -n -t -v -vv -V -x
    set -l commands add a addto addm append app archive command del rm depri dp do help list ls listaddons listall lsa listcon lsc listfile lf listpri lsp listproj lsprj move mv prepend prep pri p replace report shorthelp

    set -l words (commandline -opc)
    set -l cur (commandline -ct)

    set -l argc (math (count $words) - 1)
    set -l prev ""

    if test (count $words) -gt 1
        set prev $words[-1]
    end

    if test -n "$cur"
        if test (count $words) -gt 0; and test "$words[-1]" = "$cur"
            set argc (math $argc - 1)
            if test (count $words) -gt 1
                set prev $words[-2]
            else
                set prev ""
            end
        end
    end

    set -l subcmd ""
    if test $argc -ge 1; and test (count $words) -ge 2
        set subcmd $words[2]
    end

    if test $argc -eq 0
        printf '%s\n' $commands (__fish_todo_addons) $opts
        return
    end

    switch $prev
        case command
            printf '%s\n' $commands
            return
        case help
            printf '%s\n' $commands (__fish_todo_addons)
            return
    end

    if string match -qr '^-' -- $prev
        printf '%s\n' $commands (__fish_todo_addons) $opts
        return
    end

    if contains -- $prev addto listfile lf
        printf '%s\n' (__fish_todo_files)
        return
    end

    if string match -qr '^(move|mv)$' -- $subcmd
        if contains -- $argc 2 3
            printf '%s\n' (__fish_todo_files)
            return
        end
    end

    if string match -qr '^\+' -- $cur
        set -l values (__fish_todo_projects)
        if test (count $values) -gt 0
            printf '%s\n' $values
        else
            printf '%s\n' (__fish_todo_projects_done)
        end
        return
    end

    if string match -qr '^@' -- $cur
        set -l values (__fish_todo_contexts)
        if test (count $values) -gt 0
            printf '%s\n' $values
        else
            printf '%s\n' (__fish_todo_contexts_done)
        end
        return
    end

    if string match -qr '^[0-9]+$' -- $cur
        set -l todo (__fish_todo_exec '-@ -+ -p -x command ls' "^ *$cur " | string replace -r '^ *[0-9]+ ' '' | string replace -r '^((.) )?[0-9]{2,4}-[0-9]{2}-[0-9]{2} ' '$1' | string replace -r '^([xX] )([0-9]{2,4}-[0-9]{2}-[0-9]{2} ){1,2}' '$1' | string trim | head -n 1)
        if test -n "$todo"
            printf '%s\t%s\n' $cur $todo
        end
        return
    end
end

complete -c todo.sh -f -a '(__fish_todo_complete)'
complete -c todo -f -a '(__fish_todo_complete)'
