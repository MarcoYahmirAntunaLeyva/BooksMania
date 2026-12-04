import { BaseModel, column } from '@adonisjs/lucid/orm'
export default class Book extends BaseModel {
  @column({ isPrimary: true }) declare id: number
  @column() declare title: string
  @column() declare author: string
  @column() declare externalKey: string | null
  @column() declare coverUrl: string | null
  @column() declare copies: number
}
