import db from '@adonisjs/lucid/services/db'
export default class LibraryQueries {
  books() {
    return db
      .from('books')
      .select('books.*')
      .select(
        db.raw('(select count(*) from loans where loans.book_id = books.id and loans.status = ?) as borrowed', ['approved'])
      )
      .orderBy('title')
      .limit(200)
  }
  loans(userId?: number) {
    const q = db
      .from('loans')
      .join('books', 'books.id', 'loans.book_id')
      .join('users', 'users.id', 'loans.user_id')
      .select('loans.*', 'books.title', 'users.full_name as user_name')
      .orderBy('loans.id', 'desc')
      .limit(200)
    if (userId !== undefined) q.where('loans.user_id', userId)
    return q
  }
}