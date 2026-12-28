alias MyStore.Repo
alias MyStore.Accounts.User
alias MyStore.Catalog.Product

# Default admin account (idempotent)
case Repo.get_by(User, email: "admin@mystore.vn") do
  nil ->
    Repo.insert!(%User{
      email: "admin@mystore.vn",
      hashed_password: Bcrypt.hash_pwd_salt("password123"),
      name: "Quản trị viên",
      phone: "0900000000",
      role: "admin"
    })

  %User{role: "admin"} ->
    :ok

  existing_admin ->
    existing_admin
    |> Ecto.Changeset.change(role: "admin")
    |> Repo.update!()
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
      stock_quantity: 25,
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
      stock_quantity: 18,
      stock_status: 0,
      new_status: 1,
      screen_size: ~s(6.8"),
      refresh_rate: "120Hz",
      ram: 12,
      storage: 512,
      installment: true
    },
    %{
      product_name: "Xiaomi 14 5G 256GB",
      category: 1,
      brand: 3,
      price: "18990000",
      old_price: "20990000",
      stock_quantity: 30,
      stock_status: 0,
      new_status: 1,
      screen_size: ~s(6.36"),
      refresh_rate: "120Hz",
      ram: 12,
      storage: 256,
      installment: true
    },
    %{
      product_name: "Sony Xperia 1 VI 256GB",
      category: 1,
      brand: 4,
      price: "25990000",
      old_price: "27990000",
      stock_quantity: 0,
      stock_status: 1,
      new_status: 0,
      screen_size: ~s(6.5"),
      refresh_rate: "120Hz",
      ram: 12,
      storage: 256,
      installment: true
    },
    %{
      product_name: "iPad Air 11 M2 128GB",
      category: 2,
      brand: 1,
      price: "16990000",
      old_price: "18990000",
      stock_quantity: 15,
      stock_status: 0,
      new_status: 1,
      screen_size: ~s(11"),
      refresh_rate: "60Hz",
      ram: 8,
      storage: 128,
      installment: true
    },
    %{
      product_name: "Samsung Galaxy Tab S9 FE 128GB",
      category: 2,
      brand: 2,
      price: "10990000",
      old_price: "12490000",
      stock_quantity: 12,
      stock_status: 0,
      new_status: 0,
      screen_size: ~s(10.9"),
      refresh_rate: "90Hz",
      ram: 6,
      storage: 128,
      installment: true
    },
    %{
      product_name: "Tai nghe AirPods Pro 2 USB-C",
      category: 3,
      brand: 1,
      price: "5790000",
      old_price: "6190000",
      stock_quantity: 50,
      stock_status: 0,
      new_status: 0,
      installment: true
    },
    %{
      product_name: "Tai nghe chống ồn Sony WH-1000XM5",
      category: 3,
      brand: 4,
      price: "7990000",
      old_price: "8990000",
      stock_quantity: 10,
      stock_status: 0,
      new_status: 1,
      installment: true
    },
    %{
      product_name: "Sạc dự phòng Anker PowerCore 20000mAh",
      category: 3,
      brand: 4,
      price: "1290000",
      old_price: "1590000",
      stock_quantity: 40,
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
      stock_quantity: 8,
      stock_status: 2,
      new_status: 0,
      installment: true
    },
    %{
      product_name: "Máy lọc không khí Xiaomi Smart Air Purifier 4 Lite",
      category: 4,
      brand: 3,
      price: "2990000",
      old_price: "3490000",
      stock_quantity: 20,
      stock_status: 0,
      new_status: 1,
      installment: true
    },
    %{
      product_name: "Camera an ninh Xiaomi C400",
      category: 4,
      brand: 3,
      price: "1290000",
      old_price: "1490000",
      stock_quantity: 35,
      stock_status: 0,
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
