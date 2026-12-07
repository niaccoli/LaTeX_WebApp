// Riconosce se un testo LaTeX imposta una sua classe di documento (cioè è un .tex completo).
// Un \documentclass mostrato come esempio dentro verbatim, lstlisting, minted, comment o \verb non conta.

const VERBATIM_ENV = /\\begin\{(verbatim\*?|Verbatim\*?|lstlisting|minted|comment)\}[\s\S]*?\\end\{\1\}/g
const VERB = /\\(?:verb|lstinline)\*?([^A-Za-z\s{])[^\n]*?\1/g

/** True se il testo ha un \documentclass vero (non commentato e non dentro un esempio di codice). */
export function hasDocumentClass(text: string): boolean {
  const masked = text.replace(VERBATIM_ENV, '').replace(VERB, '')
  return /^[^%\n]*\\documentclass/m.test(masked)
}
