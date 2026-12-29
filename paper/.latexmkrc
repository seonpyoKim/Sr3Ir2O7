@default_files = ('main.tex', 'supplementary.tex');
$pdf_mode = 1;
$out_dir = 'build';
$pdflatex = 'pdflatex -file-line-error -halt-on-error -interaction=nonstopmode -synctex=1 %O %S';

# Rebuild and clean the generated bibliography and REVTeX notes for each job.
$bibtex_use = 2;
push @generated_exts, '%RNotes.bib';
