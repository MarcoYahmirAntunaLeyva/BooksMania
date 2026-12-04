import db from '@adonisjs/lucid/services/db'
export class LibraryError extends Error { constructor(public status: number, message: string) { super(message) } }
export default class LoanService {
  async request(userId: number, bookId: number) {
    return db.transaction(async trx => {
      const book = await trx.from('books').where('id', bookId).forUpdate().first()
      if (!book) throw new LibraryError(404, 'Book not found')
      const existing = await trx.from('loans').where({ user_id: userId, book_id: bookId }).whereIn('status', ['pending','approved']).first()
      if (existing) throw new LibraryError(409, 'Active request already exists')
      const [id] = await trx.table('loans').insert({ user_id: userId, book_id: bookId, status: 'pending' })
      return { id, status: 'pending' }
    })
  }
  async transition(id: number, target: 'approved' | 'rejected' | 'returned') {
    return db.transaction(async trx => {
      const initial = await trx.from('loans').where('id', id).first()
      if (!initial) throw new LibraryError(404, 'Loan not found')
      const book = await trx.from('books').where('id', initial.book_id).forUpdate().first()
      const loan = await trx.from('loans').where('id', id).forUpdate().first()
      if (!book || !loan) throw new LibraryError(404, 'Loan not found')
      if (loan.status !== (target === 'returned' ? 'approved' : 'pending')) throw new LibraryError(409, 'Invalid loan transition')
      if (target === 'approved') {
        const active = await trx.from('loans').where({book_id: book.id, status:'approved'}).select('id').forUpdate()
        if (active.length >= book.copies) throw new LibraryError(409, 'No copies available')
      }
      const dates = target === 'approved' ? { due_at: new Date(Date.now()+14*86400000) } : target === 'returned' ? { returned_at: new Date() } : {}
      await trx.from('loans').where('id', id).update({ status: target, ...dates })
      return { id, status: target }
    })
  }
}