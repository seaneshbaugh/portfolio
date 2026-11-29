# frozen_string_literal: true

class EnforceNormalizedContentIdentities < ActiveRecord::Migration[8.1]
  def change
    [ [ :pages, :title ], [ :posts, :title ], [ :galleries, :name ] ].each do |table, column|
      remove_index table, column, unique: true
      add_index table, "lower(#{column})", unique: true, name: "index_#{table}_on_lower_#{column}"
    end

    [ :users, :pictures ].each do |table|
      change_column_null table, :slug, false
      remove_index table, :slug
      add_index table, :slug, unique: true
    end

    {
      pages: [ :title, :slug ], posts: [ :title, :slug ], galleries: [ :name, :slug ],
      pictures: [ :title, :slug ], users: [ :first_name, :last_name, :slug ]
    }.each do |table, columns|
      columns.each do |column|
        add_check_constraint table, "#{column} ~ '[^[:space:]]'", name: "#{table}_#{column}_not_blank"
      end
    end
  end
end
