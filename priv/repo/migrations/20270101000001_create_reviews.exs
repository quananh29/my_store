defmodule MyStore.Repo.Migrations.CreateReviews do
  use Ecto.Migration

  def change do
    create table(:reviews) do
      add :product_id, references(:products, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :rating, :integer, null: false
      add :comment, :text, null: false
      add :status, :string, null: false, default: "visible"

      timestamps(type: :utc_datetime)
    end

    create unique_index(:reviews, [:product_id, :user_id])
    create index(:reviews, [:product_id, :status])
    create index(:reviews, [:user_id])
    create index(:reviews, [:status])

    create constraint(:reviews, :reviews_rating_range, check: "rating >= 1 AND rating <= 5")
    create constraint(:reviews, :reviews_status_valid, check: "status IN ('visible', 'hidden')")
  end
end
