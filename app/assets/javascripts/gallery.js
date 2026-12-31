(() => {
  const works = [...document.querySelectorAll("[data-genre]")]
  const filters = document.querySelectorAll("[data-filter]")
  const viewer = document.querySelector("dialog")
  const image = viewer.querySelector("img")
  const imageError = viewer.querySelector("#image-error")
  const [close, previous, next] = viewer.querySelectorAll("button")
  let selection = works, current = 0

  const saved = document.querySelector("#saved")
  const grid = document.querySelector(".gallery section")
  const switcher = document.querySelector(".view-switch")
  const views = switcher.querySelectorAll("[data-view]")
  function setView(view) {
    grid.classList.toggle("large", view === "large")
    if (view === "large") {
      for (const work of works) {
        if (work.dataset.demo === "false") work.querySelector("img").src = work.dataset.image
      }
    }
    for (const button of views) button.setAttribute("aria-pressed", button.dataset.view === view)
  }
  switcher.hidden = false
  for (const button of views) {
    button.onclick = () => {
      setView(button.dataset.view)
      try { localStorage.setItem("gallery.view", button.dataset.view) } catch {}
    }
  }
  try {
    if (localStorage.getItem("gallery.view") === "large") setView("large")
  } catch {}

  let genre = ""
  function filterWorks() {
    const favorites = saved.getAttribute("aria-pressed") === "true"
    const active = selection[current]
    const focused = document.activeElement?.closest(".piece")
    selection = works.filter(work => {
      const piece = work.closest(".piece")
      piece.hidden = favorites ? !piece.querySelector('[aria-pressed="true"]') : !!genre && work.dataset.genre !== genre
      return !piece.hidden
    })
    if (viewer.open) {
      const index = selection.indexOf(active)
      if (index >= 0) {
        show(index, false)
      } else {
        viewer.close()
        saved.focus()
      }
    } else if (focused?.hidden) {
      saved.focus()
    }
    document.querySelector("#empty").hidden = !favorites || selection.length > 0
    for (const filter of filters) filter.setAttribute("aria-pressed", !favorites && filter.dataset.filter === genre)
  }
  saved.onclick = () => {
    saved.setAttribute("aria-pressed", saved.getAttribute("aria-pressed") !== "true")
    filterWorks()
  }
  document.addEventListener("collectionchange", filterWorks)
  for (const filter of filters) {
    filter.onclick = () => {
      genre = filter.dataset.filter
      saved.setAttribute("aria-pressed", false)
      filterWorks()
    }
  }

  image.onerror = () => {
    image.hidden = true
    imageError.hidden = false
  }
  function show(index, countView = true) {
    if (!selection.length) return
    current = (index + selection.length) % selection.length
    const work = selection[current]
    if (countView) {
      const id = work.closest(".piece").querySelector("[data-save]").dataset.save
      document.dispatchEvent(new CustomEvent("paintingview", { detail: id }))
    }
    previous.disabled = next.disabled = selection.length < 2
    imageError.hidden = true
    image.hidden = false
    if (image.getAttribute("src") !== work.dataset.image || !image.naturalWidth) image.src = work.dataset.image
    viewer.querySelector("#more").href = work.href
    image.alt = work.querySelector("img").alt
    viewer.querySelector("#caption").replaceChildren(work.querySelector("template").content.cloneNode(true))
    viewer.querySelector(".counter").textContent = (work.dataset.demo === 'true' ? 'Демо ИИ · цена условная · ' : '') + (current + 1) + ' из ' + selection.length
  }

  for (const work of works) {
    const expand = work.closest(".piece").querySelector(".expand")
    expand.hidden = false
    expand.onclick = () => {
      show(selection.indexOf(work))
      viewer.showModal()
    }
    work.onclick = event => {
      if (!event.target.matches("img") || event.ctrlKey || event.metaKey || event.shiftKey) return
      event.preventDefault()
      expand.focus({ preventScroll: true })
      expand.click()
    }
  }
  close.onclick = () => viewer.close()
  previous.onclick = () => show(current - 1)
  next.onclick = () => show(current + 1)
  viewer.onclick = e => { if (e.target === viewer) viewer.close() }
  viewer.onkeydown = e => {
    if (e.key === "ArrowLeft") previous.click()
    if (e.key === "ArrowRight") next.click()
  }
  let start
  image.ontouchstart = e => { start = e.touches.length === 1 ? e.touches[0] : null }
  image.ontouchend = e => {
    if (!start || selection.length < 2) return
    const dx = e.changedTouches[0].clientX - start.clientX
    const dy = e.changedTouches[0].clientY - start.clientY
    if (Math.abs(dx) > Math.max(45, Math.abs(dy))) show(current - Math.sign(dx))
    start = null
  }
})()

const order = document.querySelector("#order")
if (order) {
  const [idea, size, example] = order.querySelectorAll("textarea, input, select")
  const links = [...order.querySelectorAll("a")].map(link => [link, link.href])
  function prepareOrder() {
    const text = ["Здравствуйте! Хочу заказать картину.", idea.value.trim(), size.value.trim(),
      example.value && "Пример: " + example.value].filter(Boolean).join("\n")
    for (const [link, base] of links) {
      const key = base.startsWith("mailto:") ? "&body=" : "?text="
      link.href = base + key + encodeURIComponent(text)
    }
  }
  order.addEventListener("input", prepareOrder)
  window.addEventListener("pageshow", prepareOrder)
  prepareOrder()
}
