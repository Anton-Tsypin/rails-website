(() => {
  const form = document.querySelector("#editor")
  form.addEventListener("invalid", event => {
    const section = event.target.closest("details")
    if (section) section.open = true
  }, true)
  let target = form.querySelector("#design_heading")
  for (const key of ["heading", "price", "details", "viewer"]) {
    const field = form.querySelector("#design_" + key)
    field.onfocus = () => { target = field }
  }
  for (const tag of form.querySelectorAll(".tag")) {
    tag.onclick = () => {
      target.setRangeText(tag.textContent, target.selectionStart, target.selectionEnd, "end")
      target.focus()
    }
  }
  document.querySelector("#preview").onclick = () => {
    if (form.checkValidity() && innerWidth <= 850) document.querySelector(".sample").scrollIntoView()
  }
  document.querySelector("#backup").onchange = async event => {
    const result = document.querySelector("#result")
    try {
      const file = event.target.files[0]
      if (!file || file.size > 20000) throw Error()
      const data = JSON.parse(await file.text())
      if (!data || typeof data !== "object" || Array.isArray(data)) throw Error()
      for (const key of ["artist_name", "bio", "contact_email", "telegram", "accent"]) {
        if (!(key in data)) data[key] = form.querySelector("#design_" + key).value
      }
      if (!("commissions" in data)) data.commissions = false
      const fields = [...form.querySelectorAll("[id^=design_]")]
      for (const field of fields) {
        const val = data[field.id.slice(7)]
        if (field.type === "checkbox") {
          if (typeof val !== "boolean") throw Error()
          continue
        }
        // Validate on a copy: color and select inputs can silently replace invalid values.
        if (typeof val !== "string" && typeof val !== "number") throw Error()
        if (field.type === "color" && !/^#[0-9a-f]{6}$/i.test(val)) throw Error()
        const copy = field.cloneNode(true)
        copy.value = val
        if (!copy.checkValidity() || (field.options && copy.selectedIndex < 0)) throw Error()
        if (copy.maxLength >= 0 && copy.value.length > copy.maxLength) throw Error()
      }
      for (const field of fields) {
        const val = data[field.id.slice(7)]
        if (field.type === "checkbox") field.checked = val
        else field.value = val
      }
      result.textContent = "Копия загружена. Проверьте результат перед публикацией."
    } catch {
      result.textContent = "Не удалось загрузить копию. Проверьте поля и формат JSON. Размер файла — до 20 КБ."
    }
  }
})()
