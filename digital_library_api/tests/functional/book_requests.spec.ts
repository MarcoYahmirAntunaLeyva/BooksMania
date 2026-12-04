import { test } from '@japa/runner'
import db from '@adonisjs/lucid/services/db'
import User from '#models/user'

async function createTestUser(role: 'student' | 'admin', suffix: string) {
  const user = await User.create({
    fullName: `Test ${role} ${suffix}`,
    email: `test_${role}_${suffix}@library.test`,
    password: 'TestPassword123!',
  })
  if (role === 'admin') {
    await db.from('users').where('id', user.id).update({ role: 'admin' })
  }
  const token = await User.accessTokens.create(user)
  return { user, token: token.value!.release() }
}

test.group('Book requests', () => {
  test('student can create manual book request and admin approves with copies', async ({
    client,
    assert,
  }) => {
    const suffix = `${Date.now()}_1`
    const student = await createTestUser('student', suffix)
    const admin = await createTestUser('admin', suffix)
    const createdBookIds: number[] = []
    const createdRequestIds: number[] = []

    try {
      // Admin cannot submit student book requests
      const forbidden = await client
        .post('/api/book-requests')
        .bearerToken(admin.token)
        .json({ title: 'Clean Code', author: 'Robert C. Martin' })
      forbidden.assertStatus(403)

      // Student submits manual request (without copies)
      const created = await client
        .post('/api/book-requests')
        .bearerToken(student.token)
        .json({
          title: `Manual Book ${suffix}`,
          author: 'Test Author',
          coverUrl: 'https://covers.openlibrary.org/b/id/12345-M.jpg',
        })
      created.assertStatus(201)
      created.assertBodyContains({ status: 'pending' })
      const requestId = created.body().id as number
      createdRequestIds.push(requestId)

      // Duplicate pending manual request is rejected
      const duplicate = await client
        .post('/api/book-requests')
        .bearerToken(student.token)
        .json({
          title: `manual book ${suffix}`,
          author: 'test author',
        })
      duplicate.assertStatus(409)
      duplicate.assertBodyContains({ message: 'Book request already exists' })

      // Student sees request in /api/book-requests/me
      const myRequests = await client.get('/api/book-requests/me').bearerToken(student.token)
      myRequests.assertStatus(200)
      const mine = (myRequests.body() as Array<{ id: number; status: string }>).find(
        (r) => r.id === requestId
      )
      assert.isDefined(mine)
      assert.equal(mine?.status, 'pending')

      // Admin sees request in /api/book-requests
      const pendingList = await client.get('/api/book-requests').bearerToken(admin.token)
      pendingList.assertStatus(200)
      const pending = (
        pendingList.body() as Array<{ id: number; user_name: string; external_key: string | null }>
      ).find((r) => r.id === requestId)
      assert.isDefined(pending)
      assert.equal(pending?.user_name, `Test student ${suffix}`)
      assert.isNull(pending?.external_key)

      // Approving without copies fails validation
      const missingCopies = await client
        .patch(`/api/book-requests/${requestId}/approve`)
        .bearerToken(admin.token)
        .json({})
      missingCopies.assertStatus(422)

      // Admin approves with 4 copies
      const approved = await client
        .patch(`/api/book-requests/${requestId}/approve`)
        .bearerToken(admin.token)
        .json({ copies: 4 })
      approved.assertStatus(200)
      approved.assertBodyContains({ id: requestId, status: 'approved', copies: 4 })

      // Book now exists in catalog with 4 copies
      const book = await db
        .from('books')
        .where('title', `Manual Book ${suffix}`)
        .where('author', 'Test Author')
        .first()
      assert.isNotNull(book)
      assert.equal(book.copies, 4)
      createdBookIds.push(book.id)

      // Student now sees approved status
      const myRequestsAfter = await client.get('/api/book-requests/me').bearerToken(student.token)
      const mineAfter = (myRequestsAfter.body() as Array<{ id: number; status: string }>).find(
        (r) => r.id === requestId
      )
      assert.equal(mineAfter?.status, 'approved')
    } finally {
      if (createdBookIds.length > 0) await db.from('books').whereIn('id', createdBookIds).delete()
      if (createdRequestIds.length > 0) {
        await db.from('book_requests').whereIn('id', createdRequestIds).delete()
      }
      await db.from('auth_access_tokens').whereIn('tokenable_id', [student.user.id, admin.user.id]).delete()
      await db.from('users').whereIn('id', [student.user.id, admin.user.id]).delete()
    }
  })

  test('student can request from Open Library and admin can reject', async ({ client, assert }) => {
    const suffix = `${Date.now()}_2`
    const student = await createTestUser('student', suffix)
    const admin = await createTestUser('admin', suffix)
    const createdRequestIds: number[] = []
    const originalFetch = globalThis.fetch
    const externalKey = `/works/OL${Date.now().toString().slice(-6)}W`

    globalThis.fetch = (async () =>
      new Response(
        JSON.stringify({
          docs: [
            {
              key: externalKey,
              title: `External Book ${suffix}`,
              author_name: ['External Author'],
              cover_i: 99,
            },
          ],
        }),
        { status: 200 }
      )) as typeof fetch

    try {
      const search = await client
        .get(`/api/external-books/search?q=ext${suffix.slice(-5)}`)
        .bearerToken(student.token)
      search.assertStatus(200)

      const created = await client
        .post('/api/book-requests')
        .bearerToken(student.token)
        .json({ key: externalKey })
      created.assertStatus(201)
      const requestId = created.body().id as number
      createdRequestIds.push(requestId)

      const rejected = await client
        .patch(`/api/book-requests/${requestId}/reject`)
        .bearerToken(admin.token)
      rejected.assertStatus(200)
      rejected.assertBodyContains({ id: requestId, status: 'rejected' })

      const myRequests = await client.get('/api/book-requests/me').bearerToken(student.token)
      const mine = (myRequests.body() as Array<{ id: number; status: string }>).find(
        (r) => r.id === requestId
      )
      assert.equal(mine?.status, 'rejected')
    } finally {
      globalThis.fetch = originalFetch
      if (createdRequestIds.length > 0) {
        await db.from('book_requests').whereIn('id', createdRequestIds).delete()
      }
      await db.from('auth_access_tokens').whereIn('tokenable_id', [student.user.id, admin.user.id]).delete()
      await db.from('users').whereIn('id', [student.user.id, admin.user.id]).delete()
    }
  })
})

