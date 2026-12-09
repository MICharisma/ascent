class RenameRizzCatalogToMainCharacter < ActiveRecord::Migration[8.1]
  def up
    rename_table :rizz_names, :main_character_names
    rename_table :rizz_syncs, :main_character_syncs
    rename_table :rizz_feed_cursors, :main_character_feed_cursors
    rename_column :main_character_names, :rizz_entity_id, :main_character_entity_id
    rename_column :main_character_names, :rizz_code, :main_character_code
    rename_column :main_character_syncs, :rizz_entity_id, :main_character_entity_id
    rename_column :main_character_syncs, :rizz_code, :main_character_code
    rename_column :main_character_syncs, :rizz_version, :main_character_version
    rename_column :citizen_merges, :rizz_entity_id, :main_character_entity_id
    execute 'ALTER TABLE main_character_names RENAME CONSTRAINT rizz_names_state TO main_character_names_state'
    execute 'ALTER TABLE main_character_syncs RENAME CONSTRAINT rizz_syncs_state TO main_character_syncs_state'
    connection.tables.each do |table|
      connection.columns(table).select { |column| %w[entity_code canonical_code main_character_code].include?(column.name) }.each do |column|
        execute "UPDATE #{connection.quote_table_name(table)} SET #{connection.quote_column_name(column.name)} = replace(#{connection.quote_column_name(column.name)}, 'MIC-RZZ-', 'MIC-MAIN-') WHERE #{connection.quote_column_name(column.name)} LIKE '%MIC-RZZ-%'"
      end
    end
    execute "UPDATE entity_codes SET catalog = 'MAIN' WHERE namespace = 'MIC' AND catalog = 'RZZ'"
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
