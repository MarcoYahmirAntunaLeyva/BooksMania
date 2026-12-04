import { BaseSchema } from '@adonisjs/lucid/schema'

export default class extends BaseSchema {
  protected tableName = 'book_requests'

  async up() {
    this.schema.alterTable(this.tableName, (table) => {
      table.string('external_key').nullable().alter()
    })
  }

  async down() {
    this.schema.alterTable(this.tableName, (table) => {
      table.string('external_key').notNullable().alter()
    })
  }
}

