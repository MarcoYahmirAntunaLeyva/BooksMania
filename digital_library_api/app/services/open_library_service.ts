type ExternalBook = { key: string; title: string; author: string; coverUrl: string | null }
type SearchResponse = { docs?: { key?: string; title?: string; author_name?: string[]; cover_i?: number }[] }
export default class OpenLibraryService {
  private static cache = new Map<string, { expires: number; data: ExternalBook[] }>()
  private static nextRequest = 0
  async search(q: string): Promise<ExternalBook[]> {
    const key = q.trim().toLowerCase()
    const cached = OpenLibraryService.cache.get(key)
    if (cached && cached.expires > Date.now()) return cached.data
    const now = Date.now()
    const start = Math.max(now, OpenLibraryService.nextRequest)
    if (start - now > 5000) throw new Error('External API busy')
    OpenLibraryService.nextRequest = start + 1100
    await new Promise((resolve) => setTimeout(resolve, start - now))
    const url = new URL('https://openlibrary.org/search.json')
    url.search = new URLSearchParams({ q, limit: '15', fields: 'key,title,author_name,cover_i' }).toString()
    const response = await fetch(url, { signal: AbortSignal.timeout(12000), headers: { Accept: 'application/json', 'User-Agent': 'UTD-Digital-Library-Educational/1.0' } })
    if (!response.ok) throw new Error('External API unavailable')
    const body = await response.json() as SearchResponse
    const data = (body.docs ?? []).filter(d => d.key && d.title && /^\/works\/OL\d+W$/.test(d.key)).map(d => ({ key: d.key!, title: d.title!.slice(0,255), author: (d.author_name?.join(', ') || 'Unknown author').slice(0,255), coverUrl: d.cover_i ? `https://covers.openlibrary.org/b/id/${d.cover_i}-M.jpg` : null }))
    if (OpenLibraryService.cache.size >= 100) OpenLibraryService.cache.clear()
    OpenLibraryService.cache.set(key, { expires: Date.now()+300000, data })
    return data
  }
  async find(key: string) {
    // Normal flow: the admin just searched, so the work is already in the cache (no extra request).
    for (const entry of OpenLibraryService.cache.values()) {
      if (entry.expires > Date.now()) {
        const hit = entry.data.find((b) => b.key === key)
        if (hit) return hit
      }
    }
    const books = await this.search(`key:"${key}"`)
    return books.find((b) => b.key === key)
  }
}