import vine from '@vinejs/vine'
export const registerValidator = vine.compile(
  vine.object({
    fullName: vine.string().trim().minLength(2).maxLength(100),
    email: vine.string().email().normalizeEmail(),
    password: vine.string().minLength(8).maxLength(128),
  })
)
export const loginValidator = vine.compile(
  vine.object({
    email: vine.string().email().normalizeEmail(),
    password: vine.string().maxLength(128),
  })
)
export const bookValidator = vine.compile(
  vine.object({
    title: vine.string().trim().minLength(1).maxLength(255),
    author: vine.string().trim().minLength(1).maxLength(255),
    copies: vine.number().withoutDecimals().min(1).max(1000),
    coverUrl: vine.string().trim().url().maxLength(500).optional(),
  })
)
export const importValidator = vine.compile(
  vine.object({
    key: vine.string().regex(/^\/works\/OL\d+W$/),
    copies: vine.number().withoutDecimals().min(1).max(1000),
  })
)
export const searchValidator = vine.compile(
  vine.object({ q: vine.string().trim().minLength(2).maxLength(100) })
)
export const loanValidator = vine.compile(
  vine.object({ bookId: vine.number().withoutDecimals().min(1) })
)
export const adminUserValidator = vine.compile(
  vine.object({
    fullName: vine.string().trim().minLength(2).maxLength(100),
    email: vine.string().email().normalizeEmail(),
    password: vine.string().minLength(8).maxLength(128).optional(),
    role: vine.enum(['student', 'admin']).optional(),
  })
)
export const profileValidator = vine.compile(
  vine.object({
    fullName: vine.string().trim().minLength(2).maxLength(100),
    email: vine.string().email().normalizeEmail(),
    currentPassword: vine.string().maxLength(128).optional(),
    password: vine.string().minLength(8).maxLength(128).optional(),
  })
)
export const passwordValidator = vine.compile(
  vine.object({ password: vine.string().maxLength(128) })
)
export const externalBookRequestValidator = vine.compile(
  vine.object({
    key: vine.string().regex(/^\/works\/OL\d+W$/),
  })
)
export const manualBookRequestValidator = vine.compile(
  vine.object({
    title: vine.string().trim().minLength(1).maxLength(255),
    author: vine.string().trim().minLength(1).maxLength(255),
    coverUrl: vine.string().trim().url().maxLength(500).optional(),
  })
)
export const approveBookRequestValidator = vine.compile(
  vine.object({
    copies: vine.number().withoutDecimals().min(1).max(1000),
  })
)
