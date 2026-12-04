import router from '@adonisjs/core/services/router'
import { middleware } from '#start/kernel'
const Library = () => import('#controllers/library_controller')
router.group(() => {
  router.post('/auth/register', [Library, 'register'])
  router.post('/auth/login', [Library, 'login'])
  router.group(() => {
    router.post('/auth/logout', [Library, 'logout'])
    router.get('/users/me', [Library, 'me'])
    router.patch('/users/me', [Library, 'updateMe'])
    router.delete('/users/me', [Library, 'deleteMe'])
    router.get('/users', [Library, 'users'])
    router.patch('/users/:id', [Library, 'updateUser'])
    router.delete('/users/:id', [Library, 'deleteUser'])
    router.get('/books', [Library, 'books'])
    router.get('/books/:id', [Library, 'book'])
    router.post('/books', [Library, 'createBook'])
    router.patch('/books/:id', [Library, 'updateBook'])
    router.get('/external-books/search', [Library, 'search'])
    router.post('/books/import', [Library, 'importBook'])
    router.post('/book-requests', [Library, 'requestBook'])
    router.get('/book-requests/me', [Library, 'myBookRequests'])
    router.get('/book-requests', [Library, 'bookRequests'])
    router.patch('/book-requests/:id/approve', [Library, 'approveBookRequest'])
    router.patch('/book-requests/:id/reject', [Library, 'rejectBookRequest'])
    router.post('/loans', [Library, 'requestLoan'])
    router.get('/loans/me', [Library, 'history'])
    router.get('/loans', [Library, 'loans'])
    router.patch('/loans/:id/approve', [Library, 'approve'])
    router.patch('/loans/:id/reject', [Library, 'reject'])
    router.post('/loans/:id/return', [Library, 'returnBook'])
    router.get('/dashboard', [Library, 'dashboard'])
  }).use(middleware.auth())
}).prefix('/api')
router.get('/', async () => {
  return {
    hello: 'world',
  }
})
