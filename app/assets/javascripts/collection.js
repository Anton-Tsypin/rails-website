(() => {
  const key = "gallery.saved"
  const buttons = [...document.querySelectorAll("[data-save]")]
  const toggle = document.querySelector("#saved")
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
  function refresh() {
    try {
      saved = new Set(JSON.parse(localStorage.getItem(key) || "[]"))
    } catch { /* Keep the current selection in memory. */ }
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
      const id = button.dataset.save
      if (!saved.delete(id)) {
        saved.add(id)
        count(id, "save")
      }
      try { localStorage.setItem(key, JSON.stringify([...saved])) } catch {}
      refresh()
    }
  }
  window.addEventListener("pageshow", refresh)
  window.addEventListener("storage", refresh)
  refresh()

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
