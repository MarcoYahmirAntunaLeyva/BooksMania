import { BaseSchema } from '@adonisjs/lucid/schema'

export default class extends BaseSchema {
  protected tableName = 'loans'

  async up() {
    this.schema.createTable(this.tableName, (table) => {
      table.increments('id')
      table.integer('user_id').unsigned().notNullable().references('id').inTable('users')
      table.integer('book_id').unsigned().notNullable().references('id').inTable('books')
      table.enum('status', ['pending', 'approved', 'rejected', 'returned']).notNullable().defaultTo('pending')
      table.timestamp('due_at').nullable()
      table.timestamp('returned_at').nullable()
      table.timestamp('created_at').notNullable().defaultTo(this.now())
      table.timestamp('updated_at').nullable()
      table.index(['book_id', 'status'])
      table.index(['user_id', 'status'])
    })
  }

  async down() {
    this.schema.dropTable(this.tableName)
  }
}