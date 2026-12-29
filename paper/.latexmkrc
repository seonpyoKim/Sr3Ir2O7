@default_files = ('main.tex');
$pdf_mode = 1;
$out_dir = 'build';
$pdflatex = 'pdflatex -file-line-error -halt-on-error -interaction=nonstopmode -synctex=1 %O %S';
