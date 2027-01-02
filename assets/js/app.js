// If you want to use Phoenix channels, run `mix help phx.gen.channel`
// to get started and then uncomment the line below.
// import "./user_socket.js"

// You can include dependencies in two ways.
//
// The simplest option is to put them in assets/vendor and
// import them using relative paths:
//
//     import "../vendor/some-package.js"
//
// Alternatively, you can `npm install some-package --prefix assets` and import
// them using a path starting with the package name:
//
//     import "some-package"
//

// Include phoenix_html to handle method=PUT/DELETE in forms and buttons.
import "phoenix_html"
import "./astryx_islands.jsx"
// Establish Phoenix Socket and LiveView configuration.
import {Socket} from "phoenix"
import {LiveSocket} from "phoenix_live_view"
import topbar from "../vendor/topbar"

let csrfToken = document.querySelector("meta[name='csrf-token']").getAttribute("content")
let liveSocket = new LiveSocket("/live", Socket, {
  longPollFallbackMs: 2500,
  params: {_csrf_token: csrfToken}
})

// Show progress bar on live navigation and form submits
topbar.config({barColors: {0: "#29d"}, shadowColor: "rgba(0, 0, 0, .3)"})
window.addEventListener("phx:page-loading-start", _info => topbar.show(300))
window.addEventListener("phx:page-loading-stop", _info => topbar.hide())

// connect if there are any LiveViews on the page
liveSocket.connect()

// expose liveSocket on window for web console debug logs and latency simulation:
// >> liveSocket.enableDebug()
// >> liveSocket.enableLatencySim(1000)  // enabled for duration of browser session
// >> liveSocket.disableLatencySim()
window.liveSocket = liveSocket


// Product gallery: clicking a thumbnail swaps the main product image.
document.addEventListener("click", (event) => {
  const thumb = event.target.closest("[data-gallery-src]")
  if (!thumb) return

  const mainImage = document.getElementById("product-main-image")
  if (!mainImage) return

  mainImage.src = thumb.dataset.gallerySrc
  document
    .querySelectorAll(".detail-gallery-thumb")
    .forEach((element) => element.classList.toggle("active", element === thumb))
})

// Checkout: update shipping fee and order total when delivery method changes.
document.addEventListener("DOMContentLoaded", () => {
  const form = document.querySelector('[data-checkout-form="true"]')
  if (!form) return

  const select = form.querySelector('select[name="order[shipping_method]"]')
  const feeElement = document.querySelector("[data-checkout-shipping-fee]")
  const totalElement = document.querySelector("[data-checkout-total]")
  if (!select || !feeElement || !totalElement) return

  const fees = JSON.parse(form.dataset.deliveryFees || "{}")
  const subtotal = Number(form.dataset.subtotal || 0)
  const discount = Number(form.dataset.discount || 0)
  const formatVnd = (value) =>
    new Intl.NumberFormat("vi-VN").format(Math.round(value)) + "₫"

  const updateSummary = () => {
    const fee = Number(fees[select.value] || 0)
    feeElement.textContent = fee === 0 ? "Miễn phí" : formatVnd(fee)
    totalElement.textContent = formatVnd(Math.max(subtotal - discount + fee, 0))
  }

  select.addEventListener("change", updateSummary)
  updateSummary()
})
