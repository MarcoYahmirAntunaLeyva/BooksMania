import { BaseModel, column } from '@adonisjs/lucid/orm'
export default class Loan extends BaseModel {
  @column({ isPrimary: true }) declare id: number
  @column() declare userId: number
  @column() declare bookId: number
  @column() declare status: 'pending' | 'approved' | 'rejected' | 'returned'
}
