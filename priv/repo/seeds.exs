alias MyStore.Repo
alias MyStore.Accounts.User
alias MyStore.Catalog.Product

# Default admin account (idempotent)
unless Repo.get_by(User, email: "admin@mystore.vn") do
  Repo.insert!(%User{
    email: "admin@mystore.vn",
    hashed_password: Bcrypt.hash_pwd_salt("password123"),
    name: "Quản trị viên",
    phone: "0900000000"
  })
end

# Sample products (only when the catalog is empty)
if Repo.aggregate(Product, :count) == 0 do
  products = [
    %{
      product_name: "iPhone 15 Pro Max 256GB",
      category: 1,
      brand: 1,
      price: "29990000",
      old_price: "32990000",
      stock_status: 0,
      new_status: 1,
      screen_size: ~s(6.7"),
      refresh_rate: "120Hz",
      ram: 8,
      storage: 256,
      installment: true
    },
    %{
      product_name: "Samsung Galaxy S24 Ultra 512GB",
      category: 1,
      brand: 2,
      price: "31990000",
      old_price: "36990000",
      stock_status: 0,
      new_status: 1,
      screen_size: ~s(6.8"),
      refresh_rate: "120Hz",
      ram: 12,
      storage: 512,
      installment: true
    },
    %{
      product_name: "Xiaomi Redmi Note 13 Pro 256GB",
      category: 1,
      brand: 3,
      price: "7290000",
      old_price: "8290000",
      stock_status: 0,
      new_status: 1,
      screen_size: ~s(6.67"),
      refresh_rate: "120Hz",
      ram: 8,
      storage: 256,
      installment: true
    },
    %{
      product_name: "Tai nghe AirPods Pro 2 USB-C",
      category: 3,
      brand: 1,
      price: "5790000",
      old_price: "6190000",
      stock_status: 0,
      new_status: 0,
      installment: true
    },
    %{
      product_name: "Robot hút bụi Dreame D9 Max",
      category: 4,
      brand: 3,
      price: "4890000",
      old_price: "5990000",
      stock_status: 2,
      new_status: 0,
      installment: true
    }
  ]

  Enum.each(products, fn attrs ->
    %Product{}
    |> Product.changeset(attrs)
    |> Repo.insert!()
  end)
end

IO.puts("""
Seeds loaded.
Admin login: admin@mystore.vn / password123
""")
