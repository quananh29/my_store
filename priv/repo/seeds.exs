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
      sku: "APL-IP15PM-256",
      description:
        "iPhone 15 Pro Max với khung titan, chip A17 Pro mạnh mẽ, camera tele 5x và màn hình Super Retina XDR 6.7 inch. Hỗ trợ USB-C tốc độ cao, pin bền bỉ cho cả ngày dài.",
      warranty_months: 12,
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
      sku: "SS-S24U-512",
      description:
        "Galaxy S24 Ultra sở hữu màn hình Dynamic AMOLED 2X 6.8 inch 120Hz, chip Snapdragon 8 Gen 3, bút S Pen tích hợp và camera 200MP cho ảnh chụp sắc nét.",
      warranty_months: 12,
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
      sku: "XM-14-256",
      description:
        "Xiaomi 14 nhỏ gọn nhưng mạnh mẽ với chip Snapdragon 8 Gen 3, ống kính Leica Summilux, màn hình LTPO 120Hz và sạc nhanh 90W.",
      warranty_months: 12,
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
      sku: "SNY-XP1VI-256",
      description:
        "Xperia 1 VI trang bị màn hình OLED 6.5 inch tỷ lệ 19.5:9, camera zoom quang học 85-170mm, chip Snapdragon 8 Gen 3 và jack tai nghe 3.5mm.",
      warranty_months: 12,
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
      sku: "APL-IPADAIR11-128",
      description:
        "iPad Air 11 inch với chip Apple M2, màn hình Liquid Retina, hỗ trợ Apple Pencil Pro và Magic Keyboard, phù hợp cho học tập lẫn công việc.",
      warranty_months: 12,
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
      sku: "SS-TABS9FE-128",
      description:
        "Galaxy Tab S9 FE có màn hình 10.9 inch 90Hz, bút S Pen đi kèm, chuẩn kháng nước IP68 và viên pin 10.090mAh cho nhu cầu giải trí, học tập.",
      warranty_months: 12,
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
      sku: "APL-APP2-USBC",
      description:
        "AirPods Pro thế hệ 2 dùng cổng USB-C, chống ồn chủ động gấp đôi, âm thanh không gian cá nhân hoá và hộp sạc hỗ trợ loa định vị.",
      warranty_months: 12,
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
      sku: "SNY-WH1000XM5",
      description:
        "Tai nghe over-ear Sony WH-1000XM5 với 8 micro chống ồn, thời lượng pin 30 giờ, âm thanh Hi-Res và thiết kế nhẹ thoải mái.",
      warranty_months: 12,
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
      sku: "ANK-PC20000",
      description:
        "Sạc dự phòng Anker PowerCore dung lượng 20.000mAh, công suất 20W, có thể sạc iPhone nhanh gấp đôi và an toàn với hệ thống MultiProtect.",
      warranty_months: 18,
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
      sku: "DRM-D9MAX",
      description:
        "Robot hút bụi Dreame D9 Max có lực hút 15.000Pa, lau rung, cảm biến LiDAR vẽ bản đồ chính xác và pin 5.200mAh cho diện tích lớn.",
      warranty_months: 12,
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
      sku: "XM-AP4LITE",
      description:
        "Máy lọc không khí Xiaomi Smart Air Purifier 4 Lite lọc hiệu quả bụi mịn, phấn hoa và mùi hôi cho phòng đến 43m², điều khiển qua ứng dụng Mi Home.",
      warranty_months: 12,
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
      sku: "XM-C400",
      description:
        "Camera an ninh Xiaomi C400 độ phân giải 2K, góc nhìn 360 độ, đàm thoại hai chiều, hồng ngoại ban đêm và lưu trữ trên thẻ nhớ hoặc cloud.",
      warranty_months: 12,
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
