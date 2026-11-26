" Run with -Nu NONE, vim-plug on runtimepath, and isolated XDG directories.
set nomore
let s:repository = fnamemodify(expand('<sfile>:p'), ':h:h')
let s:fixture_directory = $XDG_CACHE_HOME . '/vim/views-' . getpid()
call mkdir(s:fixture_directory, 'p')
let s:fixture = s:fixture_directory . '/.gitignore'
call writefile(['# comment  ', '', 'ignored'], s:fixture)

" Reproduce a view saved before AutoPairs was replaced with lexima.
let s:legacy_viewdir = $XDG_CACHE_HOME . '/vim/view'
call mkdir(s:legacy_viewdir, 'p')
let &viewdir = s:legacy_viewdir
set viewoptions=options,folds,cursor,unix,slash
execute 'edit ' . fnameescape(s:fixture)
inoremap <buffer> <BS> <C-R>=AutoPairsDelete()<CR>
inoremap <buffer> <C-H> <C-R>=AutoPairsDelete()<CR>
inoremap <buffer> ( <C-R>=AutoPairsInsert('(')<CR>
setlocal shiftwidth=7
mkview!
let s:legacy_view = glob(&viewdir . '/*')
call assert_match('AutoPairsDelete', join(readfile(s:legacy_view), '\n'))
bwipeout!

execute 'source ' . fnameescape(s:repository . '/init.vim')
execute 'edit ' . fnameescape(s:fixture)
call assert_false(exists('*AutoPairsDelete'))
call assert_notmatch('AutoPairs', maparg('<BS>', 'i'))
call assert_notmatch('AutoPairs', maparg('<C-H>', 'i'))
call assert_notmatch('AutoPairs', maparg('(', 'i'))
call assert_notequal(7, &shiftwidth, 'Legacy view restored buffer options')

" Ordinary deletion and current pair insertion survive reopening the file.
setlocal softtabstop=0
call cursor(1, 1)
call feedkeys("A\<BS>\<BS>\<Esc>", 'xt')
call assert_equal('# comment', getline(1))
call cursor(2, 1)
call feedkeys("A\<BS>\<Esc>", 'xt')
call assert_equal(['# comment', 'ignored'], getline(1, '$'))
call feedkeys("o(\<Esc>", 'xt')
call assert_equal('()', getline('.'))

" New views preserve folds and cursor position without saving mappings.
setlocal foldmethod=manual
2,3fold
call cursor(1, 3)
inoremap <buffer> <F6> current-buffer-only
mkview!
let s:current_view = join(readfile(glob(&viewdir . '/*')), '\n')
call assert_notmatch('current-buffer-only', s:current_view)
call assert_notmatch('AutoPairs', s:current_view)
setlocal nomodified
bwipeout!
execute 'edit ' . fnameescape(s:fixture)
call assert_equal('', maparg('<F6>', 'i'))
call assert_equal(2, foldclosed(2))
call assert_equal(1, line('.'))
call assert_true(filereadable(s:legacy_view), 'Legacy views should remain untouched')

if !empty(v:errors)
    for s:error in v:errors
        echomsg s:error
    endfor
    cquit
endif
qa!
