# Day and month of someone's birthday, for the cake icon on the board.
# No year: the board doesn't need ages. Filled with bin/rails employees:birthday,
# never in code or seeds, because the repo is public.
class AddBirthdayToEmployees < ActiveRecord::Migration[8.1]
  def change
    add_column :employees, :birth_day, :integer
    add_column :employees, :birth_month, :integer
  end
end
