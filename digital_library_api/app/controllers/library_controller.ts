import type { HttpContext } from '@adonisjs/core/http'
import User from '#models/user'
import Book from '#models/books'
import db from '@adonisjs/lucid/services/db'
import OpenLibraryService from '#services/open_library_service'
import LoanService, { LibraryError } from '#services/loan_service'
import LibraryQueries from '../queries/library_queries.js'
import {
  registerValidator,
  loginValidator,
  bookValidator,
  importValidator,
  searchValidator,
  loanValidator,
  adminUserValidator,
  profileValidator,
  passwordValidator,
  externalBookRequestValidator,
  manualBookRequestValidator,
  approveBookRequestValidator,
} from '#validators/library'
const external = new OpenLibraryService()
const loans = new LoanService()
const queries = new LibraryQueries()
async function admin(ctx: HttpContext) {
  const user = await db.from('users').where('id',ctx.auth.user!.id).first()
  return user?.role === 'admin'
}
async function emailTaken(email: string, exceptId: number) {
  return !!(await db.from('users').where('email', email).whereNot('id', exceptId).first())
}
async function profile(id: number) {
  return db.from('users').where('id', id).select('id', 'full_name', 'email', 'role').first()
}
async function findBookByTitleAuthor(
  client: Pick<typeof db, 'from'>,
  title: string,
  author: string
) {
  return client
    .from('books')
    .whereRaw('LOWER(TRIM(title)) = ? AND LOWER(TRIM(author)) = ?', [
      title.trim().toLowerCase(),
      author.trim().toLowerCase(),
    ])
    .first()
}
async function removeUser(id: number) {
  await db.transaction(async (trx) => {
    const active = await trx.from('loans').where({ user_id: id, status: 'approved' }).first()
    if (active) throw new LibraryError(409, 'User has active loans')
    await trx.from('loans').where('user_id', id).delete()
    await trx.from('auth_access_tokens').where('tokenable_id', id).delete()
    await trx.from('users').where('id', id).delete()
  })
}
export default class LibraryController {
  async register({request,response}: HttpContext) {
    const data = await request.validateUsing(registerValidator)
    if (await User.findBy('email',data.email)) return response.conflict({message:'Email already registered'})
    const user = await User.create(data)
    return response.created({id:user.id})
  }
  async login({request}: HttpContext) {
    const data = await request.validateUsing(loginValidator)
    const user = await User.verifyCredentials(data.email,data.password)
    const token = await User.accessTokens.create(user)
    return {token:token.value!.release()}
  }
  async logout({auth,response}: HttpContext) {
    await User.accessTokens.delete(auth.user!,auth.user!.currentAccessToken.identifier)
    return response.noContent()
  }
  async me({auth}: HttpContext) {
    return db.from('users').where('id',auth.user!.id).select('id','full_name','email','role').first()
  }
  async users(ctx: HttpContext) {
    if (!await admin(ctx)) return ctx.response.forbidden({message:'Administrator required'})
    return db.from('users').select('id','full_name','email','role').limit(200)
  }
  async updateMe({ request, response, auth }: HttpContext) {
    const data = await request.validateUsing(profileValidator)
    const me = auth.user!
    if (data.password || data.email !== me.email) {
      if (!data.currentPassword) return response.unprocessableEntity({ message: 'Current password required' })
      try { await User.verifyCredentials(me.email, data.currentPassword) } catch { return response.badRequest({ message: 'Current password is incorrect' }) }
    }
    if (await emailTaken(data.email, me.id)) return response.conflict({ message: 'Email already registered' })
    me.fullName = data.fullName
    me.email = data.email
    if (data.password) me.password = data.password
    await me.save()
    if (data.password) await db.from('auth_access_tokens').where('tokenable_id', me.id).whereNot('id', me.currentAccessToken.identifier as number).delete()
    return profile(me.id)
  }
  async deleteMe({ request, response, auth }: HttpContext) {
    const me = auth.user!
    const row = await db.from('users').where('id', me.id).first()
    if (row?.role === 'admin') return response.forbidden({ message: 'Administrators cannot delete their own account' })
    const { password } = await request.validateUsing(passwordValidator)
    try { await User.verifyCredentials(me.email, password) } catch { return response.badRequest({ message: 'Current password is incorrect' }) }
    try { await removeUser(me.id) } catch (e) { if (e instanceof LibraryError) return response.status(e.status).send({ message: e.message }); throw e }
    return response.noContent()
  }
  async updateUser(ctx: HttpContext) {
    if (!await admin(ctx)) return ctx.response.forbidden({ message: 'Administrator required' })
    const id = Number(ctx.params.id)
    const data = await ctx.request.validateUsing(adminUserValidator)
    const target = await User.find(id)
    if (!target) return ctx.response.notFound({ message: 'User not found' })
    if (id === ctx.auth.user!.id && data.role && data.role !== 'admin') return ctx.response.conflict({ message: 'You cannot remove your own administrator role' })
    if (await emailTaken(data.email, id)) return ctx.response.conflict({ message: 'Email already registered' })
    target.fullName = data.fullName
    target.email = data.email
    if (data.password) target.password = data.password
    await target.save()
    if (data.role) await db.from('users').where('id', id).update({ role: data.role })
    if (data.password && id !== ctx.auth.user!.id) await db.from('auth_access_tokens').where('tokenable_id', id).delete()
    return profile(id)
  }
  async deleteUser(ctx: HttpContext) {
    if (!await admin(ctx)) return ctx.response.forbidden({ message: 'Administrator required' })
    const id = Number(ctx.params.id)
    if (id === ctx.auth.user!.id) return ctx.response.conflict({ message: 'You cannot delete your own account here' })
    if (!await db.from('users').where('id', id).first()) return ctx.response.notFound({ message: 'User not found' })
    try { await removeUser(id) } catch (e) { if (e instanceof LibraryError) return ctx.response.status(e.status).send({ message: e.message }); throw e }
    return ctx.response.noContent()
  }
  async books() { return queries.books() }
  async book({params,response}: HttpContext) {
    const book = await db.from('books').where('id',params.id).first()
    return book || response.notFound({message:'Book not found'})
  }
  async createBook(ctx: HttpContext) {
    if (!await admin(ctx)) return ctx.response.forbidden({message:'Administrator required'})
    return ctx.response.created(await Book.create(await ctx.request.validateUsing(bookValidator)))
  }
  async updateBook(ctx: HttpContext) {
    if (!await admin(ctx)) return ctx.response.forbidden({message:'Administrator required'})
    const data = await ctx.request.validateUsing(bookValidator)
    return db.transaction(async trx => {
      const book = await trx.from('books').where('id',ctx.params.id).forUpdate().first()
      if (!book) return ctx.response.notFound({message:'Book not found'})
      const active = await trx.from('loans').where({book_id:book.id,status:'approved'}).select('id').forUpdate()
      if (data.copies < active.length) return ctx.response.conflict({message:'Copies below active loans'})
      const changes = {title:data.title,author:data.author,copies:data.copies,cover_url:data.coverUrl ?? book.cover_url}
      await trx.from('books').where('id',book.id).update(changes)
      return {id:book.id,...changes}
    })
  }
  async search({request,response}: HttpContext) {
    const {q} = await request.validateUsing(searchValidator)
    try { return await external.search(q) } catch { return response.status(503).send({message:'Book provider unavailable'}) }
  }
  async importBook(ctx: HttpContext) {
    if (!await admin(ctx)) return ctx.response.forbidden({message:'Administrator required'})
    const {key,copies} = await ctx.request.validateUsing(importValidator)
    let item
    try { item = await external.find(key) } catch { return ctx.response.status(503).send({message:'Book provider unavailable'}) }
    if (!item) return ctx.response.notFound({message:'External book not found'})
    if (await Book.findBy('externalKey',key)) return ctx.response.conflict({message:'Book already imported'})
    try { return ctx.response.created(await Book.create({title:item.title,author:item.author,externalKey:key,coverUrl:item.coverUrl,copies})) }
    catch (e) { if ((e as {code?:string}).code === 'ER_DUP_ENTRY') return ctx.response.conflict({message:'Book already imported'}); throw e }
  }
  async requestBook(ctx: HttpContext) {
    if (await admin(ctx)) return ctx.response.forbidden({ message: 'Student required' })

    const rawKey = ctx.request.input('key')
    if (rawKey !== undefined && rawKey !== null) {
      const { key } = await ctx.request.validateUsing(externalBookRequestValidator)
      let item
      try {
        item = await external.find(key)
      } catch {
        return ctx.response.status(503).send({ message: 'Book provider unavailable' })
      }
      if (!item) return ctx.response.notFound({ message: 'External book not found' })

      if (await Book.findBy('externalKey', key)) {
        return ctx.response.conflict({ message: 'Book already imported' })
      }

      const existing = await db.from('book_requests').where('external_key', key).first()
      if (existing?.status === 'pending') {
        return ctx.response.conflict({ message: 'Book request already exists' })
      }
      if (existing?.status === 'approved') {
        return ctx.response.conflict({ message: 'Book already imported' })
      }

      if (existing) {
        await db.from('book_requests').where('id', existing.id).update({
          user_id: ctx.auth.user!.id,
          title: item.title,
          author: item.author,
          cover_url: item.coverUrl,
          status: 'pending',
          created_at: new Date(),
          reviewed_at: null,
        })
        return ctx.response.ok({ id: existing.id, status: 'pending' })
      }

      try {
        const [id] = await db.table('book_requests').insert({
          user_id: ctx.auth.user!.id,
          external_key: key,
          title: item.title,
          author: item.author,
          cover_url: item.coverUrl,
          status: 'pending',
          created_at: new Date(),
        })
        return ctx.response.created({ id, status: 'pending' })
      } catch (e) {
        if ((e as { code?: string }).code === 'ER_DUP_ENTRY') {
          return ctx.response.conflict({ message: 'Book request already exists' })
        }
        throw e
      }
    }

    const data = await ctx.request.validateUsing(manualBookRequestValidator)
    if (await findBookByTitleAuthor(db, data.title, data.author)) {
      return ctx.response.conflict({ message: 'Book already imported' })
    }

    const existingPending = await db
      .from('book_requests')
      .where('status', 'pending')
      .whereRaw('LOWER(TRIM(title)) = ? AND LOWER(TRIM(author)) = ?', [
        data.title.toLowerCase(),
        data.author.toLowerCase(),
      ])
      .first()
    if (existingPending) {
      return ctx.response.conflict({ message: 'Book request already exists' })
    }

    const [id] = await db.table('book_requests').insert({
      user_id: ctx.auth.user!.id,
      external_key: null,
      title: data.title,
      author: data.author,
      cover_url: data.coverUrl ?? null,
      status: 'pending',
      created_at: new Date(),
    })
    return ctx.response.created({ id, status: 'pending' })
  }

  async myBookRequests(ctx: HttpContext) {
    return db
      .from('book_requests')
      .select(
        'id',
        'external_key',
        'title',
        'author',
        'cover_url',
        'status',
        'created_at',
        'reviewed_at'
      )
      .where('user_id', ctx.auth.user!.id)
      .orderBy('created_at', 'desc')
      .limit(200)
  }

  async bookRequests(ctx: HttpContext) {
    if (!await admin(ctx)) return ctx.response.forbidden({ message: 'Administrator required' })
    return db.from('book_requests as r')
      .leftJoin('users as u', 'u.id', 'r.user_id')
      .select(
        'r.id',
        'r.external_key',
        'r.title',
        'r.author',
        'r.cover_url',
        'r.status',
        'r.created_at',
        'u.full_name as user_name'
      )
      .where('r.status', 'pending')
      .orderBy('r.created_at', 'desc')
  }

  async approveBookRequest(ctx: HttpContext) {
    if (!await admin(ctx)) return ctx.response.forbidden({ message: 'Administrator required' })
    const id = Number(ctx.params.id)
    if (!Number.isInteger(id) || id < 1) {
      return ctx.response.notFound({ message: 'Book request not found' })
    }
    const { copies } = await ctx.request.validateUsing(approveBookRequestValidator)

    try {
      await db.transaction(async (trx) => {
        const request = await trx.from('book_requests')
          .where({ id, status: 'pending' })
          .forUpdate()
          .first()
        if (!request) throw new LibraryError(404, 'Book request not found')

        const duplicate = request.external_key
          ? await trx.from('books').where('external_key', request.external_key).first()
          : await findBookByTitleAuthor(trx, request.title, request.author)
        if (duplicate) throw new LibraryError(409, 'Book already imported')

        await trx.table('books').insert({
          title: request.title,
          author: request.author,
          external_key: request.external_key,
          cover_url: request.cover_url,
          copies,
          created_at: new Date(),
          updated_at: new Date(),
        })

        await trx.from('book_requests').where('id', id).update({
          status: 'approved',
          reviewed_at: new Date(),
        })
      })
      return { id, status: 'approved', copies }
    } catch (e) {
      if (e instanceof LibraryError) {
        return ctx.response.status(e.status).send({ message: e.message })
      }
      if ((e as { code?: string }).code === 'ER_DUP_ENTRY') {
        return ctx.response.conflict({ message: 'Book already imported' })
      }
      throw e
    }
  }

  async rejectBookRequest(ctx: HttpContext) {
    if (!await admin(ctx)) return ctx.response.forbidden({ message: 'Administrator required' })
    const id = Number(ctx.params.id)
    if (!Number.isInteger(id) || id < 1) {
      return ctx.response.notFound({ message: 'Book request not found' })
    }
    const request = await db.from('book_requests')
      .where({ id, status: 'pending' })
      .first()
    if (!request) return ctx.response.notFound({ message: 'Book request not found' })

    await db.from('book_requests').where('id', id).update({
      status: 'rejected',
      reviewed_at: new Date(),
    })
    return { id, status: 'rejected' }
  }

  async requestLoan(ctx: HttpContext) {
    if (await admin(ctx)) return ctx.response.forbidden({message:'Student required'})
    const {bookId} = await ctx.request.validateUsing(loanValidator)
    try { return ctx.response.created(await loans.request(ctx.auth.user!.id,bookId)) } catch(e) { if(e instanceof LibraryError) return ctx.response.status(e.status).send({message:e.message}); throw e }
  }
  async history({auth}: HttpContext) { return queries.loans(auth.user!.id) }
  async loans(ctx: HttpContext) { if(!await admin(ctx)) return ctx.response.forbidden({message:'Administrator required'}); return queries.loans() }
  private async change(ctx: HttpContext,target:'approved'|'rejected'|'returned') {
    if(!await admin(ctx)) return ctx.response.forbidden({message:'Administrator required'})
    try { return await loans.transition(Number(ctx.params.id),target) } catch(e) { if(e instanceof LibraryError) return ctx.response.status(e.status).send({message:e.message}); throw e }
  }
  async approve(ctx: HttpContext) { return this.change(ctx,'approved') }
  async reject(ctx: HttpContext) { return this.change(ctx,'rejected') }
  async returnBook(ctx: HttpContext) { return this.change(ctx,'returned') }
  async dashboard(ctx: HttpContext) {
    if(!await admin(ctx)) return ctx.response.forbidden({message:'Administrator required'})
    const [books,users,statuses] = await Promise.all([db.from('books').count('* as total').first(),db.from('users').count('* as total').first(),db.from('loans').select('status').count('* as total').groupBy('status')])
    return {books:Number(books?.total),users:Number(users?.total),loans:statuses}
  }
}