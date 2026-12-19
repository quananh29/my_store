defmodule MyStore.HomeContent do
  @moduledoc """
  Static showcase content for the storefront home page, ported from the
  original Rails `app/views/base/*` partials.
  """

  def featured_phones do
    fold6 = %{
      name: "Điện thoại Samsung Galaxy Z Fold6 5G - RAM 12GB - 256GB",
      url:
        "https://onewaymobile.vn/z-fold-6/dien-thoai-samsung-galaxy-z-fold-6-5g---ram-12gb---256gb-dp1590.html",
      image: "https://onewaymobile.vn/images/products/2024/07/03/resized/1_1720005546.webp",
      price: "43.990.000₫",
      old_price: nil,
      discount: nil,
      installment: "Trả góp 0%",
      variants: ["256GB", "512GB", "1TB"],
      tech: [
        {~s(Kích thước màn hình: 7.6" & 6.3"), ~s(7.6" & 6.3")},
        {"Tần số quét: 1~120Hz", "1~120Hz"}
      ],
      statuses: ["Hàng sắp về", "Mới 100%"],
      rating: "4.6"
    }

    flip6 = %{
      name: "Điện thoại Samsung Galaxy Z Flip6 5G - RAM 12GB - 256GB",
      url:
        "https://onewaymobile.vn/z-flip-6/dien-thoai-samsung-galaxy-z-flip-6-5g---ram-12gb---256gb-dp1588.html",
      image: "https://onewaymobile.vn/images/products/2024/07/03/resized/4_1720004628.webp",
      price: "28.990.000₫",
      old_price: nil,
      discount: nil,
      installment: "Trả góp 0%",
      variants: ["256GB", "512GB"],
      tech: [
        {~s(Kích thước màn hình: 6.7" & 3.4"), ~s(6.7" & 3.4")},
        {"Tần số quét: 60Hz", "60Hz"}
      ],
      statuses: ["Mới 100%"],
      rating: "4.6"
    }

    [fold6 | List.duplicate(flip6, 9)]
  end

  def featured_phones_categories do
    [
      {"iPhone", "https://onewaymobile.vn/iphone-pc29.html"},
      {"Samsung", "https://onewaymobile.vn/samsung-pc51.html"},
      {"Xiaomi", "https://onewaymobile.vn/xiaomi-pc88.html"},
      {"Tecno", "https://onewaymobile.vn/tecno-pc348.html"},
      {"Nokia", "https://onewaymobile.vn/nokia-pc367.html"}
    ]
  end

  def featured_phones_all,
    do: {"https://onewaymobile.vn/dien-thoai-pc106.html", "123"}

  def smart_home_products do
    [
      %{
        name: "Máy lọc không khí Levoit Core 400S.",
        url: "https://onewaymobile.vn/levoit-core/may-loc-khong-khi-levoit-core-400s-dp772.html",
        image:
          "https://onewaymobile.vn/images/products/2022/07/28/resized/may-loc-khong-khi-levoit-core-400s-1_1659000636.webp",
        price: "4.290.000₫",
        old_price: "4.990.000₫",
        discount: "Giảm 14%",
        installment: "Trả góp 0%",
        variants: [],
        tech: [
          {"Trọng lượng: 5kg", "5kg"},
          {"Độ ồn: 24-52dB", "24-52dB"},
          {"Diện tích sử dụng: ≤ 92m²", "≤ 92m²"}
        ],
        statuses: ["Mới 100%"],
        rating: "4.6"
      },
      %{
        name: "Smart Tivi Tivi Xiaomi HD A 43 inch.",
        url: "https://onewaymobile.vn/tv-xiaomi/smart-tivi-tivi-xiaomi-hd-a-43-inch-dp1193.html",
        image:
          "https://onewaymobile.vn/images/products/2023/08/24/resized/xiaomi-a-43-3_1692870740.webp",
        price: "5.990.000₫",
        old_price: nil,
        discount: nil,
        installment: nil,
        variants: [],
        tech: [
          {"Kích thước màn hình: 43", ~s(43")},
          {"Độ phân giải: FullHD", "FullHD"},
          {"Tần số quét: 60Hz", "60Hz"}
        ],
        statuses: ["Mới 100%"],
        rating: "4.6"
      },
      %{
        name: "Robot hút bụi Dreame D9 Max.",
        url: "https://onewaymobile.vn/dreame/robot-hut-bui-dreame-d9-max-dp1023.html",
        image:
          "https://onewaymobile.vn/images/products/2023/02/21/resized/dreame-d9-max-0_1676979073.webp",
        price: "4.890.000₫",
        old_price: "5.990.000₫",
        discount: "Giảm 18%",
        installment: "Trả góp 0%",
        variants: [],
        tech: [
          {"Lực hút: 4000 Pa", "4000 Pa"},
          {"Trọng lượng: 3.8 kg", "3.8 kg"},
          {"Dung lượng pin: 5200mAh", "5200mAh"}
        ],
        statuses: ["Mới 100%"],
        rating: "4.6"
      },
      %{
        name: "Máy hút bụi giường nệm Smarock Dual Cup S10.",
        url:
          "https://onewaymobile.vn/smarock/may-hut-bui-giuong-nem-smarock-dual-cup-s10-dp1111.html",
        image:
          "https://onewaymobile.vn/images/products/2023/03/22/resized/smarock-dual-cup-s10-2_1679472519.webp",
        price: "990.000₫",
        old_price: "1.890.000₫",
        discount: "Giảm 48%",
        installment: nil,
        variants: [],
        tech: [
          {"Lực hút: 13KPa", "13KPa"},
          {"Trọng lượng: 2.05 kg", "2.05 kg"}
        ],
        statuses: ["Mới 100%"],
        rating: "4.6"
      },
      %{
        name: "Quạt thông minh Mi Smart Standing Fan 2 Lite.",
        url:
          "https://onewaymobile.vn/quat-thong-minh/quat-thong-minh-mi-smart-standing-fan-2-lite-dp749.html",
        image:
          "https://onewaymobile.vn/images/products/2022/07/16/resized/xiaomi-mi-smart-standing-fan-2-lite-oneway_1657951891.webp",
        price: "890.000₫",
        old_price: nil,
        discount: nil,
        installment: nil,
        variants: [],
        tech: [
          {"Độ ồn: ≤58 dB(A)", "≤58 dB(A)"},
          {"Dòng điện vào: 220 V", "220 V"},
          {"Công suất: 38W", "38W"}
        ],
        statuses: ["Mới 100%"],
        rating: "4.6"
      }
    ]
  end

  def smart_home_categories do
    [
      {"Máy hút bụi cầm tay", "https://onewaymobile.vn/may-hut-bui-cam-tay-pc208.html"},
      {"Robot hút bụi", "https://onewaymobile.vn/robot-hut-bui-pc91.html"},
      {"Máy lọc không khí", "https://onewaymobile.vn/may-loc-khong-khi-pc92.html"},
      {"Camera AI", "https://onewaymobile.vn/camera-ai-pc95.html"},
      {"Đồ gia dụng thông minh", "https://onewaymobile.vn/do-gia-dung-thong-minh-pc96.html"}
    ]
  end

  def smart_home_all, do: {"https://onewaymobile.vn/nha-thong-minh-pc89.html", "76"}

  def accessory_categories do
    [
      %{
        name: "Bộ sạc",
        url: "https://onewaymobile.vn/bo-sac-pc74.html",
        image: "https://onewaymobile.vn/images/products/cat/resized/bo-sac_1663662780.webp"
      },
      %{
        name: "Bao da - Bàn phím",
        url: "https://onewaymobile.vn/bao-da-ban-phim-pc75.html",
        image: "https://onewaymobile.vn/images/products/cat/resized/baodabanphim_1663662756.webp"
      },
      %{
        name: "Action Camera",
        url: "https://onewaymobile.vn/action-camera-pc87.html",
        image: "https://onewaymobile.vn/images/products/cat/resized/action-camera_1663662724.webp"
      },
      %{
        name: "Ốp lưng",
        url: "https://onewaymobile.vn/op-lung-pc90.html",
        image: "https://onewaymobile.vn/images/products/cat/resized/op-lung_1663662696.webp"
      },
      %{
        name: "Kính cường lực",
        url: "https://onewaymobile.vn/kinh-cuong-luc-pc168.html",
        image:
          "https://onewaymobile.vn/images/products/cat/resized/kinh-cuong-luc-onewaymobile_1665653754.webp"
      },
      %{
        name: "Phụ kiện khác",
        url: "https://onewaymobile.vn/phu-kien-khac-pc60.html",
        image: "https://onewaymobile.vn/images/products/cat/resized/pkk_1688993489.webp"
      }
    ]
  end

  def accessory_all, do: {"https://onewaymobile.vn/phu-kien-pc32.html", "275"}

  def featured_accessory_categories do
    [
      {"Bộ sạc", "https://onewaymobile.vn/bo-sac-pc74.html"},
      {"Bao da - Bàn phím", "https://onewaymobile.vn/bao-da-ban-phim-pc75.html"},
      {"Phụ kiện khác", "https://onewaymobile.vn/phu-kien-khac-pc60.html"},
      {"Kính cường lực", "https://onewaymobile.vn/kinh-cuong-luc-pc168.html"},
      {"Action Camera", "https://onewaymobile.vn/action-camera-pc87.html"}
    ]
  end

  def featured_accessories do
    [
      %{
        name: "Apple Pencil 2023 USB-C (MUWA3).",
        url:
          "https://onewaymobile.vn/but-cam-ung/apple-pencil-2023-usb-c-chinh-hang-muwa3-dp1411.html",
        image:
          "https://onewaymobile.vn/images/products/2024/03/20/resized/thiet-ke-chua-co-ten---2024-03-20t120136293_1710911135.webp",
        price: "1.990.000₫",
        old_price: nil,
        discount: nil,
        installment: nil,
        variants: [],
        tech: [
          {"Kích thước, Trọng lượng: Đường kính: 8.9 mm Dài: 155 mm",
           "Đường kính: 8.9 mm Dài: 155 mm"}
        ],
        statuses: ["Mới 100%"],
        rating: "4.6"
      },
      %{
        name: "Dán Màn Hình Galaxy Z Flip5.",
        url:
          "https://onewaymobile.vn/z-series-1/dan-man-hinh-galaxy-z-flip5-chinh-hang-dp1189.html",
        image:
          "https://onewaymobile.vn/images/products/2023/08/22/resized/dan-man-hinh-z-flip-5_1692697821.webp",
        price: "300.000₫",
        old_price: nil,
        discount: nil,
        installment: nil,
        variants: [],
        tech: [],
        statuses: ["Mới 100%"],
        rating: "4.6"
      },
      %{
        name: "Bao da kèm bàn phím Galaxy Tab S9 Ultra.",
        url:
          "https://onewaymobile.vn/bao-da-ban-phim-samsung/bao-da-kem-ban-phim-galaxy-tab-s9-ultra-dp1184.html",
        image:
          "https://onewaymobile.vn/images/products/2023/08/21/resized/bao-da-kem-ban-phim-galaxy-tab-s9-ultra-1_1692619115.webp",
        price: "2.730.000₫",
        old_price: "4.390.000₫",
        discount: "Giảm 38%",
        installment: nil,
        variants: [],
        tech: [
          {"Thương hiệu: 4G", "4G"},
          {"Loại ốp: Bao da", "Bao da"}
        ],
        statuses: ["Mới 100%"],
        rating: "4.6"
      },
      %{
        name: "Củ sạc Samsung USB-C 25W.",
        url: "https://onewaymobile.vn/samsung-2/cu-sac-samsung-usb-c-25w-dp878.html",
        image:
          "https://onewaymobile.vn/images/products/2022/10/15/resized/sac-nhanh-samsung-1-cong-usb-c-25w-2_1665805637.webp",
        price: "340.000₫",
        old_price: "550.000₫",
        discount: "Giảm 38%",
        installment: nil,
        variants: [],
        tech: [
          {"Chức năng sạc: Sạc nhanh", "Sạc nhanh"},
          {"Công suất sạc: 25W", "25W"}
        ],
        statuses: ["Mới 100%"],
        rating: "4.6"
      },
      %{
        name: "Cường lực Kingbull chống nhìn trộm iPhone 11 / 11 Pro / 11 Pro max.",
        url:
          "https://onewaymobile.vn/11-series/cuong-luc-kingbull-chong-nhin-trom-iphone-11-11pro-11promax-dp671.html",
        image:
          "https://onewaymobile.vn/images/products/2022/04/28/resized/kingbull-13-ct_1651141725.webp",
        price: "170.000₫",
        old_price: "430.000₫",
        discount: "Giảm 60%",
        installment: nil,
        variants: [],
        tech: [],
        statuses: ["Mới 100%"],
        rating: "4.6"
      }
    ]
  end
end
