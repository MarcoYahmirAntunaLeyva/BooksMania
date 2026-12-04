import { BaseSchema } from '@adonisjs/lucid/schema'

export default class extends BaseSchema {
  protected tableName = 'book_requests'

  async up() {
    this.schema.createTable(this.tableName, (table) => {
      table.increments('id')

      table.integer('user_id')
        .unsigned()
        .notNullable()
        .references('id')
        .inTable('users')
        .onDelete('CASCADE')

      table.string('external_key').notNullable().unique()
      table.string('title').notNullable()
      table.string('author').notNullable()
      table.string('cover_url', 500).nullable()

      table.enum('status', ['pending', 'approved', 'rejected'])
        .notNullable()
        .defaultTo('pending')

      table.timestamp('created_at').notNullable().defaultTo(this.now())
      table.timestamp('reviewed_at').nullable()

      table.index(['status', 'created_at'])
    })
  }

  async down() {
    this.schema.dropTable(this.tableName)
  }
}
