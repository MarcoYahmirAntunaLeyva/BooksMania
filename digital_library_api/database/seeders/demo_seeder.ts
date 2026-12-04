import { BaseSeeder } from '@adonisjs/lucid/seeders'
import User from '#models/user'
import Book from '#models/books'
import db from '@adonisjs/lucid/services/db'

export default class extends BaseSeeder {
  async run() {
    if (process.env.NODE_ENV === 'production') {
      throw new Error('Demo seeding forbidden in production')
    }

    const admin = await User.firstOrCreate(
      { email: 'admin@library.test' },
      { fullName: 'Demo Admin', password: 'DemoAdmin123!' }
    )
    await db.from('users').where('id', admin.id).update({ role: 'admin' })

    await User.firstOrCreate(
      { email: 'student@library.test' },
      { fullName: 'Demo Student', password: 'DemoStudent123!' }
    )

    await Book.firstOrCreate(
      { title: 'The Hobbit' },
      { author: 'J. R. R. Tolkien', copies: 3, coverUrl: 'https://covers.openlibrary.org/b/id/6979861-L.jpg' }
    )
    await Book.firstOrCreate(
      { title: '1984' },
      { author: 'George Orwell', copies: 5, coverUrl: 'https://covers.openlibrary.org/b/id/7222246-L.jpg' }
    )
    await Book.firstOrCreate(
      { title: 'To Kill a Mockingbird' },
      { author: 'Harper Lee', copies: 4, coverUrl: 'https://covers.openlibrary.org/b/id/8228691-L.jpg' }
    )
    await Book.firstOrCreate(
      { title: 'Pride and Prejudice' },
      { author: 'Jane Austen', copies: 2, coverUrl: 'https://covers.openlibrary.org/b/id/8091016-L.jpg' }
    )
    await Book.firstOrCreate(
      { title: 'The Great Gatsby' },
      { author: 'F. Scott Fitzgerald', copies: 3, coverUrl: 'https://covers.openlibrary.org/b/id/7222161-L.jpg' }
    )
  }
}
