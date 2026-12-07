import { useCallback, useEffect, useRef, useState } from 'react'
import { getCourseBySlug, type Course } from './api'

/**
 * Carica un corso dallo slug nell'URL. `course === null` a caricamento finito significa "non trovato".
 * Il corso restituito corrisponde sempre allo slug richiesto (o è quello a cui un vecchio slug
 * reindirizza): mentre si passa da un corso a un altro vale `loading`, mai il corso precedente.
 */
export function useCourse(slug: string | undefined) {
  const [state, setState] = useState<{ course: Course | null; forSlug?: string }>({ course: null })
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)

  const fresh = state.forSlug === slug || state.course?.slug === slug
  const course = fresh ? state.course : null

  const reload = useCallback(async () => {
    if (!slug) return
    try {
      const found = await getCourseBySlug(slug)
      setState({ course: found, forSlug: slug })
      setError(null)
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Errore imprevisto.')
    } finally {
      setLoading(false)
    }
  }, [slug])

  const loadedSlug = useRef<string | null>(null)
  loadedSlug.current = state.course?.slug ?? null

  useEffect(() => {
    // Dopo una rinomina l'URL cambia ma il corso è già quello giusto: niente ricaricamento
    if (loadedSlug.current === slug) return
    setLoading(true)
    void reload()
  }, [reload, slug])

  const setCourse = useCallback((updated: Course) => setState((s) => ({ ...s, course: updated })), [])

  return { course, setCourse, loading: (loading || !fresh) && !error, error, reload }
}

/** Stato di modifica di un corso: ogni socio può modificare, tranne i corsi nel cestino. */
export function useEditAccess(course: Course | null) {
  return { canEdit: !!course && !course.deleted_at }
}
