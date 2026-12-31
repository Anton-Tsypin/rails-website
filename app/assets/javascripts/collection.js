(() => {
  const key = "gallery.saved"
  const buttons = [...document.querySelectorAll("[data-save]")]
  const toggle = document.querySelector("#saved")
  const warning = document.querySelector("#save-warning")
  function count(id, event) {
    const token = document.querySelector('meta[name="csrf-token"]')?.content
    if (!token || window.top !== window) return
    fetch("/works/" + id + "/interest", {
      method: "POST", headers: { "X-CSRF-Token": token },
      body: new URLSearchParams({ event }), keepalive: true
    }).catch(() => {})
  }
  document.addEventListener("paintingview", e => count(e.detail, "view"))
  if (!toggle && buttons.length) count(buttons[0].dataset.save, "view")

  let saved = new Set()
  let memoryOnly = false
  function readSaved() {
    if (memoryOnly) return
    try {
      const ids = JSON.parse(localStorage.getItem(key) || "[]")
      if (Array.isArray(ids)) saved = new Set(ids.filter(id => typeof id === "string"))
    } catch { /* Invalid or unavailable storage. Keep the current selection. */ }
  }

  function refresh() {
    for (const button of buttons) {
      button.hidden = false
      button.setAttribute("aria-pressed", saved.has(button.dataset.save))
    }
    if (toggle) {
      toggle.hidden = false
      toggle.querySelector("span").textContent = buttons.filter(b => saved.has(b.dataset.save)).length
      document.dispatchEvent(new Event("collectionchange"))
    }
  }
  for (const button of buttons) {
    button.onclick = () => {
      readSaved()
      const id = button.dataset.save
      if (!saved.delete(id)) {
        saved.add(id)
        count(id, "save")
      }
      try {
        localStorage.setItem(key, JSON.stringify([...saved]))
        memoryOnly = false
      } catch {
        memoryOnly = true
      }
      warning.hidden = !memoryOnly
      refresh()
    }
  }
  function sync() {
    readSaved()
    refresh()
  }
  window.addEventListener("pageshow", event => { if (event.persisted) sync() })
  window.addEventListener("storage", event => { if (!event.key || event.key === key) sync() })
  sync()

  const copy = document.querySelector("#copy")
  if (copy) {
    copy.hidden = false
    copy.onclick = async () => {
      try {
        await navigator.clipboard.writeText(location.href)
        copy.textContent = "Ссылка скопирована"
        setTimeout(() => copy.textContent = "Скопировать ссылку", 2200)
      } catch {
        window.prompt("Скопируйте ссылку", location.href)
      }
    }
  }
})()
